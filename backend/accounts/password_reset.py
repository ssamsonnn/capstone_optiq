"""Email recovery using Django's signed, expiring password-reset tokens."""
import hashlib
import logging
from urllib.parse import urlsplit

from django.conf import settings
from django.contrib.auth.tokens import PasswordResetTokenGenerator
from django.contrib.auth.views import PasswordResetConfirmView, INTERNAL_RESET_SESSION_TOKEN
from django.core.mail import send_mail
from django.core.exceptions import ValidationError
from django.core.validators import validate_email
from django.db import transaction
from django.db.models import Q
from django.http import HttpResponseRedirect
from django.urls import reverse, reverse_lazy
from django.utils.decorators import method_decorator
from django.utils.encoding import force_bytes
from django.utils.http import urlsafe_base64_encode
from django.views.decorators.cache import never_cache
from django.views.decorators.csrf import csrf_protect
from django.views.decorators.debug import sensitive_post_parameters
from django.views.generic import TemplateView
from rest_framework import permissions, serializers
from rest_framework.response import Response
from rest_framework.throttling import SimpleRateThrottle
from rest_framework.views import APIView

from .models import User

logger = logging.getLogger(__name__)
GENERIC_MESSAGE = (
    'If this account is eligible and email delivery succeeds, check its saved recovery email '
    '(or registered application email for applicants). '
    'Please check your inbox and spam folder.'
)


class RecoveryTokenGenerator(PasswordResetTokenGenerator):
    def _make_hash_value(self, user, timestamp):
        # The base hash includes password, last login and account email.
        # Changing either the student login or recovery address revokes links.
        return (
            super()._make_hash_value(user, timestamp)
            + (user.school_email or '')
            + (user.recovery_email or '')
        )


recovery_tokens = RecoveryTokenGenerator()


class RecoveryEmailDeliveryError(Exception):
    """A safe message for clients; never exposes SMTP credentials or tokens."""


def recovery_origin():
    origin = getattr(settings, 'PASSWORD_RESET_BASE_URL', '').rstrip('/')
    try:
        parsed = urlsplit(origin)
        valid_origin = (
            parsed.scheme in ('http', 'https') and parsed.hostname
            and not parsed.username and not parsed.password
            and not parsed.path and not parsed.query and not parsed.fragment
            and (settings.DEBUG or parsed.scheme == 'https')
        )
        # Accessing port also validates malformed port values.
        parsed.port
    except ValueError:
        valid_origin = False
    if not valid_origin:
        raise RecoveryEmailDeliveryError(
            'The reset-link address is not configured. Please contact the administrator.'
        )

    backend = settings.EMAIL_BACKEND
    if backend in {
        'django.core.mail.backends.console.EmailBackend',
        'django.core.mail.backends.filebased.EmailBackend',
        'django.core.mail.backends.locmem.EmailBackend',
        'django.core.mail.backends.dummy.EmailBackend',
    }:
        raise RecoveryEmailDeliveryError(
            'A real email sender is not configured. Please contact the administrator.'
        )
    if backend == 'django.core.mail.backends.smtp.EmailBackend':
        if (not settings.EMAIL_HOST or (settings.EMAIL_USE_TLS and settings.EMAIL_USE_SSL)
                or (settings.EMAIL_HOST == 'smtp.gmail.com'
                    and (not settings.EMAIL_HOST_USER or not settings.EMAIL_HOST_PASSWORD))):
            raise RecoveryEmailDeliveryError(
                'The email sender is not configured. Please contact the administrator.'
            )
    try:
        validate_email(settings.DEFAULT_FROM_EMAIL)
    except ValidationError:
        raise RecoveryEmailDeliveryError(
            'The sender email address is not configured. Please contact the administrator.'
        ) from None
    return origin


def send_password_recovery(user, *, origin=None):
    recipient = user.email if user.role == User.Role.APPLICANT else user.recovery_email
    if not user.is_active or not user.has_usable_password() or not recipient:
        raise RecoveryEmailDeliveryError('This account is not eligible for password recovery.')
    origin = origin if origin is not None else recovery_origin()
    uid = urlsafe_base64_encode(force_bytes(user.pk))
    token = recovery_tokens.make_token(user)
    path = reverse('password-reset-confirm', kwargs={'uidb64': uid, 'token': token})
    minutes = max(1, settings.PASSWORD_RESET_TIMEOUT // 60)
    body = (
        f'A password reset was requested for your EvalSmart account ({user.username}).\n\n'
        f'Open this link to choose a new password:\n{origin}{path}\n\n'
        f'This link expires in {minutes} minutes and stops working after a successful reset.\n'
        'If you did not request this, ignore this email. Your password has not changed.\n'
        'Do not share this link with anyone.\n'
    )
    try:
        sent = send_mail(
            'Reset your EvalSmart password', body,
            settings.DEFAULT_FROM_EMAIL, [recipient], fail_silently=False,
        )
        if sent != 1:
            raise RecoveryEmailDeliveryError('The email service did not accept the reset link.')
    except Exception:
        # Never log the recipient, token, password or SMTP credentials.
        logger.error('Password-reset email delivery failed; check email configuration.')
        raise RecoveryEmailDeliveryError(
            'The email service could not send the reset link. Please try again later or contact the administrator.'
        ) from None


class RecoveryEmailThrottle(SimpleRateThrottle):
    scope = 'recovery_email_save'
    rate = '3/hour'

    def get_cache_key(self, request, view):
        return self.cache_format % {'scope': self.scope, 'ident': request.user.pk}


class ResetIPThrottle(SimpleRateThrottle):
    scope = 'password_reset_ip'
    rate = '10/hour'

    def get_cache_key(self, request, view):
        # Matches the current direct-to-Django development setup.
        return self.cache_format % {'scope': self.scope, 'ident': request.META.get('REMOTE_ADDR', '')}


class ResetIdentityThrottle(SimpleRateThrottle):
    scope = 'password_reset_identity'
    rate = '3/hour'

    def get_cache_key(self, request, view):
        raw = request.data.get('identifier', '')
        normalized = raw.strip().casefold() if isinstance(raw, str) else ''
        digest = hashlib.sha256(normalized.encode()).hexdigest()
        return self.cache_format % {'scope': self.scope, 'ident': digest}


class ResetRequestSerializer(serializers.Serializer):
    identifier = serializers.CharField(max_length=254, trim_whitespace=True)

    def validate_identifier(self, value):
        if '@' in value:
            return serializers.EmailField(max_length=254).run_validation(value)
        if any(character.isspace() for character in value):
            raise serializers.ValidationError('Enter a valid username or email address.')
        return value


class RequestPasswordResetView(APIView):
    authentication_classes = []
    permission_classes = [permissions.AllowAny]
    throttle_classes = [ResetIPThrottle, ResetIdentityThrottle]

    def post(self, request):
        serializer = ResetRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        identifier = serializer.validated_data['identifier']
        try:
            origin = recovery_origin()
        except RecoveryEmailDeliveryError as error:
            return Response({'detail': str(error)}, status=503)

        users = User.objects.filter(is_active=True).filter(
            (Q(role=User.Role.APPLICANT)
             & (Q(username=identifier) | Q(email__iexact=identifier)))
            | (
                ~Q(role=User.Role.APPLICANT)
                & ~Q(recovery_email='')
                & (Q(username=identifier) | Q(email__iexact=identifier) | Q(school_email__iexact=identifier)
                   | Q(recovery_email__iexact=identifier))
            )
        ).order_by('pk')
        # Existing accounts may share a personal address. Each gets a separate
        # named link sent only to its saved recipient, never the submitted value.
        for user in users:
            if not user.has_usable_password():
                continue
            try:
                send_password_recovery(user, origin=origin)
            except RecoveryEmailDeliveryError:
                # Keep the original non-enumerating public response. The helper
                # logs delivery failures. Authenticated profile saves provide
                # the actual per-account delivery result instead.
                continue
        response = Response({'detail': GENERIC_MESSAGE})
        response['Cache-Control'] = 'no-store'
        return response


@method_decorator([csrf_protect, never_cache, sensitive_post_parameters()], name='dispatch')
class ConfirmPasswordResetView(PasswordResetConfirmView):
    token_generator = recovery_tokens
    template_name = 'accounts/password_reset.html'
    success_url = reverse_lazy('password-reset-complete')
    post_reset_login = False

    def get_user(self, uidb64):
        user = super().get_user(uidb64)
        return user if user and user.is_active and user.has_usable_password() else None

    def form_valid(self, form):
        # Recheck under a row lock so concurrent uses cannot reset twice on
        # PostgreSQL, and intervening account/password changes invalidate links.
        with transaction.atomic():
            user = User.objects.select_for_update().filter(pk=self.user.pk, is_active=True).first()
            token = self.request.session.get(INTERNAL_RESET_SESSION_TOKEN)
            if not user or not recovery_tokens.check_token(user, token):
                self.validlink = False
                return self.render_to_response(self.get_context_data())
            form.user = user
            form.save()
            self.request.session.pop(INTERNAL_RESET_SESSION_TOKEN, None)
        return HttpResponseRedirect(self.success_url)

    def dispatch(self, *args, **kwargs):
        response = super().dispatch(*args, **kwargs)
        response['Referrer-Policy'] = 'same-origin'
        response['Cache-Control'] = 'no-store'
        return response


@method_decorator(never_cache, name='dispatch')
class PasswordResetCompleteView(TemplateView):
    template_name = 'accounts/password_reset.html'
    extra_context = {'complete': True}
