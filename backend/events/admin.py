from django.contrib import admin

from .models import Categoria, Evento, EventoDataset, EventoUsuario, SolicitudAcceso, Ubicacion

admin.site.register(Categoria)
admin.site.register(Ubicacion)
admin.site.register(Evento)
admin.site.register(EventoDataset)
admin.site.register(EventoUsuario)
admin.site.register(SolicitudAcceso)
