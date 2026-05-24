import hashlib
import logging
import secrets
from datetime import timedelta

from django.conf import settings
from django.core.mail import send_mail
from django.utils import timezone

from .models import PasswordResetToken, User

logger = logging.getLogger(__name__)

CODE_LENGTH = 6
CODE_EXPIRY = timedelta(hours=1)


def normalize_reset_code(code: str) -> str:
    """Normaliza el código: solo dígitos y 6 caracteres (rellena ceros a la izquierda)."""
    digits = "".join(ch for ch in code.strip() if ch.isdigit())
    if not digits or len(digits) > CODE_LENGTH:
        return digits
    return digits.zfill(CODE_LENGTH)


def _hash_code(code: str) -> str:
    return hashlib.sha256(normalize_reset_code(code).encode()).hexdigest()


def generate_reset_code() -> str:
    return f"{secrets.randbelow(10**CODE_LENGTH):0{CODE_LENGTH}d}"


def create_password_reset_token(user: User) -> str:
    """Invalida tokens previos, crea uno nuevo y devuelve el código en claro."""
    PasswordResetToken.objects.filter(user=user, is_used=False).update(is_used=True)

    code = generate_reset_code()
    PasswordResetToken.objects.create(
        user=user,
        token_hash=_hash_code(code),
        expires_at=timezone.now() + CODE_EXPIRY,
    )
    return code


def verify_reset_code(user: User, code: str) -> PasswordResetToken | None:
    normalized = normalize_reset_code(code)
    if len(normalized) != CODE_LENGTH:
        return None
    token_hash = _hash_code(normalized)
    return (
        PasswordResetToken.objects.filter(
            user=user,
            token_hash=token_hash,
            is_used=False,
            expires_at__gt=timezone.now(),
        )
        .order_by("-created_at")
        .first()
    )


def send_password_reset_email(user: User, code: str) -> bool:
    subject = "Código para restablecer tu contraseña - L'APLEC"
    message = (
        f"Hola,\n\n"
        f"Has solicitado restablecer la contraseña de tu cuenta en L'APLEC.\n\n"
        f"Tu código de verificación es: {code}\n\n"
        f"Este código expira en 1 hora.\n\n"
        f"Si no has solicitado este cambio, puedes ignorar este correo.\n\n"
        f"— El equipo de L'APLEC"
    )
    from_email = getattr(settings, "DEFAULT_FROM_EMAIL", "no-reply@aplec.local")

    try:
        send_mail(
            subject,
            message,
            from_email,
            [user.email],
            fail_silently=False,
        )
        return True
    except Exception:
        logger.exception(
            "No se pudo enviar el email de recuperación a %s",
            user.email,
        )
        return False
