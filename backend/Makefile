.PHONY: build up down restart logs shell dbshell migrate makemigrations \
       createsuperuser collectstatic test flush clean rebuild ps \
       import-dataset import-dataset-futuros import-dataset-dev rellenar-comarcas

# --- Docker Compose ---

build:
	docker compose build

up:
	docker compose up -d

up-build:
	docker compose up -d --build

down:
	docker compose down

restart:
	docker compose restart

rebuild: down up-build

clean:
	docker compose down -v --rmi local --remove-orphans

ps:
	docker compose ps

logs:
	docker compose logs -f

logs-web:
	docker compose logs -f web

logs-db:
	docker compose logs -f db

# --- Django (dentro del contenedor web) ---

shell:
	docker compose exec web python manage.py shell

dbshell:
	docker compose exec web python manage.py dbshell

migrate:
	docker compose exec web python manage.py migrate

makemigrations:
	docker compose exec web python manage.py makemigrations

createsuperuser:
	docker compose exec web python manage.py createsuperuser

collectstatic:
	docker compose exec web python manage.py collectstatic --noinput

test:
	docker compose exec web python manage.py test --noinput

flush:
	docker compose exec web python manage.py flush --noinput

# --- Importación de Datos (Dades Obertes) ---

LIMIT ?=
DESDE ?=
SOLO_ACTIVOS ?= --solo-activos

# Construimos los argumentos dinámicamente usando variables de Make
IMPORT_ARGS := $(SOLO_ACTIVOS)
ifneq ($(LIMIT),)
    IMPORT_ARGS += --limit $(LIMIT)
endif
ifneq ($(DESDE),)
    IMPORT_ARGS += --desde $(DESDE)
endif

import-dataset:
	docker compose exec web python manage.py importar_dades_obertes $(IMPORT_ARGS)

import-dataset-futuros:
	docker compose exec web python manage.py importar_dades_obertes --solo-futuros

rellenar-comarcas:
	docker compose exec web python manage.py rellenar_comarcas_ubicaciones

# --- Utilidades ---

bash:
	docker compose exec web bash

psql:
	docker compose exec db psql -U $${POSTGRES_USER:-aplec} -d $${POSTGRES_DB:-aplec}

pip-install:
	docker compose exec web pip install -r requirements.txt

check:
	docker compose exec web python manage.py check

showmigrations:
	docker compose exec web python manage.py showmigrations

help:
	@echo ""
	@echo "  Comandos disponibles:"
	@echo "  ─────────────────────────────────────────────"
	@echo "  make build            Construir imagenes"
	@echo "  make up               Levantar contenedores"
	@echo "  make up-build         Levantar y reconstruir"
	@echo "  make down             Parar contenedores"
	@echo "  make restart          Reiniciar contenedores"
	@echo "  make rebuild          Parar, reconstruir y levantar"
	@echo "  make clean            Parar y eliminar volumenes e imagenes"
	@echo "  make ps               Estado de los contenedores"
	@echo "  make logs             Ver logs (todos)"
	@echo "  make logs-web         Ver logs de web"
	@echo "  make logs-db          Ver logs de db"
	@echo "  ─────────────────────────────────────────────"
	@echo "  make shell            Shell de Django"
	@echo "  make dbshell          Shell de la base de datos"
	@echo "  make migrate          Ejecutar migraciones"
	@echo "  make makemigrations   Crear migraciones"
	@echo "  make createsuperuser  Crear superusuario"
	@echo "  make collectstatic    Recoger archivos estaticos"
	@echo "  make test             Ejecutar tests"
	@echo "  make flush            Vaciar base de datos"
	@echo "  make showmigrations   Mostrar estado de migraciones"
	@echo "  make check            Verificar configuracion de Django"
	@echo "  make import-dataset   Importar todos los eventos activos"
	@echo "  make import-dataset-futuros Importar solo eventos con inicio >= hoy"
	@echo "  make import-dataset-dev Importar 50 eventos (desarrollo)"
	@echo "  make rellenar-comarcas  Rellenar comarca en ubicaciones (GPS)"
	@echo "  ─────────────────────────────────────────────"
	@echo "  make bash             Bash en contenedor web"
	@echo "  make psql             Conectar a PostgreSQL"
	@echo "  make pip-install      Instalar dependencias"
	@echo "  make help             Mostrar esta ayuda"
	@echo ""
