from django.urls import path

from .views import CategoriaListView, EventoDetailView, EventoListView

urlpatterns = [
    path("categorias/", CategoriaListView.as_view(), name="categorias-list"),
    path("eventos/", EventoListView.as_view(), name="eventos-list"),
    path("eventos/<int:id>/", EventoDetailView.as_view(), name="eventos-detail"),
]
