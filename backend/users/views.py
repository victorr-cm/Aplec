import logging
import re
import threading
import uuid

from google.auth.transport import requests as google_requests
from google.oauth2 import id_token as google_id_token
from rest_framework_simplejwt.token_blacklist.models import OutstandingToken
from rest_framework_simplejwt.tokens import RefreshToken

from django.conf import settings
from django.core.files.storage import default_storage
from django.utils import timezone

from rest_framework import generics, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import User
from .password_reset import (
    create_password_reset_token,
    send_password_reset_email,
    verify_reset_code,
)
from .serializers import (
    AvatarSerializer,
    CategoriaBaseSerializer,
    ChangePasswordSerializer,
    GoogleAuthSerializer,
    LoginSerializer,
    PasswordResetConfirmSerializer,
    PasswordResetRequestSerializer,
    ProfileSerializer,
    RegisterSerializer,
    UserGustosSerializer,
    UserLocationUpdateSerializer,
)

logger = logging.getLogger(__name__)


def _send_password_reset_email_task(user_id: int, code: str) -> None:
    """Envía el email en segundo plano para no bloquear la respuesta HTTP."""
    user = User.objects.filter(pk=user_id).first()
    if user is None:
        return
    if not send_password_reset_email(user, code):
        logger.warning(
            "No se pudo enviar el email de recuperación a %s. " "Código (solo desarrollo): %s",
            user.email,
            code,
        )


def _get_user_by_login_identifier(identifier: str) -> User | None:
    """Busca usuario por email o nombre de usuario."""
    identifier = identifier.strip()
    if "@" in identifier:
        return User.objects.filter(email__iexact=identifier).first()
    return User.objects.filter(username__iexact=identifier).first()


class RegisterView(APIView):
    """Registra un nuevo usuario con email, username y contraseña."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response(
            {"id": user.id, "email": user.email, "username": user.username},
            status=status.HTTP_201_CREATED,
        )


class LoginView(APIView):
    """Autentica al usuario y devuelve tokens JWT."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        identifier = serializer.validated_data["email"]
        password = serializer.validated_data["password"]
        user = _get_user_by_login_identifier(identifier)

        if user is None or not user.check_password(password) or not user.is_active:
            return Response(
                {"detail": "Credenciales incorrectas."},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        token = RefreshToken.for_user(user)
        return Response(
            {
                "access": str(token.access_token),
                "refresh": str(token),
                "user": {
                    "id": user.id,
                    "email": user.email,
                    "username": user.username,
                },
            },
            status=status.HTTP_200_OK,
        )


PASSWORD_RESET_SUCCESS_MSG = (
    "Si el correo está registrado, recibirás un código para restablecer la contraseña."
)


class PasswordResetRequestView(APIView):
    """Envía un código de recuperación al email del usuario."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = PasswordResetRequestSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"]
        user = User.objects.filter(email__iexact=email, is_active=True).first()

        if user is not None:
            code = create_password_reset_token(user)
            threading.Thread(
                target=_send_password_reset_email_task,
                args=(user.pk, code),
                daemon=True,
            ).start()

        return Response(
            {"detail": PASSWORD_RESET_SUCCESS_MSG},
            status=status.HTTP_200_OK,
        )


class PasswordResetConfirmView(APIView):
    """Restablece la contraseña con el código recibido por email."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = PasswordResetConfirmSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        email = serializer.validated_data["email"]
        user = User.objects.filter(email__iexact=email, is_active=True).first()

        if user is None:
            return Response(
                {"detail": "Código inválido o expirado."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        token = verify_reset_code(user, serializer.validated_data["code"])
        if token is None:
            has_active = user.password_reset_tokens.filter(
                is_used=False,
                expires_at__gt=timezone.now(),
            ).exists()
            if has_active:
                detail = (
                    "Código incorrecto. Usa el último código recibido "
                    "(si pediste otro, el anterior ya no vale)."
                )
            else:
                detail = "Código inválido o expirado. Solicita uno nuevo."
            logger.warning(
                "Confirmación de reset fallida para %s (token activo: %s)",
                user.email,
                has_active,
            )
            return Response(
                {"detail": detail},
                status=status.HTTP_400_BAD_REQUEST,
            )

        from django.contrib.auth import password_validation

        try:
            password_validation.validate_password(
                serializer.validated_data["new_password"],
                user=user,
            )
        except Exception as exc:
            return Response(
                {"new_password": list(exc.messages)},
                status=status.HTTP_400_BAD_REQUEST,
            )

        user.set_password(serializer.validated_data["new_password"])
        user.save(update_fields=["password", "updated_at"])

        token.is_used = True
        token.save(update_fields=["is_used"])

        return Response(
            {"detail": "Contraseña restablecida correctamente."},
            status=status.HTTP_200_OK,
        )


class LogoutView(APIView):
    """Cierra sesión invalidando el refresh token."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        refresh = request.data.get("refresh")
        if not refresh:
            return Response(
                {"detail": "El campo 'refresh' es obligatorio."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            RefreshToken(refresh).blacklist()
        except Exception:
            return Response(
                {"detail": "Token inválido o ya expirado."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        return Response(
            {"detail": "Sesión cerrada correctamente."},
            status=status.HTTP_200_OK,
        )


class ProfileView(APIView):
    """Consulta y actualiza el perfil del usuario autenticado."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        serializer = ProfileSerializer(request.user)
        return Response(serializer.data, status=status.HTTP_200_OK)

    def patch(self, request):
        serializer = ProfileSerializer(
            request.user,
            data=request.data,
            partial=True,
            context={"request": request},
        )
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data, status=status.HTTP_200_OK)


class AvatarUploadView(APIView):
    """Sube un avatar para el usuario autenticado."""

    permission_classes = [IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        serializer = AvatarSerializer(data=request.data)
        if not serializer.is_valid():
            return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

        file = serializer.validated_data["avatar"]

        # Generar nombre único
        extension = file.name.split(".")[-1]
        filename = f"avatars/{request.user.id}/{uuid.uuid4()}.{extension}"
        # en producción subir a S3 en vez de almacenar localmente.
        path = default_storage.save(filename, file)
        url = default_storage.url(path)

        user = request.user
        user.avatar = url
        user.save(update_fields=["avatar", "updated_at"])

        return Response(
            {"avatar": url},
            status=status.HTTP_200_OK,
        )


class UserLocationUpdateView(generics.UpdateAPIView):
    # PUT /api/perfil/me/location/ Actualiza la latitud y longitud del usuario

    serializer_class = UserLocationUpdateSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        return self.request.user


class ChangePasswordView(APIView):
    """Cambia la contraseña del usuario autenticado."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = ChangePasswordSerializer(
            data=request.data,
            context={"request": request},
        )
        serializer.is_valid(raise_exception=True)

        request.user.set_password(
            serializer.validated_data["new_password"],
        )
        request.user.save(update_fields=["password", "updated_at"])

        return Response(
            {"detail": "Contraseña actualizada."},
            status=status.HTTP_200_OK,
        )


class DeleteAccountView(APIView):
    """Desactiva la cuenta del usuario (soft delete) e invalida sus tokens."""

    permission_classes = [IsAuthenticated]

    def delete(self, request):
        user = request.user

        for token in OutstandingToken.objects.filter(user=user):
            try:
                RefreshToken(token.token).blacklist()
            except Exception:
                pass

        user.is_active = False
        user.save(update_fields=["is_active", "updated_at"])
        return Response(
            {"detail": "Cuenta desactivada."},
            status=status.HTTP_200_OK,
        )


class UserGustosView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        categorias = request.user.preferred_categories.all()
        serializer = CategoriaBaseSerializer(categorias, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)

    def put(self, request):
        serializer = UserGustosSerializer(instance=request.user, data=request.data)
        serializer.is_valid(raise_exception=True)
        serializer.save()

        return Response(
            {"detail": "Gustos actualizados correctamente."}, status=status.HTTP_200_OK
        )


class GoogleAuthView(APIView):
    """Autentica con Google ID token: crea o recupera usuario y devuelve JWT."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = GoogleAuthSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        token = serializer.validated_data["id_token"]

        try:
            idinfo = google_id_token.verify_oauth2_token(
                token,
                google_requests.Request(),
                settings.GOOGLE_LOGIN_CLIENT_ID,
            )
        except ValueError:
            return Response(
                {"detail": "Token de Google inválido."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        email = idinfo.get("email")
        if not email:
            return Response(
                {"detail": "El token no contiene email."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        user, created = User.objects.get_or_create(
            email=email,
            defaults={"is_active": True},
        )

        if not user.is_active:
            return Response(
                {"detail": "Esta cuenta está desactivada."},
                status=status.HTTP_401_UNAUTHORIZED,
            )

        refresh = RefreshToken.for_user(user)
        return Response(
            {
                "access": str(refresh.access_token),
                "refresh": str(refresh),
                "user": {
                    "id": user.id,
                    "email": user.email,
                    "username": user.username,
                },
                "is_new_user": created,
            },
            status=status.HTTP_200_OK,
        )


class CheckUsernameView(APIView):
    """Comprueba si un username está disponible."""

    permission_classes = [AllowAny]

    def get(self, request):
        username = request.query_params.get("username", "").strip()

        if (
            not username
            or len(username) < 3
            or len(username) > 60
            or not re.match(r"^[\w]+$", username)
        ):
            return Response(
                {"error": "Username inválido"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        available = not User.objects.filter(username=username).exists()
        return Response(
            {"available": available},
            status=status.HTTP_200_OK,
        )
