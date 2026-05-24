import logging

from channels.db import database_sync_to_async
from channels.middleware import BaseMiddleware
from rest_framework_simplejwt.exceptions import InvalidToken, TokenError
from rest_framework_simplejwt.tokens import AccessToken

from django.contrib.auth import get_user_model
from django.contrib.auth.models import AnonymousUser

User = get_user_model()
logger = logging.getLogger(__name__)


class JWTAuthMiddleware(BaseMiddleware):
    """
    Middleware para autenticar WebSocket connections usando JWT tokens.
    El token se pasa como query parameter: ws://host/path/?token=<jwt_token>
    """

    async def __call__(self, scope, receive, send):
        # Extraer token de query string
        query_string = scope.get("query_string", b"").decode()
        query_params = {
            qc.split("=")[0]: qc.split("=")[1] for qc in query_string.split("&") if "=" in qc
        }
        token_string = query_params.get("token")

        if token_string:
            try:
                # Validar token JWT
                access_token = AccessToken(token_string)
                user_id = access_token["user_id"]

                # Obtener usuario
                scope["user"] = await self.get_user_from_token(user_id)
            except (InvalidToken, TokenError, KeyError) as e:
                logger.warning(f"Invalid JWT token in WebSocket connection: {e}")
                scope["user"] = AnonymousUser()
        else:
            scope["user"] = AnonymousUser()

        return await super().__call__(scope, receive, send)

    @database_sync_to_async
    def get_user_from_token(self, user_id):
        try:
            return User.objects.get(id=user_id)
        except User.DoesNotExist:
            return AnonymousUser()
