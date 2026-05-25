import re

from django.contrib.auth import password_validation

from rest_framework import serializers

from events.models import Categoria

from .models import User
from .password_reset import normalize_reset_code


class RegisterSerializer(serializers.Serializer):
    email = serializers.EmailField()
    username = serializers.CharField(min_length=3, max_length=20)
    password = serializers.CharField(write_only=True, min_length=8)
    password_confirm = serializers.CharField(write_only=True)

    def validate_email(self, value):
        if User.objects.filter(email=value).exists():
            raise serializers.ValidationError("Este email ya está registrado.")
        return value

    def validate_username(self, value):
        if not re.match(r"^[\w]+$", value):
            raise serializers.ValidationError(
                "Solo se permiten letras, números y guiones bajos.",
            )
        if User.objects.filter(username=value).exists():
            raise serializers.ValidationError(
                "Este nombre de usuario ya está en uso.",
            )
        return value

    def validate(self, attrs):
        if attrs["password"] != attrs["password_confirm"]:
            raise serializers.ValidationError(
                {"password_confirm": "Las contraseñas no coinciden."},  # NOSONAR
            )
        password_validation.validate_password(attrs["password"])
        return attrs

    def create(self, validated_data):
        validated_data.pop("password_confirm")
        return User.objects.create_user(
            email=validated_data["email"],
            password=validated_data["password"],
            username=validated_data["username"],
        )


class GoogleAuthSerializer(serializers.Serializer):
    id_token = serializers.CharField()


class LoginSerializer(serializers.Serializer):
    # Acepta email o nombre de usuario (el cliente envía el campo "email").
    email = serializers.CharField()
    password = serializers.CharField(write_only=True)


class ProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = [
            "id",
            "email",
            "username",
            "bio",
            "birth_date",
            "avatar",
            "location_text",
            "location_lat",
            "location_lon",
            "created_at",
        ]
        read_only_fields = ["id", "email", "avatar", "created_at"]

    def validate_username(self, value):
        user = self.context["request"].user
        if User.objects.filter(username=value).exclude(pk=user.pk).exists():
            raise serializers.ValidationError(
                "Este nombre de usuario ya está en uso.",
            )
        return value


class AvatarSerializer(serializers.Serializer):
    avatar = serializers.ImageField()

    class Meta:
        model = User
        fields = ["avatar"]

    MAX_SIZE = 5 * 1024 * 1024  # 5 MB
    ALLOWED_TYPES = ("image/jpeg", "image/png", "image/webp")

    def validate_avatar(self, value):
        # Validar tamaño maximo
        if value.size > self.MAX_SIZE:
            raise serializers.ValidationError(
                "El archivo no puede superar 5 MB.",
            )
        # Validar tipo MIME
        if value.content_type not in self.ALLOWED_TYPES:
            raise serializers.ValidationError(
                "Formato no permitido. Usa JPEG, PNG o WebP.",
            )
        return value


class UserLocationUpdateSerializer(serializers.ModelSerializer):
    class Meta:
        model = User
        fields = ["location_lat", "location_lon", "location_text"]


class PasswordResetRequestSerializer(serializers.Serializer):
    email = serializers.EmailField()


class PasswordResetConfirmSerializer(serializers.Serializer):
    email = serializers.EmailField()
    code = serializers.CharField(min_length=1, max_length=12)
    new_password = serializers.CharField(write_only=True, min_length=8)
    new_password_confirm = serializers.CharField(write_only=True)

    def validate_code(self, value):
        normalized = normalize_reset_code(value)
        if len(normalized) != 6 or not normalized.isdigit():
            raise serializers.ValidationError(
                "El código debe tener 6 dígitos.",
            )
        return normalized

    def validate(self, attrs):
        if attrs["new_password"] != attrs["new_password_confirm"]:
            raise serializers.ValidationError(
                {"new_password_confirm": "Las contraseñas no coinciden."},  # NOSONAR
            )
        return attrs


class ChangePasswordSerializer(serializers.Serializer):
    old_password = serializers.CharField(write_only=True)
    new_password = serializers.CharField(write_only=True, min_length=8)
    new_password_confirm = serializers.CharField(write_only=True)

    def validate_old_password(self, value):
        user = self.context["request"].user
        if not user.check_password(value):
            raise serializers.ValidationError(
                "La contraseña actual es incorrecta.",
            )
        return value

    def validate(self, attrs):
        if attrs["new_password"] != attrs["new_password_confirm"]:
            raise serializers.ValidationError(
                {"new_password_confirm": "Las contraseñas no coinciden."},  # NOSONAR
            )
        password_validation.validate_password(
            attrs["new_password"],
            user=self.context["request"].user,
        )
        return attrs


class CategoriaBaseSerializer(serializers.ModelSerializer):

    class Meta:
        model = Categoria
        fields = ["id", "nombre"]


class UserGustosSerializer(serializers.Serializer):
    # Serializer para el PUT, recibe lista de IDs y valida
    categoria = serializers.ListField(child=serializers.IntegerField(), write_only=True)

    def validate_categoria(self, value):
        if not value:
            return []

        categorias_validas = Categoria.objects.filter(id__in=value, activa=True)
        if len(categorias_validas) != len(set(value)):
            raise serializers.ValidationError(
                "Uno o más IDs proporcionados no existen o las categorías no están activas."
            )
        return categorias_validas

    def update(self, instance, validated_data):

        instance.preferred_categories.set(validated_data["categoria"])
        return instance
