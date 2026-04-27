# Design: Performance — Caché, Paginación y Optimizaciones

**Fecha:** 2026-04-27
**Rama:** `feature/cache-efficency`
**Alcance:** Backend (Django) + Frontend (Flutter)

---

## Contexto y problema

L'APLEC carga datos culturales masivos de la API de Dades Obertes de Catalunya.
Los cuellos de botella identificados son:

1. **Mapa lento**: `EventoMapaView` devuelve TODOS los eventos activos con ubicación sin límite ni caché. Con miles de eventos, el response body es enorme y el renderizado del mapa se bloquea.
2. **Sin caché en backend**: cada request a `/eventos/`, `/eventos/mapa/`, `/categorias/` golpea PostgreSQL directamente, incluso para queries idénticas.
3. **Paginación ignorada en frontend**: el backend ya pagina (PAGE_SIZE=20, devuelve `next`/`count`), pero el frontend descarta `next` y no implementa "cargar más".
4. **Sin caché local de eventos**: `getEventById()` hace una request HTTP cada vez, aunque el evento ya fue cargado previamente.
5. **Sin caché de imágenes en disco**: `NetworkImage` re-descarga imágenes en cada rebuild de widget.
6. **Instancias sueltas de servicios**: `HomeScreen` crea `ApiServiceFiltros()` directamente en lugar de usar el `EventProvider`, saltándose cualquier caché futura.
7. **Doble debounce timer** en `MapScreen` (`_debounce` y `_debounceTimer` hacen lo mismo).

---

## Decisiones de diseño

- **Redis**: se añade como nuevo servicio Docker. Es el backend de caché de Django. Alternativa (`LocMemCache`) descartada porque no sobrevive reinicios del worker y no escala a múltiples workers.
- **Mapa**: hard-cap de 300 eventos + bbox siempre obligatorio desde el cliente. No se hace clustering server-side para no cambiar el contrato de la API ni el frontend de markers.
- **Paginación**: se implementa "cargar más" (scroll infinito) solo en Home. El mapa no pagina (usa bbox + cap). El swipe feed usa mock data (fuera de scope).
- **Caché local Flutter**: in-memory dentro del `EventProvider` (Map id→EventModel). No se persiste a disco para no añadir dependencias. TTL implícito: se limpia en logout.

---

## Arquitectura

```
Flutter App
  ├── EventProvider (in-memory cache, pagination state)
  │     ├── _cache: Map<String, EventModel>        ← caché de eventos por id
  │     ├── _mapCache: Map<String, List<EventModel>> ← caché bbox → eventos mapa
  │     ├── _nextUrl: String?                       ← cursor de paginación
  │     └── _hasMore: bool
  └── ApiService / ApiServiceFiltros (HTTP client, sin estado)

Django API (Docker)
  ├── Redis (cache backend)
  │     ├── categorias → TTL 1h
  │     ├── eventos lista (por hash de query params) → TTL 5min
  │     └── eventos mapa (por bbox redondeado) → TTL 5min
  ├── EventoListView (paginación: PAGE_SIZE=20, devuelve next/count)
  ├── EventoMapaView (hard-cap 300, bbox siempre, caché Redis)
  └── CategoriaListView (caché Redis 1h)
```

---

## Sección 1 — Backend: Redis + caché

### 1.1 Docker
Añadir servicio `redis:7-alpine` en `docker-compose.yml` en la red `aplec-network`.
Añadir `redis` como dependencia del servicio `web`.

### 1.2 Dependencias
Añadir a `requirements.txt`:
- `django-redis>=5.4`
- `redis>=5.0`

### 1.3 Settings (`base.py`)
```python
CACHES = {
    "default": {
        "BACKEND": "django_redis.cache.RedisCache",
        "LOCATION": env("REDIS_URL", "redis://redis:6379/1"),
        "OPTIONS": {"CLIENT_CLASS": "django_redis.client.DefaultClient"},
        "TIMEOUT": 300,  # 5 min default
    }
}
```
En `local.py`: `REDIS_URL = "redis://redis:6379/1"` (via `.env` o hardcoded para dev).

### 1.4 Caché en vistas
Usar el decorador `@method_decorator(cache_page(ttl), name='dispatch')` o caché manual con `cache.get/set` para poder usar la clave de query params.

- `CategoriaListView`: `cache_page(3600)` — 1 hora.
- `EventoListView`: caché manual con clave = `"eventos_list_" + hash(sorted(query_params))` — 5 min.
- `EventoMapaView`: caché manual con clave = `"eventos_mapa_" + hash(bbox_rounded)` — 5 min. Hard-cap `[:300]` en el queryset.

### 1.5 Índice DB adicional
```python
# events/models.py — class Meta de Evento
models.Index(fields=["activo", "fecha_inicio"], name="events_evento_activo_fecha_idx")
```
Nueva migración.

---

## Sección 2 — Frontend: Paginación + caché local

### 2.1 `EventProvider` — paginación
Nuevos campos: `_nextUrl`, `_hasMore`, `_isLoadingMore`.
Nuevo método `loadMoreEvents()`: hace GET a `_nextUrl`, hace `addAll` (no clear) a `_eventsWeekly`.

### 2.2 `EventProvider` — caché de eventos
Nuevo campo `_cache: Map<String, EventModel>`.
- `loadEvents()` y `loadMapEvents()` populan el caché al parsear cada evento.
- `getEventById(id)`: consulta `_cache[id]` primero; solo hace HTTP si no está.

### 2.3 `EventProvider` — caché de mapa
Nuevo campo `_mapCache: Map<String, List<EventModel>>` (clave = bbox redondeado a 2 decimales).
- `loadMapEvents()` consulta `_mapCache` primero. Si existe y tiene < 2 min (timestamp guardado), devuelve caché sin HTTP.

### 2.4 `HomeScreen` — scroll infinito
El `GridView` se convierte en `ListView` con un item extra al final que es un spinner cuando `_hasMore && !_isLoadingMore`. Al llegar al final llama `context.read<EventProvider>().loadMoreEvents()`.

### 2.5 `HomeScreen._onSearchChanged()` — mover al provider
Eliminar `ApiServiceFiltros()` directo. Añadir `EventProvider.searchEvents(query)` que reutiliza `_filtrosService` y también cachea resultados de búsqueda en `_cache`.

---

## Sección 3 — Frontend: Imágenes + limpieza

### 3.1 `cached_network_image`
Añadir `cached_network_image: ^3.4.1` a `pubspec.yaml`.
Reemplazar todos los `Image.network(url)` y `NetworkImage(url)` por `CachedNetworkImage(imageUrl: url)` con un `placeholder` y `errorWidget` consistentes.
Archivos afectados: `home_screen.dart`, `map_screen.dart` (marcadores), `event_detail_screen.dart`, `saved_events_screen.dart`, `swipe_card.dart`.

### 3.2 Limpiar debounce duplicado en `MapScreen`
Eliminar `_debounceTimer` (o `_debounce`, el que esté sin usar en la lógica principal). Unificar en uno solo.

### 3.3 `SavedEventsProvider`
Asegurarse de que `getEventById` de los eventos guardados también consulta el caché del `EventProvider` antes de hacer HTTP.

---

## Sección 4 — Testing

### Backend
| Test | Qué verifica |
|------|-------------|
| `test_categoria_cached` | Segunda llamada a `/categorias/` no ejecuta queries DB (usa `assertNumQueries(0)` con caché populada) |
| `test_mapa_hard_cap` | Con 400 eventos activos con ubicación, la respuesta tiene máx 300 |
| `test_mapa_cached` | Segunda llamada con mismo bbox no ejecuta queries DB |
| `test_eventos_list_cached` | Segunda llamada con mismos params no ejecuta queries DB |
| `test_indice_migration` | La migración del índice compuesto aplica sin errores |
| Tests existentes | `make test` sigue en verde |

**Nota:** los tests de caché usan `override_settings(CACHES={"default": {"BACKEND": "django.core.cache.backends.locmem.LocMemCache"}})` para no depender de Redis en CI.

### Frontend
| Test | Qué verifica |
|------|-------------|
| `event_provider_cache_test` | `getEventById(id)` no llama al service si el evento está en caché |
| `event_provider_pagination_test` | `loadMoreEvents()` hace append, no reemplaza la lista |
| `event_provider_map_cache_test` | `loadMapEvents()` con mismo bbox no llama al service en segunda invocación |
| Tests existentes | `flutter test` sigue en verde |

---

## Qué NO cambia

- Contrato de la API (formato de respuesta, endpoints, autenticación).
- Lógica de negocio (filtros, moderación, acceso a eventos privados).
- CI/CD (los workflows de GitHub Actions no necesitan cambios, los tests usan LocMemCache).
- SwipeFeed (usa mock data, fuera de scope).

---

## Riesgos y mitigaciones

| Riesgo | Mitigación |
|--------|-----------|
| Redis no disponible en startup | `django-redis` tiene `IGNORE_EXCEPTIONS: True` → fallback a DB sin caché |
| Datos obsoletos en caché | TTL corto (5 min). Para datos críticos (moderación), no se cachea |
| Caché del mapa en Flutter consume mucha RAM | Cap de 10 entradas en `_mapCache` con LRU simple |
| `cached_network_image` no disponible en web | El paquete soporta web desde v3.3; verificar con `flutter analyze` |
