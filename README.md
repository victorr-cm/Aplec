# L'APLEC

Agenda cultural de Catalunya con gamificación. Proyecto full stack: backend API REST (Django) y aplicación móvil/web (Flutter).

## Estructura del repositorio

```
Aplec/
├── backend/     # API Django + Django REST Framework + PostgreSQL (Docker)
├── frontend/    # App Flutter (Android, iOS, web)
└── README.md    # Este archivo
```

---

## Requisitos generales

- **Backend:** Docker y Docker Compose (y opcionalmente `make`)
- **Frontend:** [Flutter SDK](https://docs.flutter.dev/get-started/install) (y Android Studio / Xcode si vas a desarrollar para móvil)

---

## Backend (API)

1. Entra en la carpeta del backend:
   ```bash
   cd backend
   ```

2. Crea el archivo de entorno a partir del ejemplo:
   ```bash
   cp .env.example .env
   ```
   Edita `.env` si quieres cambiar la clave secreta o las credenciales de la base de datos (por defecto `aplec`/`aplec`).

3. Levanta los servicios con Docker:
   ```bash
   make up-build
   ```
   (O sin make: `docker compose up -d --build`)

4. La API queda disponible en **http://localhost:8001**. El admin de Django en **http://localhost:8001/admin/** (crea un superusuario con `make createsuperuser`).

Más comandos y detalles en **[backend/README.md](backend/README.md)**.

---

## Frontend (Flutter)

1. Entra en la carpeta del frontend:
   ```bash
   cd frontend
   ```

2. Instala dependencias:
   ```bash
   flutter pub get
   ```

3. Ejecuta la app:
   - Web: `flutter run -d chrome`
   - Android/iOS: conecta un dispositivo o inicia un emulador y ejecuta `flutter run`

Ver `flutter doctor` si falta configurar el entorno (Android SDK, etc.).

---

## Resumen rápido para nuevos en el equipo

| Paso | Backend | Frontend |
|-----|---------|----------|
| 1 | `cd backend` | `cd frontend` |
| 2 | `cp .env.example .env` | — |
| 3 | `make up-build` | `flutter pub get` |
| 4 | Abrir http://localhost:8001 | `flutter run -d chrome` (o otro dispositivo) |

<<<<<<< HEAD
---

## Setup para desarrollo

### Instalar pre-commit hooks (solo la primera vez)

Desde la **raíz del repo** (`Aplec/`):

```bash
pip install -r backend/requirements-dev.txt
pre-commit install
```

Esto instala hooks que se ejecutan automáticamente antes de cada commit:

| Hook | Qué hace | Aplica a |
|------|----------|----------|
| **black** | Formatea código Python | `backend/` |
| **flake8** | Lint de código Python | `backend/` |
| **isort** | Ordena imports Python | `backend/` |
| **dart format** | Formatea código Dart | `frontend/` |
| **flutter analyze** | Lint de código Dart | `frontend/` |
| trailing-whitespace | Elimina espacios al final de línea | Todo |
| end-of-file-fixer | Asegura newline al final | Todo |
| check-yaml | Valida archivos YAML | Todo |
| check-merge-conflict | Detecta marcadores de conflicto | Todo |

Si algún hook falla, el commit se bloquea. Black, isort y dart format auto-corrigen los archivos — solo hay que hacer `git add` de nuevo y re-commitear.

### Ejecutar manualmente en todo el proyecto

```bash
pre-commit run --all-files
```

**Requisitos:** Python 3.x y Flutter SDK en el PATH.

---

## Licencia y contacto

Proyecto universitario. Ver documentación en cada carpeta (`backend/README.md`, `frontend/`) para más detalle.
=======
---
>>>>>>> origin/develop
