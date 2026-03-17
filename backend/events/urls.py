from django.urls import path

from .views import CategoriaListView, EventoDetailView, EventoListView, EventoMapaView

urlpatterns = [
    path("categorias/", CategoriaListView.as_view(), name="categorias-list"),
    path("eventos/", EventoListView.as_view(), name="eventos-list"),
    path("eventos/mapa/", EventoMapaView.as_view(), name="eventos-mapa"),
    path("eventos/<int:id>/", EventoDetailView.as_view(), name="eventos-detail"),
]
