from django.urls import path

from .views import EventosByLocationView

urlpatterns = [
    path("external/eventos/", EventosByLocationView.as_view(), name="external-eventos"),
]
