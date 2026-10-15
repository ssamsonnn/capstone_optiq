"""Invalidate refresh tokens when the account password changes."""
import hmac

from django.contrib.auth import get_user_model
from rest_framework.exceptions import AuthenticationFailed
from rest_framework_simplejwt.serializers import TokenRefreshSerializer
from rest_framework_simplejwt.settings import api_settings
from rest_framework_simplejwt.utils import get_md5_hash_password


class PasswordAwareTokenRefreshSerializer(TokenRefreshSerializer):
    def validate(self, attrs):
        # Verify the signature, expiry and token type before reading claims.
        refresh = self.token_class(attrs['refresh'])
        user_id = refresh.get(api_settings.USER_ID_CLAIM)
        user = None
        if user_id is not None:
            try:
                user = get_user_model().objects.filter(
                    **{api_settings.USER_ID_FIELD: user_id}, is_active=True,
                ).first()
            except (TypeError, ValueError):
                pass

        fingerprint = refresh.get(api_settings.REVOKE_TOKEN_CLAIM)
        if (user is None or not isinstance(fingerprint, str)
                or not hmac.compare_digest(fingerprint, get_md5_hash_password(user.password))):
            raise AuthenticationFailed('Please sign in again.', code='session_expired')

        return super().validate(attrs)
