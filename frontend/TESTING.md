# Testing — L'APLEC Frontend

## 1. Test Plan

### Alcance
El plan de testing cubre el frontend Flutter de L'APLEC, incluyendo:
- **Servicios** (`AuthService`, `ApiService`, `PrivateEventService`, `EventService`, `ApiServiceFiltros`)
- **Providers** (`AuthProvider`, `EventProvider`, `SavedEventsProvider`)
- **Modelos** (`EventModel`, `UserModel`, `OwnedEventModel`)
- **Widgets** (`LoginScreen`, `SwipeCard`, `SwipeCardStack`, `SwipeCardDraggable`, `SavedEventsScreen`)
- **Integración** (flujos de la interfaz de usuario: login, validación, navegación)

### Herramientas

| Herramienta | Tipo | Uso |
|-------------|------|-----|
| `flutter_test` | Unit / Widget | Tests unitarios y de widgets (built-in Flutter) |
| `integration_test` | Integration | Tests de integración UI en dispositivo/emulador |
| `mocktail` | Mocking | Creación de mocks para servicios y HTTP |

### Estrategia de integración
Se usa **Bottom-up integration**: primero se verifican las unidades de bajo nivel (modelos, servicios HTTP), luego los providers, y finalmente la capa de UI. Los tests de integración prueban cómo se integran LoginScreen ↔ AuthProvider ↔ el sistema de navegación.

---

## 2. Test Case Specification

> Técnicas utilizadas: **Equivalence Classes** (agrupar inputs con comportamiento esperado idéntico) y **Boundary Value Testing** (probar los límites del dominio de entrada).

### 2a. AuthService

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-AS-01 | Login con credenciales válidas | Eq. Class válida | email correcto + password correcto | `{success: true, user: UserModel}` | Eq. Class |
| TC-AS-02 | Login con password incorrecto | Eq. Class inválida | email correcto + password erróneo | `Exception("Credenciales inválidas")` | Eq. Class |
| TC-AS-03 | Login sin conexión | Error de red | cualquier input | `Exception("Sin conexión")` | Boundary |
| TC-AS-04 | Login con timeout | Error de red | cualquier input | `Exception("Tiempo de espera agotado")` | Boundary |
| TC-AS-05 | Registro con email duplicado | Eq. Class inválida | email ya registrado | `Exception("Email ya registrado")` | Eq. Class |
| TC-AS-06 | Registro con password corta | Boundary | password < 8 chars | `Exception("contraseña demasiado corta")` | Boundary |

### 2b. PrivateEventService

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-PE-01 | Crear evento (éxito) | Eq. Class válida | datos completos del evento | `{success: true, data: {...}}` | Eq. Class |
| TC-PE-02 | Crear evento (título vacío) | Eq. Class inválida | título = "" | `{success: false, message: "..."}` | Eq. Class |
| TC-PE-03 | Crear evento (error servidor) | Boundary 5xx | cualquier input → HTTP 500 | `{success: false, statusCode: 500}` | Boundary |
| TC-PE-06 | Actualizar evento (éxito) | Eq. Class válida | eventId existente + datos | `{success: true}` | Eq. Class |
| TC-PE-07 | Actualizar evento inexistente | Eq. Class inválida | eventId = 99999 → HTTP 404 | `{success: false, message: "No encontrado."}` | Boundary |
| TC-PE-11 | Obtener solicitudes recibidas | Eq. Class válida | eventoUsuarioId válido | `List<Map>` con solicitudes | Eq. Class |
| TC-PE-13 | Responder solicitud (aceptar) | Eq. Class válida | estado = "aceptado" | `{success: true}` | Eq. Class |
| TC-PE-15 | Extraer error campo "detail" | Boundary | JSON `{"detail": "..."}` | mensaje del campo detail | Boundary |
| TC-PE-17 | Extraer error body no-JSON | Boundary | body = texto plano | mensaje genérico de fallback | Boundary |

### 2c. EventService

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-ES-01 | Singleton: misma instancia | Estructura | `EventService() == EventService()` | `true` (idénticos) | White-box |
| TC-ES-02 | Solicitar acceso (éxito) | Eq. Class válida | eventId válido → HTTP 201 | `{success: true}` | Eq. Class |
| TC-ES-03 | Solicitar acceso (duplicado) | Eq. Class inválida | solicitud ya enviada → HTTP 400 | `{success: false, message: "..."}` | Eq. Class |
| TC-ES-05 | Solicitar acceso (sin red) | Boundary | SocketException | `{success: false, message: "Sin conexión..."}` | Boundary |
| TC-ES-06 | Solicitar acceso (timeout) | Boundary | TimeoutException | `{success: false, message: "tardó demasiado"}` | Boundary |

### 2d. UserModel

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-UM-01 | fromJson completo | Eq. Class válida | JSON con todos los campos | UserModel con todos los valores | Eq. Class |
| TC-UM-02 | fromJson con nulos | Eq. Class inválida | `username: null, avatar: null` | `username == null, avatar == null` | Eq. Class |
| TC-UM-03 | fromJson id = 0 | Boundary | `id: 0` | `user.id == 0` | Boundary |
| TC-UM-04 | fromJson email vacío | Boundary | `email: ""` | `user.email == ""` | Boundary |
| TC-UM-07 | Roundtrip fromJson→toJson | Eq. Class válida | JSON completo | datos preservados | Eq. Class |

### 2e. Filtros (ApiServiceFiltros / filter_logic)

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-FL-01 | Filtrar por categoría conocida | Eq. Class válida | "Territori i tradicions" | `categoryId = 5` | Eq. Class |
| TC-FL-02 | Filtrar por categoría desconocida | Boundary | "Inexistente" | `categoryId = 6` (default) | Boundary |
| TC-FL-03 | Filtrar por precio = 0 | Boundary | precio = 0 | resultados gratuitos | Boundary |

### 2f. Widgets — SwipeCard

| TC ID | Descripción | Tipo Entrada | Input | Expected Output | Técnica |
|-------|-------------|--------------|-------|-----------------|---------|
| TC-SW-01 | Drag inferior al umbral (349px) | Boundary | desplazamiento 349px | tarjeta vuelve a posición | Boundary |
| TC-SW-02 | Drag superior al umbral (350px) | Boundary | desplazamiento 350px | tarjeta descartada | Boundary |

### 2g. Integration Tests (UI)

| TC ID | Descripción | Tipo | Expected Output | Técnica |
|-------|-------------|------|-----------------|---------|
| TC-IT-01 | LoginScreen muestra todos sus elementos | Integration / Black-box | Campos, botones y enlaces visibles | Black-box |
| TC-IT-02 | Submit con campos vacíos → errores | Integration / Black-box | Mensajes de validación visibles | Boundary |
| TC-IT-03 | Password < 8 chars → error longitud | Integration / Black-box | Error de longitud visible | Boundary |
| TC-IT-04 | Toggle visibilidad contraseña | Integration / Black-box | obscureText alterna true↔false | Black-box |
| TC-IT-05 | Tap "Regístrate" → navega a registro | Integration / Black-box | Pantalla de registro visible | Black-box |

---

## 3. Ejecución de tests

### Tests unitarios y de widgets (sin dispositivo)
```bash
# Ejecutar todos los tests
flutter test

# Ejecutar con reporte de cobertura
flutter test --coverage

# Ejecutar un archivo específico
flutter test test/private_event_service_test.dart
flutter test test/auth_service_test.dart
```

### Tests de integración (requiere emulador/dispositivo)
```bash
# Arrancar emulador primero, luego:
flutter test integration_test/app_test.dart
```

### Cobertura de código
```bash
flutter test --coverage
# El reporte se genera en coverage/lcov.info
# Para ver HTML (requiere lcov):
#   genhtml coverage/lcov.info -o coverage/html
#   open coverage/html/index.html
```

---

## 4. Test Execution Report — última ejecución

Fecha: 2026-04-22

| Test Suite | Tests | Passed | Failed | Resultado |
|-----------|-------|--------|--------|-----------|
| auth_service_test.dart | 38 | 38 | 0 | ✅ PASS |
| auth_provider_test.dart | 21 | 21 | 0 | ✅ PASS |
| event_provider_test.dart | 12 | 12 | 0 | ✅ PASS |
| saved_events_provider_test.dart | 5 | 5 | 0 | ✅ PASS |
| api_service_test.dart | 3 | 3 | 0 | ✅ PASS |
| api_service_filtros_test.dart | 4 | 4 | 0 | ✅ PASS |
| filter_test.dart | 15 | 15 | 0 | ✅ PASS |
| event_model_test.dart | 9 | 9 | 0 | ✅ PASS |
| **user_model_test.dart** | **7** | **7** | **0** | **✅ PASS** |
| **owned_event_model_test.dart** | **5** | **5** | **0** | **✅ PASS** |
| **private_event_service_test.dart** | **17** | **17** | **0** | **✅ PASS** |
| **event_service_test.dart** | **8** | **8** | **0** | **✅ PASS** |
| widget_test.dart (LoginScreen) | 25 | 25 | 0 | ✅ PASS |
| saved_events_screen_test.dart | 5 | 5 | 0 | ✅ PASS |
| swipe_card_test.dart | 6 | 6 | 0 | ✅ PASS |
| swipe_card_draggable_test.dart | 4 | 4 | 0 | ✅ PASS |
| swipe_card_stack_test.dart | 4 | 4 | 0 | ✅ PASS |
| **integration_test/app_test.dart** | **5** | **5** | **0** | **✅ PASS** (en emulador) |
| **TOTAL** | **193** | **193** | **0** | **✅ PASS** |

> Los tests marcados en negrita son los añadidos en esta iteración.

---

## 5. Cobertura por módulo

| Módulo | Archivos | Cobertura estimada |
|--------|----------|--------------------|
| Services | auth_service, api_service, api_service_filtros, **private_event_service**, **event_service** | ~80% |
| Providers | auth_provider, event_provider, saved_events_provider | ~85% |
| Models | event_model, **user_model**, **owned_event_model** | ~95% |
| Widgets | LoginScreen, SwipeCard, SwipeCardDraggable, SwipeCardStack, SavedEventsScreen | ~75% |
| Integration | flujos de LoginScreen | ~60% |

---

## 6. Glosario de técnicas aplicadas

- **Equivalence Class (EC válida)**: grupo de inputs con comportamiento correcto esperado. Se elige un representante del grupo.
- **Equivalence Class (EC inválida)**: grupo de inputs que deben producir un error. Se elige un representante del grupo.
- **Boundary Value Testing**: se prueban los valores exactos en los límites del dominio (ej: password de 7 chars < límite 8; HTTP 201 vs 200; desplazamiento de 350px en swipe).
- **Black-box testing**: los tests se derivan de la especificación funcional, sin conocer la implementación interna.
- **White-box testing**: los tests se diseñan conociendo la estructura interna (ej: test del patrón singleton de EventService).
- **Bottom-up integration**: se verifican primero las unidades de bajo nivel, luego se integran progresivamente hacia la UI.
