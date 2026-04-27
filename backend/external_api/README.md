# L'APLEC — External API

## Overview

This API allows you to retrieve cultural events from L'APLEC filtered by geographic proximity.

## Authentication

All requests require a static API token. Include it in the `Authorization` header:

```
Authorization: Token <your-token>
```

Contact the L'APLEC team to obtain your token.

## Endpoint

### GET /api/external/eventos/

Returns active events near a given location, ordered by distance.

#### Query Parameters

| Parameter  | Type  | Required | Default | Description                    |
|------------|-------|----------|---------|--------------------------------|
| `lat`      | float | yes      | —       | Latitude of the search centre  |
| `lon`      | float | yes      | —       | Longitude of the search centre |
| `radio_km` | float | no       | 10      | Search radius in kilometres    |

#### Example Request

```bash
curl -X GET "https://api.aplec.cat/api/external/eventos/?lat=41.3851&lon=2.1734&radio_km=10" \
  -H "Authorization: Token your_token_here"
```

#### Example Response

```json
{
  "count": 2,
  "next": null,
  "previous": null,
  "results": [
    {
      "id": 42,
      "titulo": "Festival de Jazz",
      "descripcion": "Gran festival de jazz al Palau de la Música.",
      "fecha_inicio": "2026-06-01",
      "fecha_fin": "2026-06-03",
      "precio_entrada": "15.00",
      "es_gratuito": false,
      "modalidad": "presencial",
      "imagen_url": "https://...",
      "url_web": "https://...",
      "categorias": ["Música", "Festival"],
      "ubicacion": {
        "latitud": "41.387015",
        "longitud": "2.169882",
        "ciudad": "Barcelona",
        "comarca": "Barcelonès",
        "direccion": "Carrer de Sant Pere Més Alt, 4",
        "venue": "Palau de la Música Catalana"
      },
      "distancia_km": 1.2
    }
  ]
}
```

#### Response Fields

| Field            | Type            | Description                                  |
|------------------|-----------------|----------------------------------------------|
| `id`             | integer         | Unique event identifier                      |
| `titulo`         | string          | Event title                                  |
| `descripcion`    | string / null   | Full event description                       |
| `fecha_inicio`   | date / null     | Start date (YYYY-MM-DD)                      |
| `fecha_fin`      | date / null     | End date (YYYY-MM-DD)                        |
| `precio_entrada` | decimal / null  | Ticket price                                 |
| `es_gratuito`    | boolean         | Whether the event is free                    |
| `modalidad`      | string / null   | Format (e.g. "presencial", "online")         |
| `imagen_url`     | url / null      | Event image URL                              |
| `url_web`        | url / null      | Official event website                       |
| `categorias`     | array[string]   | List of category names                       |
| `ubicacion`      | object / null   | Location details (see below)                 |
| `distancia_km`   | float / null    | Distance from search point in kilometres     |

**`ubicacion` fields:**

| Field       | Type          | Description                     |
|-------------|---------------|---------------------------------|
| `latitud`   | decimal       | Latitude                        |
| `longitud`  | decimal       | Longitude                       |
| `ciudad`    | string / null | City name                       |
| `comarca`   | string / null | County/region (Catalan comarca) |
| `direccion` | string / null | Street address                  |
| `venue`     | string / null | Venue name                      |

## Pagination

Results are paginated (20 per page). Use the `next` and `previous` URLs to navigate:

```bash
curl -X GET "https://api.aplec.cat/api/external/eventos/?lat=41.3851&lon=2.1734&page=2" \
  -H "Authorization: Token your_token_here"
```

## Error Responses

| Status | Meaning                                    |
|--------|--------------------------------------------|
| 400    | Missing or invalid `lat`/`lon` parameters  |
| 401    | Missing or invalid token                   |

## Interactive Documentation

Full interactive API docs (Swagger UI) are available at:

```
https://api.aplec.cat/api/docs/
```

Find the **External API** section to explore and test the endpoint directly.
