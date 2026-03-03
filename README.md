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

---

## Licencia y contacto

Proyecto universitario. Ver documentación en cada carpeta (`backend/README.md`, `frontend/`) para más detalle.
