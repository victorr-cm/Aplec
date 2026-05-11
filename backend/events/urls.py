from django.urls import path

from .views import (
    CategoriaListView,
    CheckInGPSView,
    EventoAceptarView,
    EventoDetailView,
    EventoGuardadoCreateView,
    EventoGuardadoDeleteView,
    EventoGuardadoListView,
    EventoListView,
    EventoMapaView,
    EventoPrivadoCreateView,
    EventoPrivadoUpdateView,
    EventoRechazarView,
    EventoUsuarioCreateView,
    HistorialEventosView,
    MisEventosListView,
    PaseEntradaView,
    SolicitudAccesoCreateView,
    SolicitudAccesoUpdateView,
    SolicitudesRecibidasListView,
    ValidarAsistenciaView,
    add_event_to_calendar,
    google_oauth_callback,
    google_oauth_start,
)

urlpatterns = [
    path("categorias/", CategoriaListView.as_view(), name="categorias-list"),
    path("eventos/", EventoListView.as_view(), name="eventos-list"),
    path("eventos/mapa/", EventoMapaView.as_view(), name="eventos-mapa"),
    path("eventos/usuario/", EventoUsuarioCreateView.as_view(), name="evento-usuario-create"),
    path("eventos/mis-eventos/", MisEventosListView.as_view(), name="mis-eventos-list"),
    path("eventos/historial/", HistorialEventosView.as_view(), name="historial-eventos"),
    path("eventos/guardados/", EventoGuardadoListView.as_view(), name="eventos-guardados-list"),
    path(
        "eventos/guardados/guardar/",
        EventoGuardadoCreateView.as_view(),
        name="eventos-guardados-create",
    ),
    path(
        "eventos/guardados/<int:evento_id>/",
        EventoGuardadoDeleteView.as_view(),
        name="eventos-guardados-delete",
    ),
    path("eventos/<int:id>/", EventoDetailView.as_view(), name="eventos-detail"),
    path("eventos/<int:id>/aceptar/", EventoAceptarView.as_view(), name="evento-aceptar"),
    path("eventos/<int:id>/rechazar/", EventoRechazarView.as_view(), name="evento-rechazar"),
    path("eventos-privados/", EventoPrivadoCreateView.as_view(), name="evento-privado-create"),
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
    path(
        "eventos-privados/<int:id>/",
        EventoPrivadoUpdateView.as_view(),
        name="evento-privado-update",
    ),
    path(
        "eventos/<int:evento_id>/calendario/", add_event_to_calendar, name="add-event-to-calendar"
    ),
    path("google/auth/", google_oauth_start, name="google-oauth-start"),
    path("google/callback/", google_oauth_callback, name="google-oauth-callback"),
    path("eventos/<int:pk>/attendance/qr-token/", PaseEntradaView.as_view(), name="qr-token"),
    path(
        "eventos/<int:pk>/validar-asistencia/",
        ValidarAsistenciaView.as_view(),
        name="validar-asistencia-qr",
    ),
    path("eventos/<int:pk>/attendance/checkin/", CheckInGPSView.as_view(), name="checkin-gps"),
]
