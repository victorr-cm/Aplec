# Backend L'APLEC

Backend API REST del proyecto **L'APLEC**, agenda cultural de Catalunya con gamificación. Desarrollado con Django y Django REST Framework.

## Stack actual

- **Django 6** + **Django REST Framework** — API REST
- **PostgreSQL 16** — Base de datos
- **Docker + Docker Compose** — Entorno local
- **SimpleJWT** — Autenticación JWT
- **django-filter** — Filtros en endpoints
- **django-storages + boto3** — S3 en producción
- **django-cors-headers** — CORS para el frontend (Flutter)
- **drf-spectacular** — Documentación OpenAPI
- **gunicorn** — Servidor WSGI en producción

## Estructura del proyecto

```
backend/
├── config/                # Proyecto Django (settings, urls, wsgi)
│   ├── settings/
│   │   ├── base.py        # Configuración compartida
│   │   ├── local.py       # Desarrollo (Docker local)
│   │   └── production.py  # Producción (AWS)
│   ├── urls.py
│   ├── wsgi.py
│   └── asgi.py
├── users/                 # App usuarios (cuentas, perfiles, auth JWT)
├── events/                # App eventos
├── gamification/          # App gamificación
├── notifications/         # App notificaciones
├── moderation/            # App moderación
├── manage.py
├── requirements.txt
├── requirements-dev.txt   # Dependencias de desarrollo (pre-commit, black, isort)
├── Dockerfile
├── docker-compose.yml
├── docker-compose.override.yml
├── .pre-commit-config.yaml
├── setup.cfg              # Config flake8 + isort
├── pyproject.toml         # Config black
├── .env.example
└── Makefile
```

## Requisitos

- Docker y Docker Compose
- (Opcional) `make` para usar los atajos del Makefile

## Configuración

1. Copia el archivo de ejemplo de variables de entorno:

   ```bash
   cp .env.example .env
   ```

2. Edita `.env` y ajusta si hace falta:
   - `SECRET_KEY` — Clave secreta de Django (cambiar en producción)
   - `POSTGRES_DB`, `POSTGRES_USER`, `POSTGRES_PASSWORD` — Credenciales de PostgreSQL
   - `POSTGRES_HOST` — En Docker usar `db`; en local `localhost`
   - `SOCRATA_APP_TOKEN` — Token de la API de Dades Obertes (opcional, pero recomendado para evitar límites).

## Importación de Datos (Dades Obertes)

El sistema permite importar eventos culturales directamente desde el portal de Dades Obertes de la Generalitat de Catalunya.

### Pasos para el volcado inicial:

1. **Configurar el Token**: Asegúrate de añadir el `SOCRATA_APP_TOKEN` proporcionado al archivo `.env`.

2. **Ejecutar el volcado**:
  Desde la carpeta `backend/`, ejecuta:
  ```bash
  make import-dataset
  ```
  Este comando importará por defecto todos los eventos que **no hayan finalizado** (activos).

3. **Parámetros avanzados**:
  Puedes personalizar la importación pasando variables al comando `make`:
  - `LIMIT`: Limitar el número de registros (ej: `make import-dataset LIMIT=50`).
  - `DESDE`: Importar eventos desde una fecha YYYY-MM-DD (ej: `make import-dataset DESDE=2026-06-01`).
  - `SOLO_ACTIVOS`: Vacío para importar todo el histórico con eventos ya finalizados (ej: `make import-dataset SOLO_ACTIVOS=""`).
  - `make import-dataset-futuros`: Solo eventos con `fecha_inicio >= hoy` (mismo criterio que la sync automática).

### Filtros de fecha

| Flag / Make | Criterio |
|-------------|----------|
| `--solo-activos` | Eventos que **no han terminado** (`fecha_fin >= hoy`, o sin fin y inicio reciente). Incluye eventos que empezaron hace días pero siguen activos. |
| `--solo-futuros` | Eventos que **empiezan hoy o después** (`data_inici >= hoy`). |

### Sincronización automática (Celery Beat)

La tarea `events.tasks.sync_dataset_events` importa periódicamente eventos futuros nuevos del dataset (idempotente: no duplica por `external_id`).

- **Intervalo**: variable de entorno `EVENT_SYNC_INTERVAL_SECONDS` (por defecto `86400`, una vez al día).
- **Servicios**: en desarrollo, `celery-worker` y `celery-beat` del `docker-compose.yml`; en producción, los mismos servicios en `docker-compose.prod.yml`.
- **Prueba manual** (equivalente a una ejecución de la tarea):

  ```bash
  docker compose exec web python manage.py importar_dades_obertes --solo-futuros
  ```

## Ejecución con Docker

Todos los comandos se ejecutan **desde la carpeta `backend/`**.

### Primera vez o después de cambios en imagen/dependencias

```bash
make up-build
```

o, sin make:

```bash
docker compose up -d --build
```

El servicio web escucha en **http://localhost:8001**. La base de datos en el puerto 5433 (para no colisionar con un PostgreSQL local).

### Aplicar migraciones

```bash
make migrate
```

### Solo levantar contenedores (ya construidos)

```bash
make up
```

### Parar

```bash
make down
```

## Setup para desarrollo

Ver la sección de pre-commit en el [README de la raíz](../README.md#setup-para-desarrollo).

## Comandos Make

Ejecuta `make help` para ver la lista en la terminal.

### Docker

| Comando       | Descripción                          |
|---------------|--------------------------------------|
| `make build`  | Construir imágenes                   |
| `make up`     | Levantar contenedores en segundo plano |
| `make up-build` | Levantar y reconstruir imágenes   |
| `make down`   | Parar contenedores                   |
| `make restart`| Reiniciar contenedores               |
| `make rebuild`| Parar, reconstruir y levantar        |
| `make clean`  | Parar y eliminar volúmenes e imágenes locales |
| `make ps`     | Estado de los contenedores           |
| `make logs`   | Ver logs de todos los servicios      |
| `make logs-web` | Ver logs del servicio web         |
| `make logs-db`  | Ver logs de PostgreSQL            |

### Django

| Comando            | Descripción                    |
|--------------------|--------------------------------|
| `make migrate`     | Aplicar migraciones            |
| `make makemigrations` | Crear migraciones          |
| `make createsuperuser` | Crear superusuario admin  |
| `make shell`       | Shell interactivo de Django    |
| `make dbshell`     | Conectar a la base de datos (Django dbshell) |
| `make collectstatic` | Recoger archivos estáticos  |
| `make test`       | Ejecutar tests                 |
| `make flush`      | Vaciar la base de datos        |
| `make showmigrations` | Ver estado de migraciones |
| `make check`      | Verificar configuración Django |
| `make import-dataset` | Importar eventos desde el dataset oficial |
| `make import-dataset-futuros` | Importar solo eventos futuros (sync manual) |

### Utilidades

| Comando         | Descripción                          |
|-----------------|--------------------------------------|
| `make bash`     | Entrar con bash al contenedor web    |
| `make psql`     | Conectar a PostgreSQL (psql)        |
| `make pip-install` | Instalar dependencias en el contenedor |
| `make help`     | Mostrar ayuda de comandos make       |

## Admin de Django

Con los contenedores levantados y migraciones aplicadas:

1. Crea un superusuario: `make createsuperuser`
2. Abre http://localhost:8001/admin/ e inicia sesión.

## Documentación API

Con los contenedores levantados: http://localhost:8001/api/docs/ (Swagger UI).

## Notas

- En desarrollo se usa `docker-compose.override.yml`: el código se monta como volumen y el comando es `runserver` (recarga automática).
- Sin el override (CI/producción), el CMD del Dockerfile usa **gunicorn**.
- Los settings se seleccionan con `DJANGO_SETTINGS_MODULE`: el override inyecta `config.settings.local`, el Dockerfile usa `config.settings.production`.
