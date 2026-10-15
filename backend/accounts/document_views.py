"""Controlled downloads for applicant requirement documents."""
import hmac
from pathlib import Path

from django.core import signing
from django.http import FileResponse, Http404, HttpResponseNotFound
from django.shortcuts import get_object_or_404
from django.urls import reverse
from django.utils._os import safe_join
from django.utils.crypto import salted_hmac
from django.views.static import serve
from rest_framework import permissions
from rest_framework.response import Response
from rest_framework.throttling import UserRateThrottle
from rest_framework.views import APIView

from .models import ApplicantRequirementSubmission, User


DOCUMENT_LINK_MAX_AGE = 60
DOCUMENT_SIGNING_SALT = 'applicant-requirement-download-v1'


class DocumentLinkThrottle(UserRateThrottle):
    scope = 'requirement_document_link'
    rate = '30/min'


def _can_read_document(user, submission):
    return user.is_active and (
        user.pk == submission.application.applicant_id
        or user.role in (User.Role.ADMIN, User.Role.OSAS)
    )


def _document_version(submission):
    value = f'{submission.file.name}:{submission.submitted_at.isoformat()}'
    return salted_hmac('requirement-document-version', value).hexdigest()


def _user_session(user):
    return salted_hmac('requirement-document-session', user.password).hexdigest()


class RequirementDocumentLinkView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    throttle_classes = [DocumentLinkThrottle]

    def post(self, request, pk):
        submission = get_object_or_404(
            ApplicantRequirementSubmission.objects.select_related('application'), pk=pk)
        if not _can_read_document(request.user, submission) or not submission.file:
            raise Http404
        ticket = signing.dumps({
            'submission': submission.pk,
            'user': request.user.pk,
            'session': _user_session(request.user),
            'version': _document_version(submission),
        }, salt=DOCUMENT_SIGNING_SALT)
        path = reverse('requirement-document-download', args=[pk, ticket])
        response = Response({
            'url': request.build_absolute_uri(path),
            'expires_in': DOCUMENT_LINK_MAX_AGE,
        })
        response['Cache-Control'] = 'private, no-store'
        return response


class RequirementDocumentDownloadView(APIView):
    # External viewers cannot send the app's Authorization header. A signed,
    # short-lived bearer ticket authorizes this one file instead. Treat the
    # link as confidential while it is valid; it is not a permanent public URL.
    authentication_classes = []
    permission_classes = [permissions.AllowAny]

    def get(self, request, pk, ticket):
        try:
            payload = signing.loads(ticket, salt=DOCUMENT_SIGNING_SALT,
                                    max_age=DOCUMENT_LINK_MAX_AGE)
            if payload['submission'] != pk:
                raise Http404
            user = get_object_or_404(User, pk=payload['user'], is_active=True)
            submission = get_object_or_404(
                ApplicantRequirementSubmission.objects.select_related('application'), pk=pk)
            if (not submission.file or not _can_read_document(user, submission)
                    or not hmac.compare_digest(payload['session'], _user_session(user))
                    or not hmac.compare_digest(payload['version'], _document_version(submission))):
                raise Http404
            handle = submission.file.open('rb')
        except (signing.BadSignature, KeyError, ValueError, TypeError, FileNotFoundError):
            raise Http404
        response = FileResponse(handle, as_attachment=True,
                                filename=Path(submission.file.name).name,
                                content_type='application/octet-stream')
        response['Cache-Control'] = 'private, no-store'
        response['Referrer-Policy'] = 'no-referrer'
        response['X-Content-Type-Options'] = 'nosniff'
        return response


def deny_public_requirements(request, path=''):
    return HttpResponseNotFound()


def serve_public_media(request, path, document_root=None, **kwargs):
    """Keep development branding public while denying private paths/aliases.

    A production static server or object store must also deny public access to
    admission_requirements; this Django guard cannot control another server.
    """
    root = Path(document_root).resolve()
    private_root = (root / 'admission_requirements').resolve()
    candidate = Path(safe_join(root, path)).resolve()
    if not candidate.is_relative_to(root) or candidate.is_relative_to(private_root):
        raise Http404
    return serve(request, path, document_root=document_root, **kwargs)
