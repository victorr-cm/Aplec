# L'APLEC — División de Tareas Backend Sprint 1

## Semana 1: Fundación (días 1–5)

### Persona A — Auth & Perfil

**Día 1–2: Setup base + Modelo User**
- [ ] Configurar `config/settings/base.py` (REST_FRAMEWORK, SIMPLE_JWT, INSTALLED_APPS, AUTH_USER_MODEL)
- [ ] Configurar `config/settings/local.py` (DEBUG, DATABASE_URL, CORS localhost)
- [ ] Modelo `Usuario` con `AbstractBaseUser` + `PermissionsMixin` + `UsuarioManager`
- [ ] `makemigrations` + `migrate` + registrar en `admin.py`
- [ ] Verificar que `createsuperuser` funciona correctamente

**Día 3: Registro**
- [ ] `RegisterSerializer` con validaciones (email único, passwords coinciden, min 8 chars)
- [ ] Vista `RegisterView` → POST `/api/auth/register/` → devuelve 201 + datos del usuario (sin password)
- [ ] Tests: registro ok, email duplicado → 400, passwords no coinciden → 400, password corta → 400

**Día 4: Login + Logout**
- [ ] Vista `LoginView` usando `TokenObtainPairView` de SimpleJWT → POST `/api/auth/login/`
- [ ] Vista `TokenRefreshView` → POST `/api/auth/token/refresh/`
- [ ] Vista `LogoutView` → POST `/api/auth/logout/` → blacklist del refresh token
- [ ] `urls.py` de `users/` completo y conectado al `config/urls.py`
- [ ] Tests: login ok → 200 + access/refresh, credenciales mal → 401, logout invalida token

**Día 5: Perfil básico (GET + PATCH)**
- [ ] `PerfilSerializer` con campos: id, email (read_only), nombre_usuario, localizacion_texto, localizacion_lat, localizacion_lon, foto_perfil (read_only), gustos (read_only aquí), created_at
- [ ] Vista `PerfilMeView` → GET/PATCH `/api/perfil/me/` (usa `request.user`)
- [ ] Permission class: `IsAuthenticated`
- [ ] Tests: get perfil autenticado → 200, patch nombre → 200, patch sin token → 401

> **Bloqueante para Persona B y C:** el modelo Usuario debe estar migrado antes de que ellos puedan crear ForeignKeys hacia User. Idealmente listo al final del día 2.

---

### Persona B — Modelos de Eventos + Listado

**Día 1–2: Modelos base**
- [ ] Modelo `Categoria` (nombre unique, activa, created_at)
- [ ] Modelo `Ubicacion` (nombre, direccion, ciudad, comarca, codigo_postal, latitud, longitud)
- [ ] Modelo `Evento` (tipo, titulo, descripcion, ubicacion FK, categorias M2M, precio, es_gratuito, fecha_inicio, fecha_fin, imagen_url, enlace_externo, activo, timestamps)
- [ ] Modelo `EventoDataset` (evento OneToOne, external_id unique, fuente, url_original, raw_data JSON, importado_at)
- [ ] Migraciones + registrar todos en `admin.py`
- [ ] Migration de seed con las 12 categorías base

> ⚠️ Esperar a que Persona A tenga el modelo Usuario migrado antes de ejecutar `migrate` si hay FKs cruzadas.

**Día 3: Endpoint de categorías + listado de eventos**
- [ ] `CategoriaSerializer` → GET `/api/categorias/` (sin auth)
- [ ] `UbicacionSerializer` (nested, read_only)
- [ ] `EventoListSerializer` (campos ligeros: id, tipo, titulo, ubicacion nested, categorias nested, precio, es_gratuito, fecha_inicio, fecha_fin, imagen_url)
- [ ] Vista `EventoListView` → GET `/api/eventos/` con paginación (PageNumberPagination, page_size=20)
- [ ] Filtro base: solo eventos con `activo=True`, excluir eventos privados no aprobados

**Día 4: Filtros**
- [ ] Crear `filters.py` con `EventoFilter(django_filters.FilterSet)`:
  - `search` → `SearchFilter` en titulo + descripcion (icontains)
  - `categoria` → filtro por ID de categoría (acepta múltiples: `?categoria=1&categoria=3`)
  - `ciudad` → icontains en ubicacion__ciudad
  - `comarca` → icontains en ubicacion__comarca
  - `fecha_desde` / `fecha_hasta` → rango en fecha_inicio
  - `precio_max` → precio <= valor
  - `es_gratuito` → boolean exacto
- [ ] Ordering por `fecha_inicio`, `precio`, `created_at`
- [ ] Tests de cada filtro individual + combinaciones

**Día 5: Detalle de evento**
- [ ] `EventoDetailSerializer` (todos los campos + relaciones nested)
- [ ] Vista `EventoDetailView` → GET `/api/eventos/{id}/`
- [ ] Tests: evento existe → 200 con todos los campos, evento no existe → 404

---

### Persona C — Eventos privados + Import

**Día 1–2: Modelos de eventos de usuario + solicitudes**
- [ ] Modelo `EventoUsuario` (evento OneToOne, creador FK a Usuario, visibilidad, estado_moderacion, max_participantes)
- [ ] Modelo `SolicitudAcceso` (evento_usuario FK, solicitante FK, estado, created_at, responded_at, unique_together)
- [ ] Migraciones
- [ ] Registrar en `admin.py`

> ⚠️ Depende del modelo Usuario de Persona A y del modelo Evento de Persona B. Coordinar para que ambos estén migrados antes.

**Día 3: Investigar API Dades Obertes**
- [ ] Explorar endpoint de la API pública: URL, parámetros, formato de respuesta, paginación
- [ ] Documentar el mapeo de campos: qué campo del JSON corresponde a qué campo de nuestros modelos
- [ ] Identificar cómo extraer: titulo, descripcion, ubicacion (nombre, lat, lon, ciudad, comarca), categoría, fechas, precio, imagen, enlace
- [ ] Definir el mapeo de categorías del dataset → nuestras Categorias base

**Día 4–5: Management command importar_dades_obertes**
- [ ] Crear `events/management/commands/importar_dades_obertes.py`
- [ ] Lógica: fetch paginado de la API → por cada registro:
  - Skip si ya existe `EventoDataset` con ese `external_id`
  - Crear o reutilizar `Ubicacion` (get_or_create por nombre+lat+lon)
  - Crear `Evento` base (tipo="dataset")
  - Crear `EventoDataset` vinculado
  - Asociar categorías según mapeo
- [ ] Manejo de errores: log de registros que fallan, no romper el proceso completo
- [ ] Imprimir resumen: X creados, Y saltados, Z errores
- [ ] Test: mock de la API → verificar que crea los objetos correctos

---

## Semana 2: Features principales (días 6–10)

### Persona A — Foto de perfil + Gustos

**Día 6–7: Subida de foto a S3**
- [ ] Configurar `django-storages` + `boto3` en settings (local: `FileSystemStorage`, prod: S3)
- [ ] `FotoPerfilSerializer` con campo `ImageField` (validar tipo MIME, tamaño max ~5MB)
- [ ] Vista POST `/api/perfil/me/foto/` → recibe multipart/form-data, sube a S3, guarda URL en `usuario.foto_perfil`
- [ ] Generar nombre de archivo único con UUID para evitar colisiones
- [ ] Tests: subida ok → 200 + URL devuelta, archivo no es imagen → 400, sin auth → 401

**Día 8: Gustos culturales**
- [ ] Vista GET `/api/perfil/me/gustos/` → devuelve lista de categorías del usuario (id + nombre)
- [ ] Vista PUT `/api/perfil/me/gustos/` → recibe `{"categorias": [1, 3, 7]}`, reemplaza gustos completos
- [ ] Validar que los IDs existen y las categorías están activas
- [ ] Tests: get gustos vacíos → 200 + [], put gustos → 200, ID inexistente → 400

**Día 9–10: Pulir + documentar**
- [ ] Revisar que todos los endpoints devuelven errores consistentes
- [ ] Añadir docstrings a todas las vistas
- [ ] PR review del código de Persona B y C
- [ ] Resolver conflictos de migraciones si los hay

---

### Persona B — Endpoint mapa + filtro geográfico

**Día 6–7: Filtro geográfico**
- [ ] Implementar filtro por lat/lon/radio_km usando fórmula Haversine:
  ```python
  # En filters.py o como método custom del ViewSet
  # Haversine con annotate + raw SQL:
  # distance = 6371 * acos(cos(radians(lat)) * cos(radians(F('ubicacion__latitud')))
  #            * cos(radians(F('ubicacion__longitud')) - radians(lon))
  #            + sin(radians(lat)) * sin(radians(F('ubicacion__latitud'))))
  ```
- [ ] Parámetros: `?lat=41.38&lon=2.17&radio_km=10`
- [ ] Tests: eventos dentro del radio → aparecen, eventos fuera → no aparecen

**Día 8: Endpoint mapa**
- [ ] `EventoMapaSerializer` (solo: id, titulo, lat, lon, imagen_url)
- [ ] Vista GET `/api/eventos/mapa/` → devuelve lista compacta para renderizar markers
- [ ] Aceptar parámetros de bounding box: `?lat_min=X&lat_max=X&lon_min=X&lon_max=X` para cargar solo eventos visibles en el viewport
- [ ] Tests: respuesta con campos correctos, filtro por bounding box funciona

**Día 9–10: Tests de integración + optimización**
- [ ] Tests de combinación de filtros (ej: categoria + ciudad + fecha_desde)
- [ ] Verificar que las queries usan `select_related("ubicacion")` y `prefetch_related("categorias")` para evitar N+1
- [ ] Añadir índices en la migración si es necesario (fecha_inicio, ubicacion ciudad/comarca)
- [ ] PR review del código de Persona A y C

---

### Persona C — CRUD eventos privados + solicitudes

**Día 6–7: Crear y editar evento privado**
- [ ] `EventoPrivadoCreateSerializer` con validaciones:
  - titulo obligatorio y no vacío
  - fecha_inicio obligatoria y futura
  - fecha_fin > fecha_inicio si se proporciona
  - ubicacion_lat y ubicacion_lon obligatorios
  - max_participantes > 0 si se proporciona
- [ ] Vista POST `/api/eventos-privados/` → crea Ubicacion + Evento (tipo="usuario") + EventoUsuario (creador=request.user, visibilidad=privado)
- [ ] Vista PUT `/api/eventos-privados/{id}/` con:
  - Permission: solo el creador puede editar (`IsOwnerPermission`)
  - Validar que el evento existe y es de tipo usuario
  - Solo campos editables: titulo, descripcion, fecha_inicio, fecha_fin, max_participantes, categorias
- [ ] Tests: crear ok → 201, crear sin titulo → 400, editar siendo creador → 200, editar sin ser creador → 403

**Día 8–9: Solicitudes**
- [ ] Vista POST `/api/eventos-privados/{id}/solicitar/` con validaciones:
  - Evento existe y es privado
  - Usuario no es el creador (no puedes solicitarte a ti mismo)
  - No hay solicitud previa del mismo usuario
  - Evento no está lleno (contar solicitudes aceptadas < max_participantes)
- [ ] Vista GET `/api/eventos-privados/{id}/solicitudes/` → solo el creador ve las solicitudes pendientes
- [ ] Vista PATCH `/api/eventos-privados/{id}/solicitudes/{solicitud_id}/` → body: `{"estado": "aceptada"}` o `{"estado": "rechazada"}`
  - Solo el creador del evento puede responder
  - Solo solicitudes en estado "pendiente" pueden cambiarse
  - Actualizar `responded_at` con `timezone.now()`
- [ ] Tests: solicitar ok → 201, solicitar duplicado → 400, evento lleno → 400, aceptar → 200, rechazar → 200, no creador intenta responder → 403

**Día 10: Pulir import + PR reviews**
- [ ] Añadir flag `--limit N` al management command para importaciones parciales (útil en desarrollo)
- [ ] Verificar que el import es idempotente (correr dos veces no duplica datos)
- [ ] PR review del código de Persona A y B

---

## Semana 3: Integración y cierre (días 11–15)

### Los 3 juntos

**Día 11–12: Integración cruzada**
- [ ] Ejecutar `importar_dades_obertes` con datos reales y verificar que el listado + filtros + mapa funcionan con datos del dataset
- [ ] Verificar flujo completo: register → login → crear evento privado → otro user solicita → creador acepta
- [ ] Verificar que eventos privados NO aparecen en `/api/eventos/` ni en `/api/eventos/mapa/`
- [ ] Resolver conflictos de migraciones (squash si hay muchas)

**Día 13: Tests de integración end-to-end**
- [ ] Test completo: register + login + update perfil + set gustos + listar eventos filtrados por gustos
- [ ] Test completo: crear evento privado + solicitar + aceptar + verificar estado
- [ ] Verificar que CORS funciona con las URLs del frontend Flutter

**Día 14: Documentación + limpieza**
- [ ] Documentar en README.md: cómo levantar el proyecto, cómo correr tests, cómo importar datos
- [ ] Limpiar código: eliminar prints, asegurar que flake8 + black pasan
- [ ] Verificar que el CI de GitHub Actions sigue verde

**Día 15: Buffer**
- [ ] Resolver bugs pendientes
- [ ] Coordinación con equipo de frontend para verificar contratos de API
- [ ] Demo interna del backend funcionando

---

## Resumen visual del reparto

```
Persona A (users/)          Persona B (events/ — público)     Persona C (events/ — privado + import)
─────────────────           ──────────────────────────────     ─────────────────────────────────────
S1: settings, User model    S1: Category, Location, Event,    S1: UserEvent, AccessRequest models
    register, login,            DatasetEvent models                explorar API Dades Obertes
    logout, perfil GET/PATCH    categorías seed                    management command import
                                listado + filtros
                                detalle evento

S2: foto S3, gustos         S2: filtro geográfico              S2: crear/editar evento privado
    pulir + PR reviews          endpoint mapa                      solicitar, aceptar/rechazar
                                tests + optimización               tests + PR reviews

S3: ──────────── integración conjunta, tests e2e, documentación ────────────
```

## Dependencias entre personas

```
Persona A (User model) ──día 2──► Persona B (FK en Evento no, pero migrate conjunto)
                       ──día 2──► Persona C (FK creador en EventoUsuario)
Persona B (Evento model) ──día 2──► Persona C (OneToOne en EventoUsuario)
```

La clave es que **al final del día 2 los 3 deben tener sus modelos en la misma rama `develop`** con migraciones limpias. Recomendación: que uno de los tres haga el merge final de las 3 ramas de modelos y resuelva el orden de migraciones.
