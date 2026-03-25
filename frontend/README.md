# aplec

A new Flutter project.

## Getting Started

### Configurar la URL del backend (por desarrollador)

1) Desde `frontend/` crea tu `.env` (local, no se commitea):

```bash
cp .env.example .env
```

2) Edita `frontend/.env` y ajusta `API_BASE_URL` según tu caso:

- Emulador Android: `http://10.0.2.2:8001/api`
- Emulador + `adb reverse tcp:8001 tcp:8001`: `http://127.0.0.1:8001/api`
- Móvil físico (misma WiFi): `http://<IP_DE_TU_MAC/PC>:8001/api`

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
