import os
from datetime import timedelta
from pathlib import Path

BASE_DIR = Path(__file__).resolve().parent.parent.parent


REDIS_URL = "redis://redis:6379/0"


def env(key, default=None):
    """Lee una variable de entorno o devuelve el default."""
    return os.environ.get(key, default)


# ---------- Security ----------
# SECRET_KEY se define en local.py / production.py


# ---------- Apps ----------

DJANGO_APPS = [
    "django.contrib.admin",
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.messages",
    "django.contrib.staticfiles",
]

THIRD_PARTY_APPS = [
    "rest_framework",
    "rest_framework_simplejwt",
    "rest_framework_simplejwt.token_blacklist",
    "rest_framework.authtoken",
    "django_filters",
    "corsheaders",
    "storages",
    "drf_spectacular",
]

LOCAL_APPS = [
    "users",
    "events.apps.EventsConfig",
    "gamification",
    "moderation",
    "notifications",
    "feed",
    "chat",  # Sistema de chat en tiempo real
]

# Daphne debe estar antes de django.contrib.staticfiles para ASGI
INSTALLED_APPS = ["daphne"] + DJANGO_APPS + THIRD_PARTY_APPS + LOCAL_APPS


# ---------- Middleware ----------

MIDDLEWARE = [
    "django.middleware.security.SecurityMiddleware",
    "config.middleware.UTF8CharsetMiddleware",
    "corsheaders.middleware.CorsMiddleware",
    "django.contrib.sessions.middleware.SessionMiddleware",
    "django.middleware.common.CommonMiddleware",
    "django.middleware.csrf.CsrfViewMiddleware",
    "django.contrib.auth.middleware.AuthenticationMiddleware",
    "django.contrib.messages.middleware.MessageMiddleware",
    "django.middleware.clickjacking.XFrameOptionsMiddleware",
]


# ---------- URL / WSGI / ASGI ----------

ROOT_URLCONF = "config.urls"

WSGI_APPLICATION = "config.wsgi.application"
ASGI_APPLICATION = "config.asgi.application"

TEMPLATES = [
    {
        "BACKEND": "django.template.backends.django.DjangoTemplates",
        "DIRS": [],
        "APP_DIRS": True,
        "OPTIONS": {
            "context_processors": [
                "django.template.context_processors.request",
                "django.contrib.auth.context_processors.auth",
                "django.contrib.messages.context_processors.messages",
            ],
        },
    },
]


# ---------- Auth ----------

AUTH_USER_MODEL = "users.User"

AUTHENTICATION_BACKENDS = [
    "django.contrib.auth.backends.ModelBackend",
]

AUTH_PASSWORD_VALIDATORS = [
    {"NAME": "django.contrib.auth.password_validation.UserAttributeSimilarityValidator"},
    {"NAME": "django.contrib.auth.password_validation.MinimumLengthValidator"},
    {"NAME": "django.contrib.auth.password_validation.CommonPasswordValidator"},
    {"NAME": "django.contrib.auth.password_validation.NumericPasswordValidator"},
]

# Database is configured in local.py / production.py


# ---------- Internacionalización ----------

LANGUAGE_CODE = "es"

TIME_ZONE = "Europe/Madrid"

USE_I18N = True

USE_TZ = True

# Charset configuration for proper UTF-8 handling
FILE_CHARSET = "utf-8"
DEFAULT_CHARSET = "utf-8"


# ---------- Archivos estáticos y media ----------

STATIC_URL = "/static/"
STATIC_ROOT = BASE_DIR / "staticfiles"

MEDIA_URL = "/media/"
MEDIA_ROOT = BASE_DIR / "media"


# ---------- Django REST Framework ----------

REST_FRAMEWORK = {
    "DEFAULT_AUTHENTICATION_CLASSES": [
        "rest_framework_simplejwt.authentication.JWTAuthentication",
    ],
    "DEFAULT_PERMISSION_CLASSES": [
        "rest_framework.permissions.AllowAny",
    ],
    "DEFAULT_PAGINATION_CLASS": "rest_framework.pagination.PageNumberPagination",
    "PAGE_SIZE": 20,
    "DEFAULT_FILTER_BACKENDS": [
        "django_filters.rest_framework.DjangoFilterBackend",
        "rest_framework.filters.SearchFilter",
        "rest_framework.filters.OrderingFilter",
    ],
    "DEFAULT_SCHEMA_CLASS": "drf_spectacular.openapi.AutoSchema",
    "DEFAULT_THROTTLE_CLASSES": [
        "rest_framework.throttling.AnonRateThrottle",
        "rest_framework.throttling.UserRateThrottle",
    ],
    "DEFAULT_THROTTLE_RATES": {
        "anon": "100/hour",
        "user": "1000/hour",
    },
    "DEFAULT_RENDERER_CLASSES": [
        "rest_framework.renderers.JSONRenderer",
    ],
}


# ---------- Cache (Redis) ----------

CACHES = {
    "default": {
        "BACKEND": "django_redis.cache.RedisCache",
        "LOCATION": env("REDIS_URL", "redis://redis:6379/1"),
        "OPTIONS": {
            "CLIENT_CLASS": "django_redis.client.DefaultClient",
            "IGNORE_EXCEPTIONS": True,  # fallback silencioso a DB si Redis no está disponible
        },
        "TIMEOUT": 300,  # 5 minutos por defecto
    }
}


# ---------- Simple JWT ----------

SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(minutes=30),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=7),
    "ROTATE_REFRESH_TOKENS": True,
    "BLACKLIST_AFTER_ROTATION": True,
    "AUTH_HEADER_TYPES": ("Bearer",),
    "USER_ID_FIELD": "id",
    "USER_ID_CLAIM": "user_id",
}


# ---------- DRF Spectacular ----------

SPECTACULAR_SETTINGS = {
    "TITLE": "L'APLEC API",
    "DESCRIPTION": "API de la agenda cultural de Catalunya",
    "VERSION": "1.0.0",
    "SERVE_INCLUDE_SCHEMA": False,
}


# ---------- Email ----------

DEFAULT_FROM_EMAIL = env("DEFAULT_FROM_EMAIL", "no-reply@aplec.local")
EMAIL_BACKEND = env(
    "EMAIL_BACKEND",
    "django.core.mail.backends.console.EmailBackend",
)
EMAIL_HOST = env("EMAIL_HOST", "")
EMAIL_PORT = int(env("EMAIL_PORT", "587"))
EMAIL_HOST_USER = env("EMAIL_HOST_USER", "")
EMAIL_HOST_PASSWORD = env("EMAIL_HOST_PASSWORD", "")
EMAIL_USE_TLS = env("EMAIL_USE_TLS", "true").lower() in ("1", "true", "yes")


# ---------- Google OAuth ----------

# Login con Google (ID token verification)
GOOGLE_LOGIN_CLIENT_ID = env("GOOGLE_LOGIN_CLIENT_ID", "")

# Google Calendar OAuth (authorization code flow)
GOOGLE_CALENDAR_CLIENT_ID = env("GOOGLE_CALENDAR_CLIENT_ID", "")
GOOGLE_CALENDAR_CLIENT_SECRET = env("GOOGLE_CALENDAR_CLIENT_SECRET", "")
GOOGLE_CALENDAR_REDIRECT_URI = env("GOOGLE_CALENDAR_REDIRECT_URI", "/api/google/callback/")
GOOGLE_CALENDAR_OAUTH_SUCCESS_REDIRECT = env("GOOGLE_CALENDAR_OAUTH_SUCCESS_REDIRECT", "/")


# ---------- AirTrack External API ----------
AIR_TRACK_API_URL = env(
    "AIR_TRACK_API_URL", "http://nattech.fib.upc.edu:40550/api/external/events"
)
AIR_TRACK_API_KEY = env("AIR_TRACK_API_KEY", "")


# ---------- Misc ----------

DEFAULT_AUTO_FIELD = "django.db.models.BigAutoField"


# ---------- Geolocalización ----------
GEOLOCATION_MAX_DISTANCE_METERS = 500  # Radio máximo permitido
GEOLOCATION_TIME_MARGIN_HOURS = 2  # Margen temporal antes/después del evento


# ---------- Logging ----------

LOGGING = {
    "version": 1,
    "disable_existing_loggers": False,
    "formatters": {
        "verbose": {
            "format": "[{asctime}] {levelname} {name} {message}",
            "style": "{",
        },
    },
    "handlers": {
        "console": {
            "class": "logging.StreamHandler",
            "formatter": "verbose",
        },
    },
    "root": {
        "handlers": ["console"],
        "level": "INFO",
    },
    "loggers": {
        "django": {
            "handlers": ["console"],
            "level": "INFO",
            "propagate": False,
        },
    },
}


# ---------- Celery ----------

CELERY_BROKER_URL = env("CELERY_BROKER_URL", REDIS_URL)
CELERY_RESULT_BACKEND = env("CELERY_RESULT_BACKEND", REDIS_URL)
CELERY_ACCEPT_CONTENT = ["json"]
CELERY_TASK_SERIALIZER = "json"
CELERY_RESULT_SERIALIZER = "json"
CELERY_TIMEZONE = TIME_ZONE

EVENT_SYNC_INTERVAL_SECONDS = int(env("EVENT_SYNC_INTERVAL_SECONDS", 86400))

CELERY_BEAT_SCHEDULE = {
    "send-event-reminders-every-hour": {
        "task": "notifications.tasks.check_upcoming_events_reminders",
        "schedule": 3600.0,  # Cada hora
    },
    "check-user-inactivity-daily": {
        "task": "notifications.tasks.check_user_inactivity",
        "schedule": 86400.0,  # Cada 24 horas (una vez al día)
    },
    "sync-dataset-events": {
        "task": "events.tasks.sync_dataset_events",
        "schedule": float(EVENT_SYNC_INTERVAL_SECONDS),
    },
}


# ---------- Django Channels ----------

CHANNEL_LAYERS = {
    "default": {
        "BACKEND": "channels_redis.core.RedisChannelLayer",
        "CONFIG": {
            "hosts": [env("REDIS_URL", REDIS_URL)],
            "capacity": 1500,  # Máximo de mensajes en memoria por canal
            "expiry": 10,  # TTL de mensajes en segundos
        },
    },
}


# ---------- Chat Configuration ----------

# Rate limiting para mensajes de chat
CHAT_RATE_LIMIT_MESSAGES = 10  # Mensajes por ventana
CHAT_RATE_LIMIT_WINDOW = 60  # Segundos

# Longitud máxima de mensajes
CHAT_MESSAGE_MAX_LENGTH = 500

# Lista de palabras prohibidas (expandir según necesidad)
CHAT_BANNED_WORDS = [
    "puta",
    "puto",
    "gilipollas",
    "imbecil",
    "idiota",
    "mierda",
    # Añadir más palabras según sea necesario
]

# Días después del evento en que el chat pasa a solo lectura
CHAT_READONLY_DAYS_AFTER_EVENT = 7
