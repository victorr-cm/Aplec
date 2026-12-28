# L'APLEC

Agenda cultural de Catalunya con gamificación: descubre eventos deslizando tarjetas, organiza eventos privados con acceso por QR y colecciona insignias por asistir.

Proyecto full stack en equipo de siete personas para la asignatura **PES** (Projecte d'Enginyeria del Software) de la **FIB, UPC**, entre marzo y mayo de 2026.

## Capturas

| Swipe feed | Detalle del evento | Inicio |
|:---:|:---:|:---:|
| <img src="docs/screenshots/swipe.gif" alt="Descubrir eventos deslizando tarjetas" width="240"> | <img src="docs/screenshots/detalle.jpg" alt="Detalle de un evento" width="240"> | <img src="docs/screenshots/inicio.jpg" alt="Pantalla de inicio con recomendaciones" width="240"> |

| Insignias | Mapa de comarcas | Evento privado |
|:---:|:---:|:---:|
| <img src="docs/screenshots/insignias.jpg" alt="Álbum de insignias" width="240"> | <img src="docs/screenshots/mapa-comarcas.jpg" alt="Mapa de comarcas visitadas" width="240"> | <img src="docs/screenshots/evento-privado.jpg" alt="Panel de gestión de un evento privado" width="240"> |

Los usuarios son ficticios. Los eventos y sus imágenes proceden de la [Agenda Cultural de la Generalitat](https://agenda.cultura.gencat.cat), importados desde Dades Obertes.

## Funcionalidades

- **Descubrimiento de eventos**: feed con gestos de deslizamiento, búsqueda con filtros y mapa.
- **Eventos privados**: creación, solicitudes de acceso, entradas con QR y escáner.
- **Gamificación**: insignias, rankings y mapa cultural por comarcas.
- **Chat** en tiempo real por evento y **notificaciones push**.
- **Cuentas**: registro con email o Google e interfaz en catalán, castellano e inglés.
- **Datos abiertos**: importación periódica de eventos desde Dades Obertes de la Generalitat.

## Arquitectura

```
App Flutter (Android / iOS)
        │  REST + JWT          │  WebSocket
        ▼                      ▼
      Django 6 · Django REST Framework · Channels
        │                      │
   PostgreSQL 16         Redis 7 ── Celery (worker y beat)
```

| Capa | Tecnologías |
|---|---|
| Frontend | Flutter, Provider, flutter_map, Firebase Messaging |
| Backend | Django, DRF, SimpleJWT, Channels, Celery, drf-spectacular |
| Datos | PostgreSQL, Redis |
| Calidad | GitHub Actions, pre-commit, flake8, black, `flutter analyze`, SonarQube |
| Despliegue | Docker, nginx, AWS (EC2, RDS, S3, ECR) |

El backend se divide en apps de Django por dominio: `users`, `events`, `feed`, `gamification`, `chat`, `notifications`, `moderation` y `external_api`. El frontend separa pantallas, providers y servicios.

## Mi contribución

Soy **Victor Carilla** ([@victorr-cm](https://github.com/victorr-cm)). Trabajé sobre todo en el frontend, con partes de backend:

- **Swipe feed**: gestos, animaciones, detalle expandible y actualización optimista de la interfaz.
- **Eventos privados**: ciclo de vida completo en app y backend, con solicitudes, entradas y QR.
- **Gamificación**: álbum de insignias, rankings y mapa interactivo de comarcas.
- **Autenticación en la app**: login, registro y Google Sign-In.
- **Eventos guardados e historial**, con filtro por comarca y check-in por GPS.
- **Internacionalización** y tests unitarios, de widgets y de integración.

```bash
git log --author="Victor Carilla" --no-merges
```

## Equipo

- Victor Carilla ([@victorr-cm](https://github.com/victorr-cm))
- Martí Bessa López ([@Xinafoato](https://github.com/Xinafoato))
- Mohamed Ech-Chantoufy Aourram ([@moha-ech](https://github.com/moha-ech))
- Aina Oskam ([@ainaoskaam](https://github.com/ainaoskaam))
- Anna Escobosa ([@annaa621](https://github.com/annaa621))
- Izan Guerrero Sevilla ([@Guerrero018](https://github.com/Guerrero018))
- Mohamed Amara El Houiti ([@AmaraX7](https://github.com/AmaraX7))

## Ejecución en local

**Backend** (requiere Docker):

```bash
cd backend
cp .env.example .env
make up-build
make migrate
```

La API queda en `http://localhost:8001` y su documentación Swagger en `http://localhost:8001/api/docs/`.

**Frontend** (requiere Flutter):

```bash
cd frontend
cp .env.example .env
flutter pub get
flutter run
```

Más detalles en [backend/README.md](backend/README.md) y [frontend/README.md](frontend/README.md).

## Sobre esta copia

Es una copia de portfolio del repositorio privado del equipo. Conserva los commits y su autoría, pero se reescribió el historial para retirar claves, correos y archivos internos.

Las credenciales de Firebase y Google son valores de relleno: las notificaciones push y Google Sign-In necesitan un proyecto de Firebase propio.

El proyecto no tiene licencia de código abierto. Los derechos pertenecen a sus autores.
