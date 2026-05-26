from .base import *  # noqa: F401,F403
from .base import env

DEBUG = False

SECRET_KEY = env("SECRET_KEY")

ALLOWED_HOSTS = env("ALLOWED_HOSTS", "").split(",")

# Database — Amazon RDS
DATABASES = {
    "default": {
        "ENGINE": "django.db.backends.postgresql",
        "NAME": env("POSTGRES_DB"),
        "USER": env("POSTGRES_USER"),
        "PASSWORD": env("POSTGRES_PASSWORD"),
        "HOST": env("POSTGRES_HOST"),
        "PORT": env("POSTGRES_PORT", "5432"),
        "OPTIONS": {
            "sslmode": "require",
        },
    }
}

# CORS — solo orígenes permitidos
CORS_ALLOWED_ORIGINS = env("CORS_ALLOWED_ORIGINS", "").split(",")

# Amazon S3 — almacenamiento de archivos en producción
AWS_ACCESS_KEY_ID = env("AWS_ACCESS_KEY_ID")
AWS_SECRET_ACCESS_KEY = env("AWS_SECRET_ACCESS_KEY")
AWS_STORAGE_BUCKET_NAME = env("AWS_S3_BUCKET", "aplec-media")
AWS_S3_REGION_NAME = env("AWS_S3_REGION", "eu-west-3")
AWS_S3_CUSTOM_DOMAIN = f"{AWS_STORAGE_BUCKET_NAME}.s3.{AWS_S3_REGION_NAME}.amazonaws.com"
AWS_S3_OBJECT_PARAMETERS = {
    "CacheControl": "max-age=86400",
}
AWS_DEFAULT_ACL = None
AWS_S3_FILE_OVERWRITE = False

AWS_LOCATION = "media"
MEDIA_URL = f"https://{AWS_S3_CUSTOM_DOMAIN}/{AWS_LOCATION}/"

STORAGES = {
    "default": {
        "BACKEND": "storages.backends.s3boto3.S3Boto3Storage",
    },
    "staticfiles": {
        "BACKEND": "django.contrib.staticfiles.storage.StaticFilesStorage",
    },
}

# Security headers
# USE_HTTPS=True activa HTTPS-only cookies, SSL redirect y HSTS.
# Déjalo en False mientras el servidor no tenga TLS configurado (p.ej. sin ALB/Certbot).
_USE_HTTPS = env("USE_HTTPS", "False").lower() == "true"

SECURE_BROWSER_XSS_FILTER = True
SECURE_CONTENT_TYPE_NOSNIFF = True
SECURE_SSL_REDIRECT = _USE_HTTPS
SESSION_COOKIE_SECURE = _USE_HTTPS
CSRF_COOKIE_SECURE = _USE_HTTPS
SECURE_HSTS_SECONDS = 31536000 if _USE_HTTPS else 0
SECURE_HSTS_INCLUDE_SUBDOMAINS = _USE_HTTPS
SECURE_HSTS_PRELOAD = _USE_HTTPS

# Trust the X-Forwarded-Proto header set by the upstream HTTPS-terminating proxy
# (host nginx → docker nginx → Daphne). Required so request.is_secure() is True
# and request.build_absolute_uri() returns https://, which oauthlib needs for
# the Google Calendar OAuth callback.
if _USE_HTTPS:
    SECURE_PROXY_SSL_HEADER = ("HTTP_X_FORWARDED_PROTO", "https")

# Email — proveedor real (SES, SendGrid, etc.)
EMAIL_BACKEND = env(
    "EMAIL_BACKEND",
    "django.core.mail.backends.smtp.EmailBackend",
)


def _require_env_vars(*names):
    missing = [name for name in names if not env(name)]
    if missing:
        raise RuntimeError(
            "Missing required environment variables in production: " + ", ".join(missing)
        )


_require_env_vars(
    "GOOGLE_LOGIN_CLIENT_ID",
)
