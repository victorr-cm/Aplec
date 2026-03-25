from django.urls import path

from .views import (
    CategoriaListView,
    EventoDetailView,
    EventoListView,
    EventoMapaView,
    EventoPrivadoCreateView,
    EventoPrivadoUpdateView,
    EventoUsuarioCreateView,
    MisEventosListView,
    SolicitudAccesoCreateView,
    SolicitudAccesoUpdateView,
    SolicitudesRecibidasListView,
)

urlpatterns = [
    path("categorias/", CategoriaListView.as_view(), name="categorias-list"),
    path("eventos/", EventoListView.as_view(), name="eventos-list"),
    path("eventos/mapa/", EventoMapaView.as_view(), name="eventos-mapa"),
    path("eventos/<int:id>/", EventoDetailView.as_view(), name="eventos-detail"),
    path("eventos/usuario/", EventoUsuarioCreateView.as_view(), name="evento-usuario-create"),
    path("eventos/mis-eventos/", MisEventosListView.as_view(), name="mis-eventos-list"),
    path(
        "eventos-privados/<int:id>/solicitar/",
        SolicitudAccesoCreateView.as_view(),
        name="solicitar-acceso",
    ),
    path(
        "eventos-privados/<int:id>/solicitudes/recibidas/",
        SolicitudesRecibidasListView.as_view(),
        name="solicitudes-recibidas",
    ),
    path(
        "eventos-privados/<int:id>/solicitudes/<int:solicitud_id>/responder/",
        SolicitudAccesoUpdateView.as_view(),
        name="responder-solicitud",
    ),
    path("eventos-privados/", EventoPrivadoCreateView.as_view(), name="evento-privado-create"),
    path(
        "eventos-privados/<int:id>/",
        EventoPrivadoUpdateView.as_view(),
        name="evento-privado-update",
    ),
]
