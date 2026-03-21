from rest_framework import permissions


class IsEventOwner(permissions.BasePermission):
    """Solo permite la acción si el usuario es el creador del evento asociado."""

    def has_object_permission(self, request, view, obj):
        return obj.evento_usuario.creador == request.user


class IsOwnerPermission(permissions.BasePermission):
    """Permite el paso solo al creador del Evento."""

    def has_object_permission(self, request, view, obj):
        if not hasattr(obj, "evento_usuario"):
            return False
        return obj.evento_usuario.creador == request.user
