"""Authenticated profile pictures, separate from identity and recovery updates."""
import logging
from io import BytesIO
from pathlib import Path
import warnings

from django.core.files.base import ContentFile
from django.db import transaction
from django.http import FileResponse, Http404
from django.shortcuts import get_object_or_404
from PIL import Image, ImageOps, UnidentifiedImageError
from rest_framework import permissions, serializers
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.throttling import UserRateThrottle
from rest_framework.views import APIView

from .models import User


logger = logging.getLogger(__name__)
MAX_PHOTO_BYTES = 2 * 1024 * 1024
MAX_PHOTO_PIXELS = 20_000_000


class ProfilePhotoThrottle(UserRateThrottle):
    scope = 'profile_photo_upload'
    rate = '10/hour'


def _validated_photo(upload):
    if not upload or not upload.size:
        raise serializers.ValidationError({'photo': 'Choose a photo first.'})
    if upload.size > MAX_PHOTO_BYTES:
        raise serializers.ValidationError({'photo': 'Photo must be 2 MB or smaller.'})
    if Path(upload.name).suffix.lower() not in ('.jpg', '.jpeg', '.png'):
        raise serializers.ValidationError({'photo': 'Choose a JPG, JPEG, or PNG photo.'})
    raw = upload.read(MAX_PHOTO_BYTES + 1)
    if len(raw) > MAX_PHOTO_BYTES:
        raise serializers.ValidationError({'photo': 'Photo must be 2 MB or smaller.'})
    try:
        with warnings.catch_warnings():
            warnings.simplefilter('error', Image.DecompressionBombWarning)
            with Image.open(BytesIO(raw), formats=['JPEG', 'PNG']) as image:
                if image.width * image.height > MAX_PHOTO_PIXELS:
                    raise serializers.ValidationError({'photo': 'Photo dimensions are too large. Choose a smaller image.'})
                image.verify()
            with Image.open(BytesIO(raw), formats=['JPEG', 'PNG']) as image:
                oriented = ImageOps.exif_transpose(image)
                oriented.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
                # Normalize the content and strip camera/location metadata.
                rgba = oriented.convert('RGBA')
                result = Image.new('RGB', rgba.size, 'white')
                result.paste(rgba, mask=rgba.getchannel('A'))
                output = BytesIO()
                result.save(output, format='JPEG', quality=85, optimize=True, exif=b'')
                return output.getvalue()
    except (UnidentifiedImageError, OSError, ValueError,
            Image.DecompressionBombWarning, Image.DecompressionBombError):
        raise serializers.ValidationError({'photo': 'This file is not a valid JPG or PNG photo.'})


def _delete_photo(storage, name):
    try:
        storage.delete(name)
    except Exception:
        logger.warning('An unused profile photo could not be removed from storage.')


class ProfilePhotoView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def get_throttles(self):
        if self.request.method == 'POST':
            return [ProfilePhotoThrottle()]
        return super().get_throttles()

    def get(self, request):
        photo = request.user.profile_photo
        if not photo:
            raise Http404
        try:
            handle = photo.open('rb')
        except (FileNotFoundError, OSError):
            raise Http404
        response = FileResponse(handle, content_type='image/jpeg', filename='profile-photo.jpg')
        response['Cache-Control'] = 'private, no-store'
        response['X-Content-Type-Options'] = 'nosniff'
        return response


    def post(self, request):
        if set(request.data) != {'photo'} or len(request.FILES.getlist('photo')) != 1:
            raise serializers.ValidationError({'photo': 'Upload one photo only.'})
        content = _validated_photo(request.FILES['photo'])
        with transaction.atomic():
            user = User.objects.select_for_update().get(pk=request.user.pk)
            old_name = user.profile_photo.name
            storage = user.profile_photo.storage
            new_name = ''
            try:
                user.profile_photo.save('profile-photo.jpg', ContentFile(content), save=False)
                new_name = user.profile_photo.name
                user.save(update_fields=['profile_photo'])
            except Exception:
                if new_name:
                    _delete_photo(storage, new_name)
                raise
            if old_name and old_name != new_name:
                transaction.on_commit(lambda: _delete_photo(storage, old_name))
        response = Response({
            'message': 'Profile photo updated successfully.',
            'has_profile_photo': True,
        })
        response['Cache-Control'] = 'no-store'
        return response


class UserProfilePhotoView(APIView):
    """Read another account's avatar within the signed-in EvalSmart system.

    This exposes the picture only. Directory filters, account details and all
    other role permissions continue to use their existing endpoints.
    """
    permission_classes = [permissions.IsAuthenticated]

    def get(self, request, pk):
        user = get_object_or_404(User, pk=pk)
        photo = user.profile_photo
        if not photo:
            raise Http404
        try:
            handle = photo.open('rb')
        except (FileNotFoundError, OSError):
            raise Http404
        response = FileResponse(handle, content_type='image/jpeg', filename='profile-photo.jpg')
        response['Cache-Control'] = 'private, no-store'
        response['X-Content-Type-Options'] = 'nosniff'
        return response
