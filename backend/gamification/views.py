from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import SolicitudAcceso

from .models import Badge, UserBadge


class UserBadgeProgressView(APIView):
    """
    GET /api/usuarios/me/insignias/
    Devuelve el progreso del usuario en cada categoría y nivel de insignias.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        # Obtenemos las asistencias del usuario (SolicitudAcceso aceptada)
        # Esto sirve como base para el conteo de eventos por categoría.
        attendances = SolicitudAcceso.objects.filter(
            solicitante=user, estado="aceptada"
        ).select_related("evento_usuario__evento")

        import unicodedata

        def normalize_cat(c_name):
            # Normalizes "Música" -> "musica", "Gastronomía" -> "gastronomia"
            n = unicodedata.normalize("NFKD", c_name).encode("ASCII", "ignore").decode("utf-8")
            return n.lower()

        # Contamos cuántos eventos ha asistido por cada categoría
        category_counts = {}
        for attendance in attendances:
            for cat in attendance.evento_usuario.evento.categorias.all():
                cat_name = normalize_cat(cat.nombre)
                category_counts[cat_name] = category_counts.get(cat_name, 0) + 1

        # Obtenemos todas las insignias disponibles
        all_badges = Badge.objects.all().order_by("category", "required_events")

        # Obtenemos las insignias ya obtenidas por el usuario
        earned_badges = {ub.badge_id: ub.earned_at for ub in UserBadge.objects.filter(user=user)}

        progress_data = []
        for badge in all_badges:
            # Buscamos el conteo para la categoría de la insignia
            # Usamos badge.category (que es un choice) para buscar en el diccionario
            current_count = category_counts.get(badge.category.lower(), 0)

            is_earned = badge.id in earned_badges
            earned_at = earned_badges.get(badge.id)

            # --- LÓGICA DE DESBLOQUEO AUTOMÁTICO ---
            # Otorga la insignia automáticamente si cumple requisitos
            if not is_earned and current_count >= badge.required_events:
                new_user_badge = UserBadge.objects.create(user=user, badge=badge)
                is_earned = True
                earned_at = new_user_badge.earned_at

            progress_data.append(
                {
                    "id": badge.id,
                    "name": badge.name,
                    "description": badge.description,
                    "category": badge.category,
                    "level": badge.level,
                    "required_events": badge.required_events,
                    "current_events": current_count,
                    "earned": is_earned,
                    "earned_at": earned_at,
                }
            )

        return Response(progress_data)
