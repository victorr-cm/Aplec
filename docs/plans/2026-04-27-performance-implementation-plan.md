# Performance: Cache, Paginación y Optimizaciones — Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Añadir Redis como backend de caché en Django, implementar caché multicapa en vistas de eventos/mapa/categorías, paginar el Home en Flutter con "cargar más", añadir caché local de eventos en el EventProvider, y cachear imágenes en disco con cached_network_image.

**Architecture:** Redis sirve como caché de queries Django (TTL 5 min para eventos, 1h para categorías). En Flutter, EventProvider mantiene un Map en memoria para evitar re-fetches de detalle y un caché de bbox para el mapa. El mapa incluye un hard-cap de 300 eventos. La paginación en Home lee el campo `next` de la respuesta paginada del backend y añade elementos a la lista existente.

**Tech Stack:** Django 6 + django-redis 5.4 + Redis 7, Flutter + cached_network_image 3.4, mocktail (ya en pubspec), APITestCase de DRF con LocMemCache override.

---

## Task 1: Añadir Redis al stack Docker

**Files:**
- Modify: `backend/docker-compose.yml`
- Modify: `backend/docker-compose.override.yml`

**Step 1: Añadir el servicio redis a docker-compose.yml**

Editar `backend/docker-compose.yml` para que quede:

```yaml
services:
  web:
    build: .
    ports:
      - "8001:8000"
    env_file:
      - ./.env
    depends_on:
      db:
        condition: service_healthy
      redis:
        condition: service_started
    networks:
      - aplec-network

  db:
    image: postgres:16
    volumes:
      - postgres_data:/var/lib/postgresql/data
    env_file:
      - ./.env
    ports:
      - "5433:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER:-aplec}"]
      interval: 2s
      timeout: 5s
      retries: 10
    networks:
      - aplec-network

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    networks:
      - aplec-network

volumes:
  postgres_data:

networks:
  aplec-network:
    driver: bridge
```

**Step 2: Verificar que el override no interfiere**

Leer `backend/docker-compose.override.yml`. Si existe y tiene configuración del servicio `web`, asegurarse de que no sobrescribe el `depends_on` (normalmente el override solo añade volúmenes o variables, no cambia depends_on).

**Step 3: Commit**

```bash
git add backend/docker-compose.yml
git commit -m "infra: add redis:7-alpine service to docker-compose"
```

---

## Task 2: Añadir django-redis a requirements

**Files:**
- Modify: `backend/requirements.txt`

**Step 1: Añadir dependencias**

Añadir al final de `backend/requirements.txt`:

```
django-redis==5.4.0
redis==5.2.1
```

**Step 2: Verificar instalación dentro del entorno local (opcional, para desarrollo local)**

```bash
cd backend && pip install django-redis==5.4.0 redis==5.2.1
```

Salida esperada: `Successfully installed django-redis-5.4.0 redis-5.2.1`

**Step 3: Commit**

```bash
git add backend/requirements.txt
git commit -m "deps: add django-redis and redis packages"
```

---

## Task 3: Configurar CACHES en Django settings

**Files:**
- Modify: `backend/config/settings/base.py`
- Modify: `backend/config/settings/local.py`

**Step 1: Añadir bloque CACHES en base.py**

Después del bloque `REST_FRAMEWORK` en `backend/config/settings/base.py`, añadir:

```python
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
```

**Step 2: Verificar que local.py tiene REDIS_URL (o que el default funciona)**

En `backend/config/settings/local.py`, verificar que el bloque de Redis en `.env` existe o añadir el default explícito. Si el docker-compose usa la red `aplec-network`, el hostname `redis` resuelve correctamente. No hace falta añadir nada en local.py si el default de base.py ya apunta a `redis://redis:6379/1`.

**Step 3: Commit**

```bash
git add backend/config/settings/base.py
git commit -m "config: configure Redis as Django cache backend"
```

---

## Task 4: Tests de caché para vistas de eventos (TDD — escribir tests primero)

**Files:**
- Create: `backend/events/tests/test_cache.py`

**Step 1: Escribir los tests de caché**

Crear `backend/events/tests/test_cache.py`:

```python
from datetime import date

from django.test import override_settings
from django.core.cache import cache

from rest_framework import status
from rest_framework.test import APITestCase

from events.models import Categoria, Evento, Ubicacion

LOCMEM_CACHE = {
    "default": {
        "BACKEND": "django.core.cache.backends.locmem.LocMemCache",
    }
}


@override_settings(CACHES=LOCMEM_CACHE)
class CategoriasCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        Categoria.objects.create(nombre="Musica", activa=True)
        Categoria.objects.create(nombre="Teatro", activa=True)

    def tearDown(self):
        cache.clear()

    def test_categorias_cached_on_second_request(self):
        """La segunda llamada a /categorias/ no debe ejecutar queries a DB."""
        # Primera llamada — popula la caché
        r1 = self.client.get("/api/categorias/")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        # Segunda llamada — debe venir del caché (0 queries)
        with self.assertNumQueries(0):
            r2 = self.client.get("/api/categorias/")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)
        self.assertEqual(r1.data, r2.data)


@override_settings(CACHES=LOCMEM_CACHE)
class MapaCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        ubi = Ubicacion.objects.create(
            latitud="41.39", longitud="2.15", ciudad="Barcelona"
        )
        for i in range(5):
            Evento.objects.create(
                titulo=f"Evento {i}",
                ubicacion=ubi,
                fecha_inicio=date(2026, 6, i + 1),
                activo=True,
            )

    def tearDown(self):
        cache.clear()

    def test_mapa_cached_on_second_request(self):
        """La segunda llamada idéntica a /eventos/mapa/ no debe hacer queries a DB."""
        r1 = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        with self.assertNumQueries(0):
            r2 = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)

    def test_mapa_hard_cap_300(self):
        """El mapa nunca debe devolver más de 300 eventos."""
        ubi = Ubicacion.objects.create(
            latitud="41.98", longitud="2.82", ciudad="Girona"
        )
        # Crear 350 eventos
        Evento.objects.bulk_create([
            Evento(
                titulo=f"Extra {i}",
                ubicacion=ubi,
                fecha_inicio=date(2026, 7, 1),
                activo=True,
            )
            for i in range(350)
        ])
        r = self.client.get("/api/eventos/mapa/")
        self.assertEqual(r.status_code, status.HTTP_200_OK)
        self.assertLessEqual(len(r.data), 300)


@override_settings(CACHES=LOCMEM_CACHE)
class EventosListCacheTest(APITestCase):

    def setUp(self):
        cache.clear()
        ubi = Ubicacion.objects.create(latitud="41.39", longitud="2.15", ciudad="Barcelona")
        Evento.objects.create(
            titulo="Jazz Night",
            ubicacion=ubi,
            fecha_inicio=date(2026, 5, 10),
            activo=True,
        )

    def tearDown(self):
        cache.clear()

    def test_eventos_list_cached_on_second_request(self):
        """La segunda llamada con los mismos params no debe hacer queries a DB."""
        r1 = self.client.get("/api/eventos/?ciudad=barcelona")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)

        with self.assertNumQueries(0):
            r2 = self.client.get("/api/eventos/?ciudad=barcelona")
        self.assertEqual(r2.status_code, status.HTTP_200_OK)

    def test_diferentes_params_diferentes_caches(self):
        """Requests con params distintos no interfieren entre sí."""
        r1 = self.client.get("/api/eventos/?ciudad=barcelona")
        r2 = self.client.get("/api/eventos/?ciudad=girona")
        self.assertEqual(r1.status_code, status.HTTP_200_OK)
        self.assertEqual(r2.status_code, status.HTTP_200_OK)
        # No deben ser el mismo resultado si hay datos distintos
```

**Step 2: Ejecutar tests para confirmar que FALLAN**

```bash
cd backend && python manage.py test events.tests.test_cache --settings=config.settings.local -v 2
```

Salida esperada: `FAIL` — los tests de `assertNumQueries(0)` fallan porque aún no hay caché implementada.

**Step 3: Commit del test**

```bash
git add backend/events/tests/test_cache.py
git commit -m "test: add failing cache tests for categorias, mapa, eventos list"
```

---

## Task 5: Implementar caché en CategoriaListView

**Files:**
- Modify: `backend/events/views.py`

**Step 1: Añadir caché a CategoriaListView**

En `backend/events/views.py`, modificar las importaciones añadiendo:

```python
from django.core.cache import cache
from django.utils.cache import get_cache_key
```

Solo añadir `cache` (el de `django.core.cache`) es suficiente. La segunda importación no es necesaria.

Modificar `CategoriaListView` para que use caché manual:

```python
class CategoriaListView(generics.ListAPIView):
    """
    GET /api/categorias/
    Devuelve todas las categorías activas ordenadas alfabéticamente.
    """

    pagination_class = None
    serializer_class = CategoriaSerializer
    permission_classes = [AllowAny]

    def get_queryset(self):
        return Categoria.objects.filter(activa=True).order_by("nombre")

    def list(self, request, *args, **kwargs):
        cache_key = "categorias_list"
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=3600)  # 1 hora
        return response
```

**Step 2: Ejecutar solo el test de categorías**

```bash
cd backend && python manage.py test events.tests.test_cache.CategoriasCacheTest --settings=config.settings.local -v 2
```

Salida esperada: `OK`

**Step 3: Commit**

```bash
git add backend/events/views.py
git commit -m "feat: cache CategoriaListView responses for 1 hour"
```

---

## Task 6: Implementar caché + hard-cap en EventoMapaView

**Files:**
- Modify: `backend/events/views.py`

**Step 1: Añadir caché y hard-cap a EventoMapaView**

En `backend/events/views.py`, modificar `EventoMapaView`:

```python
import hashlib


class EventoMapaView(generics.ListAPIView):
    """
    GET /api/eventos/mapa/
    Devuelve eventos activos con datos mínimos para pintar marcadores en mapa.
    Acepta bounding box opcional con lat_min, lat_max, lon_min, lon_max.
    Hard-cap de 300 eventos para evitar respuestas gigantes.
    """

    MAP_CACHE_TTL = 300  # 5 minutos
    MAP_HARD_CAP = 300

    pagination_class = None
    serializer_class = EventoMapaSerializer
    permission_classes = [AllowAny]

    filter_backends = [
        DjangoFilterBackend,
        filters.SearchFilter,
        filters.OrderingFilter,
    ]
    filterset_class = EventoFilter
    search_fields = ["titulo", "descripcion"]
    ordering_fields = ["fecha_inicio", "precio_entrada", "created_at"]
    ordering = ["fecha_inicio"]

    def _get_cache_key(self, request):
        params = sorted(request.query_params.items())
        params_str = "&".join(f"{k}={v}" for k, v in params)
        digest = hashlib.md5(params_str.encode()).hexdigest()  # noqa: S324
        return f"eventos_mapa_{digest}"

    def get_queryset(self):
        queryset = Evento.objects.filter(activo=True, ubicacion__isnull=False).select_related(
            "ubicacion"
        )

        lat_min = self.request.query_params.get("lat_min")
        lat_max = self.request.query_params.get("lat_max")
        lon_min = self.request.query_params.get("lon_min")
        lon_max = self.request.query_params.get("lon_max")

        if all(v is not None for v in [lat_min, lat_max, lon_min, lon_max]):
            try:
                lat_min = float(lat_min)
                lat_max = float(lat_max)
                lon_min = float(lon_min)
                lon_max = float(lon_max)
            except ValueError:
                return queryset

            queryset = queryset.filter(
                ubicacion__latitud__gte=lat_min,
                ubicacion__latitud__lte=lat_max,
                ubicacion__longitud__gte=lon_min,
                ubicacion__longitud__lte=lon_max,
            )

        return queryset.order_by("fecha_inicio", "id")[: self.MAP_HARD_CAP]

    def list(self, request, *args, **kwargs):
        cache_key = self._get_cache_key(request)
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=self.MAP_CACHE_TTL)
        return response
```

**Nota:** el `hashlib.md5` aquí es para generar una clave de caché, no para seguridad — el comentario `# noqa: S324` silencia el warning de bandit/flake8 sobre MD5.

**Step 2: Ejecutar tests de caché del mapa**

```bash
cd backend && python manage.py test events.tests.test_cache.MapaCacheTest --settings=config.settings.local -v 2
```

Salida esperada: `OK`

**Step 3: Verificar que los tests existentes de mapa siguen pasando**

```bash
cd backend && python manage.py test events.tests.test_views.EventoMapaViewTest --settings=config.settings.local -v 2
```

Salida esperada: `OK`

**Step 4: Commit**

```bash
git add backend/events/views.py
git commit -m "feat: cache EventoMapaView responses and add 300-event hard-cap"
```

---

## Task 7: Implementar caché en EventoListView

**Files:**
- Modify: `backend/events/views.py`

**Step 1: Añadir caché a EventoListView**

Modificar `EventoListView` en `backend/events/views.py`:

```python
class EventoListView(generics.ListAPIView):

    LIST_CACHE_TTL = 300  # 5 minutos

    serializer_class = EventoListSerializer
    permission_classes = [AllowAny]
    filter_backends = [
        DjangoFilterBackend,
        filters.SearchFilter,
        filters.OrderingFilter,
    ]
    filterset_class = EventoFilter
    search_fields = ["titulo", "descripcion"]
    ordering_fields = ["fecha_inicio", "precio_entrada", "created_at"]
    ordering = ["fecha_inicio"]

    def _get_cache_key(self, request):
        params = sorted(request.query_params.items())
        params_str = "&".join(f"{k}={v}" for k, v in params)
        digest = hashlib.md5(params_str.encode()).hexdigest()  # noqa: S324
        return f"eventos_list_{digest}"

    def get_queryset(self):
        return (
            Evento.objects.filter(activo=True)
            .select_related("ubicacion", "evento_usuario")
            .prefetch_related("categorias")
            .distinct()
        )

    def list(self, request, *args, **kwargs):
        cache_key = self._get_cache_key(request)
        cached = cache.get(cache_key)
        if cached is not None:
            return Response(cached)

        response = super().list(request, *args, **kwargs)
        cache.set(cache_key, response.data, timeout=self.LIST_CACHE_TTL)
        return response
```

**Nota importante:** el campo `next` de la respuesta paginada contiene la URL completa (ej. `http://localhost:8001/api/eventos/?page=2`). Cuando se sirve desde caché, esta URL ya está serializada correctamente.

**Step 2: Ejecutar todos los tests de caché**

```bash
cd backend && python manage.py test events.tests.test_cache --settings=config.settings.local -v 2
```

Salida esperada: `OK` (todos los tests de caché pasan)

**Step 3: Ejecutar la suite completa para asegurar que nada se rompe**

```bash
cd backend && python manage.py test --settings=config.settings.local -v 1
```

Salida esperada: todos los tests existentes en verde.

**Step 4: Commit**

```bash
git add backend/events/views.py
git commit -m "feat: cache EventoListView responses by query params hash"
```

---

## Task 8: Añadir índice compuesto (activo, fecha_inicio) + migración

**Files:**
- Modify: `backend/events/models.py`
- Create: nueva migración (generada automáticamente)

**Step 1: Añadir el índice en el modelo**

En `backend/events/models.py`, en la clase `Meta` de `Evento`, añadir el nuevo índice:

```python
class Meta:
    indexes = [
        models.Index(fields=["fecha_inicio"], name="events_evento_fecha_inicio_idx"),
        models.Index(
            fields=["activo", "fecha_inicio"],
            name="events_evento_activo_fecha_idx",
        ),
    ]
```

**Step 2: Generar la migración**

```bash
cd backend && python manage.py makemigrations events --name="add_activo_fecha_index" --settings=config.settings.local
```

Salida esperada: `Migrations for 'events': events/migrations/XXXX_add_activo_fecha_index.py`

**Step 3: Verificar que la migración es correcta**

```bash
cd backend && python manage.py migrate --settings=config.settings.local
```

Salida esperada: `Applying events.XXXX_add_activo_fecha_index... OK`

**Step 4: Ejecutar todos los tests**

```bash
cd backend && python manage.py test --settings=config.settings.local -v 1
```

Salida esperada: todos en verde.

**Step 5: Commit**

```bash
git add backend/events/models.py backend/events/migrations/
git commit -m "perf: add composite index (activo, fecha_inicio) to Evento model"
```

---

## Task 9: Añadir cached_network_image al frontend

**Files:**
- Modify: `frontend/pubspec.yaml`

**Step 1: Añadir la dependencia**

En `frontend/pubspec.yaml`, en la sección `dependencies`, añadir después de `path_drawing`:

```yaml
  cached_network_image: ^3.4.1
```

**Step 2: Instalar**

```bash
cd frontend && flutter pub get
```

Salida esperada: `Got dependencies!`

**Step 3: Verificar que no hay conflictos**

```bash
cd frontend && flutter analyze
```

Salida esperada: `No issues found!` (o solo warnings previos ya existentes)

**Step 4: Commit**

```bash
git add frontend/pubspec.yaml frontend/pubspec.lock
git commit -m "deps: add cached_network_image package"
```

---

## Task 10: Reemplazar NetworkImage con CachedNetworkImage en HomeScreen

**Files:**
- Modify: `frontend/lib/screens/home_screen.dart`

**Step 1: Añadir el import**

Al inicio de `frontend/lib/screens/home_screen.dart`, añadir:

```dart
import 'package:cached_network_image/cached_network_image.dart';
```

**Step 2: Reemplazar en `_buildHorizontalList`**

Localizar el widget `Container` con `DecorationImage` usando `NetworkImage` (línea ~401-411):

```dart
// ANTES:
image: DecorationImage(
  image: NetworkImage(
    event.imageUrl.isNotEmpty
        ? event.imageUrl
        : 'https://via.placeholder.com/200x200',
  ),
  fit: BoxFit.cover,
  colorFilter: ColorFilter.mode(
    Colors.black.withValues(alpha: 0.3),
    BlendMode.darken,
  ),
),
```

Reemplazar con:

```dart
// DESPUÉS:
image: DecorationImage(
  image: CachedNetworkImageProvider(
    event.imageUrl.isNotEmpty
        ? event.imageUrl
        : 'https://via.placeholder.com/200x200',
  ),
  fit: BoxFit.cover,
  colorFilter: ColorFilter.mode(
    Colors.black.withValues(alpha: 0.3),
    BlendMode.darken,
  ),
),
```

**Step 3: Reemplazar en `_buildVerticalGrid`**

Localizar la `DecorationImage` con `NetworkImage` (línea ~471-480):

```dart
// ANTES:
image: DecorationImage(
  image: NetworkImage(
    event.imageUrl.isNotEmpty
        ? event.imageUrl
        : 'https://via.placeholder.com/200x200',
  ),
  fit: BoxFit.cover,
),
```

```dart
// DESPUÉS:
image: DecorationImage(
  image: CachedNetworkImageProvider(
    event.imageUrl.isNotEmpty
        ? event.imageUrl
        : 'https://via.placeholder.com/200x200',
  ),
  fit: BoxFit.cover,
),
```

**Step 4: Reemplazar en `_buildSearchSuggestions`**

Localizar el `Image.network(...)` en el `ListTile` (línea ~347-354):

```dart
// ANTES:
Image.network(
  event.imageUrl.isNotEmpty
      ? event.imageUrl
      : 'https://via.placeholder.com/40',
  width: 40,
  height: 40,
  fit: BoxFit.cover,
  errorBuilder: (_, _, _) =>
      Container(width: 40, height: 40, color: Colors.grey[200]),
),
```

```dart
// DESPUÉS:
CachedNetworkImage(
  imageUrl: event.imageUrl.isNotEmpty
      ? event.imageUrl
      : 'https://via.placeholder.com/40',
  width: 40,
  height: 40,
  fit: BoxFit.cover,
  errorWidget: (context, url, error) =>
      Container(width: 40, height: 40, color: Colors.grey[200]),
),
```

**Step 5: Verificar compilación**

```bash
cd frontend && flutter analyze
```

Salida esperada: sin nuevos errores.

**Step 6: Commit**

```bash
git add frontend/lib/screens/home_screen.dart
git commit -m "perf: use CachedNetworkImage in HomeScreen for image caching"
```

---

## Task 11: Añadir caché local de eventos en EventProvider (TDD)

**Files:**
- Create: `frontend/test/providers/event_provider_cache_test.dart`
- Modify: `frontend/lib/providers/event_provider.dart`

**Step 1: Crear el test que falla**

Crear `frontend/test/providers/event_provider_cache_test.dart`:

```dart
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:http/http.dart' as http;
import 'package:aplec/providers/event_provider.dart';
import 'package:aplec/services/api_service.dart';
import 'package:aplec/services/api_service_filtros.dart';

class MockApiService extends Mock implements ApiService {}
class MockApiServiceFiltros extends Mock implements ApiServiceFiltros {}
class MockHttpClient extends Mock implements http.Client {}

void main() {
  late MockApiService mockApiService;
  late MockApiServiceFiltros mockFiltros;
  late EventProvider provider;

  setUp(() {
    mockApiService = MockApiService();
    mockFiltros = MockApiServiceFiltros();
    provider = EventProvider(
      apiService: mockApiService,
      filtrosService: mockFiltros,
    );
  });

  group('EventProvider in-memory cache', () {
    test('getEventById returns cached event without HTTP call', () async {
      final eventJson = {
        'id': '42',
        'titulo': 'Festa Major',
        'descripcion': 'Desc',
        'fecha_inicio': '2026-05-10',
        'imagen_url': 'https://example.com/img.jpg',
        'ubicacion': {'ciudad': 'Barcelona'},
        'categorias': [],
        'es_gratuito': true,
        'precio_entrada': null,
        'activo': true,
        'tipo': 'api',
      };

      // Primera llamada — simula respuesta HTTP
      when(() => mockApiService.get('/eventos/42/')).thenAnswer(
        (_) async => http.Response(jsonEncode(eventJson), 200),
      );

      final first = await provider.getEventById('42');
      expect(first, isNotNull);
      expect(first!.id, '42');

      // Segunda llamada — NO debe llamar al service
      final second = await provider.getEventById('42');
      expect(second, isNotNull);
      expect(second!.id, '42');

      // Verificar que mockApiService.get solo se llamó UNA vez
      verify(() => mockApiService.get('/eventos/42/')).called(1);
    });

    test('loadMapEvents with same bbox uses cache on second call', () async {
      final mapJson = jsonEncode([
        {
          'id': '1',
          'titulo': 'Evento',
          'fecha_inicio': '2026-05-10',
          'imagen_url': 'https://example.com/img.jpg',
          'ubicacion': {'ciudad': 'Barcelona', 'latitud': '41.39', 'longitud': '2.15'},
          'categorias': [],
          'es_gratuito': true,
          'precio_entrada': null,
          'activo': true,
          'tipo': 'api',
        }
      ]);

      when(() => mockApiService.get(any())).thenAnswer(
        (_) async => http.Response(mapJson, 200),
      );

      await provider.loadMapEvents(
        latMin: 41.0,
        latMax: 42.0,
        lonMin: 2.0,
        lonMax: 3.0,
      );

      await provider.loadMapEvents(
        latMin: 41.0,
        latMax: 42.0,
        lonMin: 2.0,
        lonMax: 3.0,
      );

      // Solo una llamada HTTP pese a dos invocaciones
      verify(() => mockApiService.get(any())).called(1);
    });

    test('loadMoreEvents appends to existing list without clearing it', () async {
      // Primera página
      final page1 = {
        'count': 40,
        'next': 'http://testserver/api/eventos/?page=2',
        'previous': null,
        'results': [
          {
            'id': '1', 'titulo': 'E1', 'fecha_inicio': '2026-05-10',
            'imagen_url': '', 'ubicacion': null, 'categorias': [],
            'es_gratuito': true, 'precio_entrada': null, 'activo': true, 'tipo': 'api',
          },
        ],
      };
      // Segunda página
      final page2 = {
        'count': 40,
        'next': null,
        'previous': 'http://testserver/api/eventos/?page=1',
        'results': [
          {
            'id': '2', 'titulo': 'E2', 'fecha_inicio': '2026-05-11',
            'imagen_url': '', 'ubicacion': null, 'categorias': [],
            'es_gratuito': false, 'precio_entrada': '10.00', 'activo': true, 'tipo': 'api',
          },
        ],
      };

      when(() => mockFiltros.getFilteredEvents(
        categorias: any(named: 'categorias'),
        ciudad: any(named: 'ciudad'),
        comarca: any(named: 'comarca'),
        fechaDesde: any(named: 'fechaDesde'),
        fechaHasta: any(named: 'fechaHasta'),
        precioMax: any(named: 'precioMax'),
        esGratuito: any(named: 'esGratuito'),
        search: any(named: 'search'),
      )).thenAnswer((_) async => []);

      // Simular que loadEvents guardó nextUrl
      when(() => mockApiService.get('/eventos/?page=2')).thenAnswer(
        (_) async => http.Response(jsonEncode(page2), 200),
      );

      // Inyectar estado de primera página manualmente via método público
      provider.setNextUrlForTest('http://testserver/api/eventos/?page=2');
      provider.addEventsWeeklyForTest([]);  // lista vacía para empezar

      await provider.loadMoreEvents();

      expect(provider.eventsWeekly.length, 1);
      expect(provider.hasMore, false);
    });
  });
}
```

**Step 2: Ejecutar para confirmar que falla**

```bash
cd frontend && flutter test test/providers/event_provider_cache_test.dart
```

Salida esperada: errores de compilación porque `setNextUrlForTest`, `addEventsWeeklyForTest`, `hasMore`, `loadMoreEvents` no existen aún.

**Step 3: Commit del test**

```bash
git add frontend/test/providers/event_provider_cache_test.dart
git commit -m "test: add failing cache/pagination tests for EventProvider"
```

---

## Task 12: Implementar caché local + paginación en EventProvider

**Files:**
- Modify: `frontend/lib/providers/event_provider.dart`

**Step 1: Reemplazar el contenido de EventProvider**

Reemplazar `frontend/lib/providers/event_provider.dart` con:

```dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/event_model.dart';
import '../services/api_service.dart';
import '../services/api_service_filtros.dart';

class EventProvider extends ChangeNotifier {
  final ApiService _apiService;
  final ApiServiceFiltros _filtrosService;

  final List<EventModel> _eventsToday = [];
  final List<EventModel> _eventsWeekly = [];
  final List<EventModel> _mapEvents = [];

  // In-memory event cache: id -> EventModel
  final Map<String, EventModel> _cache = {};

  // Map bbox cache: cache_key -> (timestamp, events)
  final Map<String, (DateTime, List<EventModel>)> _mapCache = {};
  static const int _mapCacheMaxEntries = 10;
  static const Duration _mapCacheTtl = Duration(minutes: 2);

  // Pagination state
  String? _nextUrl;
  bool _hasMore = false;
  bool _isLoadingMore = false;

  bool _isLoading = false;
  String? _error;

  EventProvider({ApiService? apiService, ApiServiceFiltros? filtrosService})
      : _apiService = apiService ?? ApiService(),
        _filtrosService = filtrosService ?? ApiServiceFiltros();

  List<EventModel> get eventsToday => _eventsToday;
  List<EventModel> get eventsWeekly => _eventsWeekly;
  List<EventModel> get mapEvents => _mapEvents;
  bool get isLoading => _isLoading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;

  // ── Helpers de test (solo en debug / test) ──────────────────────────
  @visibleForTesting
  void setNextUrlForTest(String? url) {
    _nextUrl = url;
    _hasMore = url != null;
  }

  @visibleForTesting
  void addEventsWeeklyForTest(List<EventModel> events) {
    _eventsWeekly
      ..clear()
      ..addAll(events);
  }

  // ── Carga inicial de eventos ────────────────────────────────────────
  Future<void> loadEvents({
    List<int>? categorias,
    String? ciudad,
    String? comarca,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    double? precioMax,
    bool? esGratuito,
    String? search,
  }) async {
    _isLoading = true;
    _error = null;
    _nextUrl = null;
    _hasMore = false;
    notifyListeners();

    try {
      if (kDebugMode) debugPrint('API REQUEST (Home): GET /eventos/');

      final realEvents = await _filtrosService.getFilteredEvents(
        categorias: categorias,
        ciudad: ciudad,
        comarca: comarca,
        fechaDesde: fechaDesde,
        fechaHasta: fechaHasta,
        precioMax: precioMax,
        esGratuito: esGratuito,
        search: search,
      );

      // Actualizar nextUrl y hasMore desde la respuesta paginada
      final paginationInfo = _filtrosService.lastPaginationInfo;
      if (paginationInfo != null) {
        _nextUrl = paginationInfo['next'] as String?;
        _hasMore = _nextUrl != null;
      }

      if (kDebugMode) debugPrint('API RESPONSE (Home): ${realEvents.length} events found.');

      _eventsToday.clear();
      _eventsWeekly.clear();

      // Añadir al caché local
      for (final event in realEvents) {
        _cache[event.id] = event;
      }

      if (realEvents.isNotEmpty) {
        if (realEvents.length > 3) {
          _eventsToday.addAll(realEvents.take(3));
          _eventsWeekly.addAll(realEvents.skip(3));
        } else {
          _eventsToday.addAll(realEvents);
        }
      }
    } catch (e) {
      _error = 'Error al cargar los eventos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Cargar más eventos (paginación) ────────────────────────────────
  Future<void> loadMoreEvents() async {
    if (_isLoadingMore || !_hasMore || _nextUrl == null) return;

    _isLoadingMore = true;
    notifyListeners();

    try {
      // Extraer solo el path+query de la URL completa
      final uri = Uri.parse(_nextUrl!);
      final endpoint = uri.path + (uri.query.isNotEmpty ? '?${uri.query}' : '');

      final response = await _apiService.get(endpoint);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        List<dynamic> eventsJson;

        if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
          eventsJson = decoded['results'] as List<dynamic>;
          _nextUrl = decoded['next'] as String?;
          _hasMore = _nextUrl != null;
        } else if (decoded is List) {
          eventsJson = decoded;
          _nextUrl = null;
          _hasMore = false;
        } else {
          eventsJson = [];
          _nextUrl = null;
          _hasMore = false;
        }

        final newEvents = eventsJson.map((j) => EventModel.fromJson(j as Map<String, dynamic>)).toList();
        for (final event in newEvents) {
          _cache[event.id] = event;
        }
        _eventsWeekly.addAll(newEvents);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error loading more events: $e');
    } finally {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  // ── Eventos del mapa (con caché en memoria) ─────────────────────────
  Future<void> loadMapEvents({
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
  }) async {
    final cacheKey = _buildMapCacheKey(latMin, latMax, lonMin, lonMax);

    // Consultar caché local del mapa
    if (_mapCache.containsKey(cacheKey)) {
      final (timestamp, cachedEvents) = _mapCache[cacheKey]!;
      if (DateTime.now().difference(timestamp) < _mapCacheTtl) {
        _mapEvents
          ..clear()
          ..addAll(cachedEvents);
        notifyListeners();
        return;
      }
      _mapCache.remove(cacheKey);
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      String queryParams = '';
      if (latMin != null && latMax != null && lonMin != null && lonMax != null) {
        queryParams =
            '?lat_min=$latMin&lat_max=$latMax&lon_min=$lonMin&lon_max=$lonMax';
      }

      if (kDebugMode) debugPrint('API REQUEST: GET /eventos/mapa/$queryParams');

      final response = await _apiService.get('/eventos/mapa/$queryParams');

      if (kDebugMode) {
        debugPrint('API RESPONSE STATUS: ${response.statusCode}');
      }

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(utf8.decode(response.bodyBytes));
        final events = data.map((e) => EventModel.fromJson(e as Map<String, dynamic>)).toList();

        // Actualizar caché de eventos individuales
        for (final event in events) {
          _cache[event.id] = event;
        }

        // Guardar en caché de mapa (LRU simple: eliminar la más antigua si lleno)
        if (_mapCache.length >= _mapCacheMaxEntries) {
          final oldestKey = _mapCache.entries
              .reduce((a, b) => a.value.$1.isBefore(b.value.$1) ? a : b)
              .key;
          _mapCache.remove(oldestKey);
        }
        _mapCache[cacheKey] = (DateTime.now(), events);

        _mapEvents
          ..clear()
          ..addAll(events);
      } else {
        _error = 'Error al cargar los eventos del mapa';
      }
    } catch (e) {
      if (kDebugMode) debugPrint('API ERROR: $e');
      _error = 'Error al cargar los eventos: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Detalle de evento (con caché) ───────────────────────────────────
  Future<EventModel?> getEventById(String id) async {
    // Consultar caché primero
    if (_cache.containsKey(id)) {
      return _cache[id];
    }

    try {
      final response = await _apiService.get('/eventos/$id/');
      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final event = EventModel.fromJson(data as Map<String, dynamic>);
        _cache[id] = event;
        return event;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Error fetching event $id: $e');
    }
    return null;
  }

  // ── Búsqueda de eventos ─────────────────────────────────────────────
  Future<List<EventModel>> searchEvents(String query) async {
    if (query.isEmpty) return [];
    try {
      final results = await _filtrosService.getFilteredEvents(search: query);
      for (final event in results) {
        _cache[event.id] = event;
      }
      return results;
    } catch (e) {
      return [];
    }
  }

  // ── Limpiar caché (ej. al hacer logout) ─────────────────────────────
  void clearCache() {
    _cache.clear();
    _mapCache.clear();
  }

  // ── Helpers privados ────────────────────────────────────────────────
  String _buildMapCacheKey(
    double? latMin,
    double? latMax,
    double? lonMin,
    double? lonMax,
  ) {
    if (latMin == null || latMax == null || lonMin == null || lonMax == null) {
      return 'map_no_bbox';
    }
    // Redondear a 2 decimales para agrupar bboxes casi idénticos
    final lat1 = latMin.toStringAsFixed(2);
    final lat2 = latMax.toStringAsFixed(2);
    final lon1 = lonMin.toStringAsFixed(2);
    final lon2 = lonMax.toStringAsFixed(2);
    return 'map_${lat1}_${lat2}_${lon1}_${lon2}';
  }
}
```

**Step 2: Actualizar ApiServiceFiltros para exponer paginationInfo**

En `frontend/lib/services/api_service_filtros.dart`, añadir un campo `lastPaginationInfo` que guarde `next` y `count` de la última respuesta paginada:

Añadir campo después de la definición de la clase:
```dart
Map<String, dynamic>? lastPaginationInfo;
```

En el método `getFilteredEvents`, después de parsear `decoded`:
```dart
if (decoded is Map<String, dynamic> && decoded.containsKey('results')) {
  lastPaginationInfo = {
    'next': decoded['next'],
    'count': decoded['count'],
    'previous': decoded['previous'],
  };
  eventsJson = decoded['results'];
} else if (decoded is List) {
  lastPaginationInfo = null;
  eventsJson = decoded;
} else {
  lastPaginationInfo = null;
  eventsJson = [];
}
```

**Step 3: Ejecutar los tests del provider**

```bash
cd frontend && flutter test test/providers/event_provider_cache_test.dart
```

Salida esperada: `All tests passed!`

**Step 4: Ejecutar todos los tests de Flutter**

```bash
cd frontend && flutter test
```

Salida esperada: todos en verde.

**Step 5: Commit**

```bash
git add frontend/lib/providers/event_provider.dart frontend/lib/services/api_service_filtros.dart
git commit -m "feat: add in-memory cache and pagination to EventProvider"
```

---

## Task 13: Implementar scroll infinito en HomeScreen

**Files:**
- Modify: `frontend/lib/screens/home_screen.dart`

**Step 1: Mover `_onSearchChanged` para usar `EventProvider.searchEvents`**

En `_HomeScreenState`, cambiar el método `_onSearchChanged` para que no instancie `ApiServiceFiltros` directamente:

```dart
void _onSearchChanged(String value) {
  setState(() {
    _searchQuery = value;
  });
  if (_debounce?.isActive ?? false) _debounce!.cancel();
  if (value.isEmpty) {
    setState(() {
      _searchResults = [];
      _isSearching = false;
    });
    return;
  }
  _debounce = Timer(const Duration(milliseconds: 500), () async {
    setState(() => _isSearching = true);
    try {
      final results = await context.read<EventProvider>().searchEvents(value);
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _searchResults = []; _isSearching = false; });
    }
  });
}
```

Eliminar el import de `api_service_filtros.dart` si ya no se usa en este archivo.

**Step 2: Añadir scroll infinito en `_buildVerticalGrid`**

Cambiar `_buildVerticalGrid` para detectar el final del scroll y llamar `loadMoreEvents`:

```dart
Widget _buildVerticalGrid(EventProvider provider) {
  final events = provider.eventsWeekly;

  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Column(
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 15,
            crossAxisSpacing: 15,
            childAspectRatio: 0.8,
          ),
          itemCount: events.length,
          itemBuilder: (context, index) {
            final event = events[index];
            return GestureDetector(
              onTap: () => _navigateToDetail(event),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        image: DecorationImage(
                          image: CachedNetworkImageProvider(
                            event.imageUrl.isNotEmpty
                                ? event.imageUrl
                                : 'https://via.placeholder.com/200x200',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.title,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    event.date,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            );
          },
        ),
        if (provider.hasMore)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: provider.isLoadingMore
                ? const CircularProgressIndicator(color: AppColors.primary)
                : TextButton(
                    onPressed: () => context.read<EventProvider>().loadMoreEvents(),
                    child: const Text('Cargar más eventos'),
                  ),
          ),
      ],
    ),
  );
}
```

**Step 3: Actualizar la firma del método en `_buildSuccess`**

Cambiar la llamada de `_buildVerticalGrid(provider.eventsWeekly)` a `_buildVerticalGrid(provider)`.

**Step 4: Verificar compilación y análisis**

```bash
cd frontend && flutter analyze
```

Salida esperada: sin nuevos errores.

**Step 5: Commit**

```bash
git add frontend/lib/screens/home_screen.dart
git commit -m "feat: add load-more pagination and move search to EventProvider in HomeScreen"
```

---

## Task 14: Limpiar debounce duplicado en MapScreen

**Files:**
- Modify: `frontend/lib/screens/map_screen.dart`

**Step 1: Identificar el debounce duplicado**

En `MapScreen`, hay dos timers: `_debounce` y `_debounceTimer`. Leer el archivo para identificar cuál se usa realmente en la lógica de búsqueda del mapa y cuál es el duplicado.

**Step 2: Eliminar el timer redundante**

El timer que no actualiza el estado de búsqueda/filtro directamente se elimina. Asegurarse de que en `dispose()` solo se cancela el timer que queda.

**Step 3: Verificar compilación**

```bash
cd frontend && flutter analyze
```

**Step 4: Commit**

```bash
git add frontend/lib/screens/map_screen.dart
git commit -m "fix: remove duplicate debounce timer in MapScreen"
```

---

## Task 15: Reemplazar NetworkImage en event_detail_screen y otros

**Files:**
- Modify: `frontend/lib/screens/event_detail_screen.dart`
- Modify: `frontend/lib/screens/saved_events/saved_events_screen.dart`
- Modify: `frontend/lib/widgets/swipe_card.dart` (si usa NetworkImage)

**Step 1: Añadir import a cada archivo**

```dart
import 'package:cached_network_image/cached_network_image.dart';
```

**Step 2: Reemplazar NetworkImage/Image.network en cada archivo**

Buscar todos los usos de `NetworkImage(` o `Image.network(` y reemplazarlos con `CachedNetworkImageProvider(` o `CachedNetworkImage(imageUrl:` respectivamente, manteniendo los mismos parámetros de tamaño y fit.

**Step 3: Verificar compilación**

```bash
cd frontend && flutter analyze
```

Salida esperada: sin errores.

**Step 4: Ejecutar todos los tests**

```bash
cd frontend && flutter test
```

Salida esperada: todos en verde.

**Step 5: Commit**

```bash
git add frontend/lib/screens/event_detail_screen.dart \
        frontend/lib/screens/saved_events/saved_events_screen.dart \
        frontend/lib/widgets/swipe_card.dart
git commit -m "perf: use CachedNetworkImage across all screens"
```

---

## Task 16: Llamar clearCache en logout

**Files:**
- Modify: `frontend/lib/providers/auth_provider.dart`

**Step 1: Localizar el método de logout en AuthProvider**

Leer `frontend/lib/providers/auth_provider.dart` y encontrar el método `logout` o `signOut`.

**Step 2: Añadir clearCache al logout**

Tras el método de logout del `AuthProvider`, asegurarse de que se llama a `EventProvider.clearCache()`. Esto puede hacerse vía Provider desde el contexto, o bien el `AuthProvider` puede recibir una referencia al `EventProvider`. La opción más simple: en la pantalla que gestiona el logout (probablemente `ProfileScreen`), llamar ambos providers secuencialmente.

Buscar en `profile_screen.dart` o donde se llame al logout y añadir:
```dart
context.read<EventProvider>().clearCache();
```

**Step 3: Commit**

```bash
git add frontend/lib/screens/profile_screen.dart  # o donde esté el logout
git commit -m "feat: clear event cache on user logout"
```

---

## Task 17: Verificación final

**Step 1: Ejecutar todos los tests del backend**

```bash
cd backend && python manage.py test --settings=config.settings.local -v 2
```

Salida esperada: todos los tests en verde, incluyendo los nuevos tests de caché.

**Step 2: Ejecutar todos los tests del frontend**

```bash
cd frontend && flutter test
```

Salida esperada: todos en verde.

**Step 3: Lint backend**

```bash
cd backend && flake8 events/ config/ users/ --max-line-length=99
```

Salida esperada: sin errores (los `# noqa: S324` para MD5 están en su sitio).

**Step 4: Lint frontend**

```bash
cd frontend && flutter analyze && dart format --output=none --set-exit-if-changed lib/
```

Salida esperada: `No issues found!`

**Step 5: Commit final si hay cambios pendientes**

```bash
git add -p  # revisar cambios pendientes
git commit -m "chore: final lint fixes for performance feature"
```

---

## Resumen de cambios

| Área | Cambio | Impacto |
|------|--------|---------|
| Docker | Redis 7 service | Habilita caché distribuida |
| Backend | django-redis en requirements | Dependencia caché |
| Backend | CACHES config en base.py | Configuración central |
| Backend | CategoriaListView cached 1h | -100% queries repetidas |
| Backend | EventoListView cached 5min | -100% queries repetidas por params |
| Backend | EventoMapaView cached 5min + hard-cap 300 | Mapa deja de ser lento |
| Backend | Índice compuesto (activo, fecha_inicio) | Queries más rápidas |
| Frontend | cached_network_image | Imágenes del disco, no de red |
| Frontend | EventProvider in-memory cache | 0 HTTP en re-visita de evento |
| Frontend | EventProvider map cache 2min | 0 HTTP en movimiento leve de mapa |
| Frontend | Paginación loadMoreEvents | Load inicial más rápido |
| Frontend | searchEvents en provider | Reutiliza instancia, cachea resultados |
| Frontend | Cleanup debounce MapScreen | Corrección de bug latente |
