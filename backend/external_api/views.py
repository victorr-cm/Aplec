from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import OpenApiExample, OpenApiParameter, extend_schema

from django.db.models import F, FloatField, Value
from django.db.models.functions import ACos, Cast, Cos, Radians, Sin

from rest_framework import status
from rest_framework.authentication import TokenAuthentication
from rest_framework.pagination import PageNumberPagination
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import Evento

from .serializers import EventoExternalSerializer

DEFAULT_RADIUS_KM = 10


def _haversine_annotation(lat: float, lon: float):
    """Returns a Django ORM expression for Haversine distance in km."""
    lat_field = Cast(F("ubicacion__latitud"), FloatField())
    lon_field = Cast(F("ubicacion__longitud"), FloatField())
    return 6371.0 * ACos(
        Cos(Radians(Value(lat)))
        * Cos(Radians(lat_field))
        * Cos(Radians(lon_field) - Radians(Value(lon)))
        + Sin(Radians(Value(lat))) * Sin(Radians(lat_field))
    )


@extend_schema(
    tags=["External API"],
    summary="Get events near coordinates",
    description=(
        "Returns active events within a given radius of the provided coordinates. "
        "Requires Token authentication. Contact the L'APLEC team to obtain a token."
    ),
    parameters=[
        OpenApiParameter(
            name="lat",
            type=OpenApiTypes.FLOAT,
            location=OpenApiParameter.QUERY,
            required=True,
            description="Latitude of the search centre (e.g. 41.3851)",
        ),
        OpenApiParameter(
            name="lon",
            type=OpenApiTypes.FLOAT,
            location=OpenApiParameter.QUERY,
            required=True,
            description="Longitude of the search centre (e.g. 2.1734)",
        ),
        OpenApiParameter(
            name="radio_km",
            type=OpenApiTypes.FLOAT,
            location=OpenApiParameter.QUERY,
            required=False,
            description=f"Search radius in kilometres (default: {DEFAULT_RADIUS_KM})",
        ),
    ],
    examples=[
        OpenApiExample(
            name="Barcelona centre, 10 km radius",
            value=None,
            request_only=False,
            response_only=False,
            description="?lat=41.3851&lon=2.1734&radio_km=10",
        )
    ],
    responses={
        200: EventoExternalSerializer(many=True),
        400: None,
        401: None,
    },
)
class EventosByLocationView(APIView):
    authentication_classes = [TokenAuthentication]
    permission_classes = [IsAuthenticated]

    def get(self, request):
        lat_str = request.query_params.get("lat")
        lon_str = request.query_params.get("lon")
        radio_str = request.query_params.get("radio_km", str(DEFAULT_RADIUS_KM))

        if lat_str is None or lon_str is None:
            return Response(
                {"error": "Los parámetros 'lat' y 'lon' son obligatorios."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            lat = float(lat_str)
            lon = float(lon_str)
            radio_km = float(radio_str)
        except ValueError:
            return Response(
                {"error": "Los parámetros 'lat', 'lon' y 'radio_km' deben ser números."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        distance_expr = _haversine_annotation(lat, lon)

        queryset = (
            Evento.objects.filter(activo=True, ubicacion__isnull=False)
            .select_related("ubicacion")
            .prefetch_related("categorias")
            .annotate(distance_km=distance_expr)
            .filter(distance_km__lte=radio_km)
            .order_by("distance_km")
        )

        paginator = PageNumberPagination()
        paginator.page_size = 20
        page = paginator.paginate_queryset(queryset, request)
        serializer = EventoExternalSerializer(page, many=True)
        return paginator.get_paginated_response(serializer.data)
