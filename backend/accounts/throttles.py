"""Login limits for the current directly accessed local backend.

Uses Django's default cache. Before deploying multiple backend workers, use a
shared cache and configure trusted proxy handling for the actual infrastructure.
Local-memory counters reset when the backend restarts; these application limits
are not a replacement for gateway-level abuse protection.
"""
import hashlib

from rest_framework.throttling import SimpleRateThrottle

from .models import User


class LoginIPThrottle(SimpleRateThrottle):
    scope = 'login_ip'
    rate = '20/min'

    def get_cache_key(self, request, view):
        # The local backend is accessed directly. Never trust a client-supplied
        # X-Forwarded-For header to bypass this limit.
        address = request.META.get('REMOTE_ADDR') or 'unknown'
        return self.cache_format % {'scope': self.scope, 'ident': address}


class LoginAccountThrottle(SimpleRateThrottle):
    scope = 'login_account'
    rate = '5/min'

    def get_cache_key(self, request, view):
        login = str(request.data.get('username', '')).strip().casefold()
        # Match the application's student-email login resolution order.
        account_id = User.objects.filter(school_email__iexact=login).values_list('pk', flat=True).first()
        if account_id is None:
            account_id = User.objects.filter(username__iexact=login).values_list('pk', flat=True).first()
        identity = f'user:{account_id}' if account_id is not None else f'login:{login}'
        digest = hashlib.sha256(identity.encode('utf-8')).hexdigest()
        return self.cache_format % {'scope': self.scope, 'ident': digest}
