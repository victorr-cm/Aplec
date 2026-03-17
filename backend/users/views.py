import logging
import uuid

from rest_framework_simplejwt.token_blacklist.models import OutstandingToken
from rest_framework_simplejwt.tokens import RefreshToken

from django.contrib.auth import authenticate
from django.core.files.storage import default_storage

from rest_framework import status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .serializers import (
    AvatarSerializer,
    CategoriaBaseSerializer,
    ChangePasswordSerializer,
    LoginSerializer,
    ProfileSerializer,
    RegisterSerializer,
    UserGustosSerializer,
)

logger = logging.getLogger(__name__)


class RegisterView(APIView):
    """Registra un nuevo usuario con email y contraseña."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = RegisterSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()
        return Response(
            {"id": user.id, "email": user.email},
            status=status.HTTP_201_CREATED,
        )


class LoginView(APIView):
    """Autentica al usuario y devuelve tokens JWT."""

    permission_classes = [AllowAny]

    def post(self, request):
        serializer = LoginSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        user = authenticate(
            request,
            email=serializer.validated_data["email"],
            password=serializer.validated_data["password"],
        )

        if user is None:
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
        # TODO: en producción subir a S3 en vez de almacenar localmente.
        path = default_storage.save(filename, file)
        url = default_storage.url(path)

        user = request.user
        user.avatar = url
        user.save(update_fields=["avatar", "updated_at"])

        return Response(
            {"avatar": url},
            status=status.HTTP_200_OK,
        )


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
