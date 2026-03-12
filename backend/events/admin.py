from django.contrib import admin

from .models import Categoria, Evento, EventoDataset, Ubicacion

admin.site.register(Categoria)
admin.site.register(Ubicacion)
admin.site.register(Evento)
admin.site.register(EventoDataset)
