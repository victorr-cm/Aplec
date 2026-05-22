import os

from .base import *  # noqa: F401,F403
from .base import BASE_DIR, env

DEBUG = True

SECRET_KEY = env("SECRET_KEY", "django-insecure-dev-key-change-in-production-aplec-2026")

ALLOWED_HOSTS = ["*"]

# Database — PostgreSQL local (Docker)
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": env("POSTGRES_DB", "aplec_db"),
        "USER": env("POSTGRES_USER", "aplec_user"),
        "PASSWORD": env("POSTGRES_PASSWORD", "aplec_password"),
        "HOST": env("POSTGRES_HOST", "localhost"),
        "PORT": env("POSTGRES_PORT", "5432"),
    }
}

# CORS — permitir todo en desarrollo
CORS_ALLOW_ALL_ORIGINS = True

# Email — SMTP si está en .env (base.py); si no, consola en desarrollo
if not env("EMAIL_BACKEND") and not env("EMAIL_HOST"):
    EMAIL_BACKEND = "django.core.mail.backends.console.EmailBackend"

# Media files — almacenamiento local en desarrollo
# Carpeta donde Django guardará los archivos subidos por usuarios (imágenes, etc.)
MEDIA_ROOT = os.path.join(BASE_DIR, "media")
# Usar almacenamiento en el sistema de archivos local en lugar de S3
DEFAULT_FILE_STORAGE = "django.core.files.storage.FileSystemStorage"

# Throttling desactivado en desarrollo
REST_FRAMEWORK["DEFAULT_THROTTLE_CLASSES"] = []  # noqa: F405

# Logging más detallado
LOGGING["root"]["level"] = "DEBUG"  # noqa: F405


os.environ.setdefault("OAUTHLIB_INSECURE_TRANSPORT", "1")
