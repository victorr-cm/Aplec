# Backend L'APLEC

Backend API REST del proyecto **L'APLEC**, agenda cultural de Catalunya con gamificación. Desarrollado con Django y Django REST Framework.

## Stack actual

- **Django 6** + **Django REST Framework** — API REST
- **PostgreSQL 16** — Base de datos
- **Docker + Docker Compose** — Entorno local
- **python-dotenv** — Variables de entorno
- **django-cors-headers** — CORS para el frontend (Flutter)
- **gunicorn** — Servidor WSGI en producción

## Estructura del proyecto

```
backend/
├── aplec/              # Proyecto Django (settings, urls, wsgi)
├── users/              # App usuarios (cuentas, perfiles, auth)
├── events/             # App eventos
├── gamification/       # App gamificación
├── notifications/      # App notificaciones
├── moderation/         # App moderación
├── manage.py
├── requirements.txt
├── Dockerfile
├── docker-compose.yml
├── docker-compose.override.yml   # runserver en desarrollo
├── entrypoint.sh                # Espera DB + migrate antes de arrancar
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
   - `DEBUG` — `True` en desarrollo
   - `DB_NAME`, `DB_USER`, `DB_PASSWORD` — Credenciales de PostgreSQL (por defecto `aplec`)
   - `DB_HOST` — En Docker usar `db`; en local `localhost`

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

El servicio web escucha en **http://localhost:8001** (puerto 8001 según tu configuración). La base de datos en el puerto 5432.

El `entrypoint.sh` espera a que PostgreSQL esté listo, ejecuta las migraciones y luego arranca el servidor (en desarrollo: `runserver`; en imagen sin override: gunicorn).

### Solo levantar contenedores (ya construidos)

```bash
make up
```

### Parar

```bash
make down
```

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

## Notas

- En desarrollo se usa `docker-compose.override.yml`: el código se monta como volumen y el comando es `runserver` (recarga automática).
- Sin el override (por ejemplo en CI/producción), el CMD del Dockerfile usa **gunicorn** en el puerto 8001.
- `AUTH_USER_MODEL` está comentado en `settings.py`; cuando definas el modelo `User` en la app `users`, descoméntalo y pon `AUTH_USER_MODEL = 'users.User'`.
