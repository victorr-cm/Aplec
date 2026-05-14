from django.contrib.auth import get_user_model
from django.db.models import Count, Q

from rest_framework.pagination import PageNumberPagination
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from events.models import Asistencia, Categoria

from .models import Badge, UserBadge

User = get_user_model()


class UserBadgeProgressView(APIView):
    """
    GET /api/usuarios/me/insignias/
    Devuelve el progreso del usuario en cada categoría y nivel de insignias.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        # Obtenemos las asistencias completadas del usuario
        attendances = Asistencia.objects.filter(user=user, status="completada").select_related(
            "evento"
        )

        import unicodedata

        def normalize_cat(c_name):
            # Normalizes "Música" -> "musica", "Gastronomía" -> "gastronomia"
            n = unicodedata.normalize("NFKD", c_name).encode("ASCII", "ignore").decode("utf-8")
            return n.lower()

        # Contamos cuántos eventos ha asistido por cada categoría
        category_counts = {}
        for attendance in attendances:
            for cat in attendance.evento.categorias.all():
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
                    "icon_url": badge.icon_url,
                    "icon_locked_url": badge.icon_locked_url,
                    "earned": is_earned,
                    "earned_at": earned_at,
                    "progress": {
                        "current": current_count,
                        "required": badge.required_events,
                    },
                }
            )

        from collections import defaultdict

        grouped = defaultdict(lambda: {"badges": [], "total": 0, "earned": 0})

        for item in progress_data:
            cat = item["category"]
            grouped[cat]["badges"].append(item)
            grouped[cat]["total"] += 1
            if item["earned"]:
                grouped[cat]["earned"] += 1

        CATEGORY_DISPLAY = {
            "musica": "Música",
            "deporte": "Deporte",
            "gastronomia": "Gastronomía",
            "cultura": "Cultura",
            "fiesta": "Fiesta",
            "otros": "Altres",
        }

        categories = [
            {
                "category": cat,
                "display_name": CATEGORY_DISPLAY.get(cat, cat.title()),
                "badges": data["badges"],
                "summary": {"total": data["total"], "earned": data["earned"]},
            }
            for cat, data in grouped.items()
        ]

        total_badges = sum(d["total"] for d in grouped.values())
        earned_badges = sum(d["earned"] for d in grouped.values())

        return Response(
            {
                "categories": categories,
                "global_summary": {
                    "total_badges": total_badges,
                    "earned_badges": earned_badges,
                },
            }
        )


class UserComarcasProgressView(APIView):
    """
    GET /api/usuarios/me/comarcas/
    Devuelve el estado de las 43 comarcas de Cataluña para el usuario.
    Cruza el historial de asistencias aceptadas con la comarca del evento.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        # 1. Obtener todas las asistencias completadas del usuario
        attendances = (
            Asistencia.objects.filter(user=user, status="completada")
            .select_related("evento__ubicacion")
            .order_by("created_at")
        )

        # 2. Registrar la primera vez que se visitó cada comarca
        # Usamos un diccionario para guardar {nombre_comarca: primera_fecha}
        visited_comarcas = {}
        for att in attendances:
            comarca = att.evento.ubicacion.comarca
            if comarca:
                # Normalización básica para matching (quitar espacios laterales)
                c_name = comarca.strip()
                if c_name not in visited_comarcas:
                    visited_comarcas[c_name] = att.created_at

        # 3. Lista oficial de las 43 comarcas de Cataluña (incluyendo Aran)
        # Basada en la división territorial actual utilizada en el frontend.
        COMARCAS_CATALUNYA = [
            "Alt Camp",
            "Alt Empordà",
            "Alt Penedès",
            "Alt Urgell",
            "Alta Ribagorça",
            "Anoia",
            "Bages",
            "Baix Camp",
            "Baix Ebre",
            "Baix Empordà",
            "Baix Llobregat",
            "Baix Penedès",
            "Barcelonès",
            "Berguedà",
            "Cerdanya",
            "Conca de Barberà",
            "Garraf",
            "Garrigues",
            "Garrotxa",
            "Gironès",
            "Lluçanès",
            "Maresme",
            "Moianès",
            "Montsià",
            "Noguera",
            "Osona",
            "Pallars Jussà",
            "Pallars Sobirà",
            "Pla de l'Estany",
            "Pla d'Urgell",
            "Priorat",
            "Ribera d'Ebre",
            "Ripollès",
            "Segarra",
            "Segrià",
            "Selva",
            "Solsonès",
            "Tarragonès",
            "Terra Alta",
            "Urgell",
            "Val d'Aran",
            "Vallès Occidental",
            "Vallès Oriental",
        ]

        # 4. Construir la respuesta
        # Para cada comarca oficial, verificamos si está en las visitadas
        data = []
        for name in COMARCAS_CATALUNYA:
            # Intentamos matching exacto
            first_visit = visited_comarcas.get(name)

            # Si no hay match exacto, intentamos matching ignorando mayúsculas/minúsculas
            # o variaciones comunes (ej: "Aran" vs "Val d'Aran")
            if not first_visit:
                for v_name, v_date in visited_comarcas.items():
                    if v_name.lower() == name.lower():
                        first_visit = v_date
                        break

            data.append(
                {
                    "nombre": name,
                    "desbloqueada": first_visit is not None,
                    "fecha_descubrimiento": first_visit if first_visit else None,
                }
            )

        return Response({"comarcas": data})


class RankingPagination(PageNumberPagination):
    page_size = 10
    page_query_param = "page"


class GlobalRankingView(APIView):
    """
    GET /api/rankings/global/?page=1
    Devuelve el ranking global de usuarios basado en asistencias completadas, paginado de 10 en 10.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        users_qs = (
            User.objects.filter(is_active=True)
            .annotate(
                asistencias_count=Count("asistencias", filter=Q(asistencias__status="completada"))
            )
            .order_by("-asistencias_count", "username")
        )

        paginator = RankingPagination()
        paginated_users = paginator.paginate_queryset(users_qs, request)

        ranking_data = []
        user_id = request.user.id

        # Calcular el offset inicial de la página actual
        page_num = int(request.query_params.get("page", 1))
        offset = (page_num - 1) * paginator.page_size

        for i, user in enumerate(paginated_users):
            pos = offset + i + 1
            is_me = user.id == user_id

            avatar_url = None
            if user.avatar:
                avatar_url = request.build_absolute_uri(user.avatar.url)

            data = {
                "posicion": pos,
                "user_id": user.id,
                "username": user.username or user.email.split("@")[0],
                "avatar": avatar_url,
                "puntuacion": user.asistencias_count,
                "es_usuario_actual": is_me,
            }
            ranking_data.append(data)

        # Siempre calcular la posición del usuario actual para mostrarla fuera del ranking paginado
        my_stats = (
            User.objects.filter(id=user_id)
            .annotate(count=Count("asistencias", filter=Q(asistencias__status="completada")))
            .first()
        )
        my_count = my_stats.count if my_stats else 0

        pos = (
            User.objects.filter(is_active=True)
            .annotate(count=Count("asistencias", filter=Q(asistencias__status="completada")))
            .filter(count__gt=my_count)
            .count()
            + 1
        )

        avatar_url = None
        if request.user.avatar:
            avatar_url = request.build_absolute_uri(request.user.avatar.url)

        user_rank_info = {
            "posicion": pos,
            "user_id": user_id,
            "username": request.user.username or request.user.email.split("@")[0],
            "avatar": avatar_url,
            "puntuacion": my_count,
            "es_usuario_actual": True,
        }

        return paginator.get_paginated_response(
            {"ranking": ranking_data, "user_ranking": user_rank_info}
        )


class ComarcaRankingView(APIView):
    """
    GET /api/rankings/comarca/?comarca=Baix+Llobregat&page=1
    Devuelve el ranking de usuarios para una comarca específica, paginado de 10 en 10.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        comarca = request.query_params.get("comarca")
        if not comarca:
            return Response({"error": "Se requiere el parámetro 'comarca'"}, status=400)

        users_qs = (
            User.objects.filter(is_active=True)
            .annotate(
                asistencias_count=Count(
                    "asistencias",
                    filter=Q(
                        asistencias__status="completada",
                        asistencias__evento__ubicacion__comarca=comarca,
                    ),
                )
            )
            .order_by("-asistencias_count", "username")
        )

        paginator = RankingPagination()
        paginated_users = paginator.paginate_queryset(users_qs, request)

        ranking_data = []
        user_id = request.user.id

        page_num = int(request.query_params.get("page", 1))
        offset = (page_num - 1) * paginator.page_size

        for i, user in enumerate(paginated_users):
            pos = offset + i + 1
            is_me = user.id == user_id

            avatar_url = None
            if user.avatar:
                avatar_url = request.build_absolute_uri(user.avatar.url)

            data = {
                "posicion": pos,
                "user_id": user.id,
                "username": user.username or user.email.split("@")[0],
                "avatar": avatar_url,
                "puntuacion": user.asistencias_count,
                "es_usuario_actual": is_me,
            }
            ranking_data.append(data)

        # Posición del usuario actual en esta comarca
        my_stats = (
            User.objects.filter(id=user_id)
            .annotate(
                count=Count(
                    "asistencias",
                    filter=Q(
                        asistencias__status="completada",
                        asistencias__evento__ubicacion__comarca=comarca,
                    ),
                )
            )
            .first()
        )
        my_count = my_stats.count if my_stats else 0

        pos = (
            User.objects.filter(is_active=True)
            .annotate(
                count=Count(
                    "asistencias",
                    filter=Q(
                        asistencias__status="completada",
                        asistencias__evento__ubicacion__comarca=comarca,
                    ),
                )
            )
            .filter(count__gt=my_count)
            .count()
            + 1
        )

        avatar_url = None
        if request.user.avatar:
            avatar_url = request.build_absolute_uri(request.user.avatar.url)

        user_rank_info = {
            "posicion": pos,
            "user_id": user_id,
            "username": request.user.username or request.user.email.split("@")[0],
            "avatar": avatar_url,
            "puntuacion": my_count,
            "es_usuario_actual": True,
        }

        return paginator.get_paginated_response(
            {"ranking": ranking_data, "user_ranking": user_rank_info, "comarca": comarca}
        )


class CategoriaRankingView(APIView):
    """
    GET /api/rankings/categoria/?categoria=Musica&page=1
    Devuelve el ranking de usuarios para una categoría específica, paginado de 10 en 10.
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        categoria_id = request.query_params.get("categoria_id")
        categoria_nombre = request.query_params.get("categoria")

        if not categoria_id and not categoria_nombre:
            return Response(
                {"error": "Se requiere el parámetro 'categoria_id' o 'categoria'"}, status=400
            )

        filter_q = Q(asistencias__status="completada")
        if categoria_id:
            filter_q &= Q(asistencias__evento__categorias__id=categoria_id)
        else:
            filter_q &= Q(asistencias__evento__categorias__nombre=categoria_nombre)

        users_qs = (
            User.objects.filter(is_active=True)
            .annotate(asistencias_count=Count("asistencias", filter=filter_q))
            .order_by("-asistencias_count", "username")
        )

        paginator = RankingPagination()
        paginated_users = paginator.paginate_queryset(users_qs, request)

        ranking_data = []
        user_id = request.user.id

        page_num = int(request.query_params.get("page", 1))
        offset = (page_num - 1) * paginator.page_size

        for i, user in enumerate(paginated_users):
            pos = offset + i + 1
            is_me = user.id == user_id

            avatar_url = None
            if user.avatar:
                avatar_url = request.build_absolute_uri(user.avatar.url)

            data = {
                "posicion": pos,
                "user_id": user.id,
                "username": user.username or user.email.split("@")[0],
                "avatar": avatar_url,
                "puntuacion": user.asistencias_count,
                "es_usuario_actual": is_me,
            }
            ranking_data.append(data)

        # Posición del usuario actual en esta categoría
        my_stats = (
            User.objects.filter(id=user_id)
            .annotate(count=Count("asistencias", filter=filter_q))
            .first()
        )
        my_count = my_stats.count if my_stats else 0

        pos = (
            User.objects.filter(is_active=True)
            .annotate(count=Count("asistencias", filter=filter_q))
            .filter(count__gt=my_count)
            .count()
            + 1
        )

        avatar_url = None
        if request.user.avatar:
            avatar_url = request.build_absolute_uri(request.user.avatar.url)

        user_rank_info = {
            "posicion": pos,
            "user_id": user_id,
            "username": request.user.username or request.user.email.split("@")[0],
            "avatar": avatar_url,
            "puntuacion": my_count,
            "es_usuario_actual": True,
        }

        return paginator.get_paginated_response(
            {
                "ranking": ranking_data,
                "user_ranking": user_rank_info,
                "categoria": categoria_nombre or categoria_id,
            }
        )


class RankingOptionsView(APIView):
    """
    GET /api/rankings/options/
    Devuelve las opciones disponibles para filtrar rankings (comarcas y categorías).
    """

    permission_classes = [IsAuthenticated]

    def get(self, request):
        # 1. Comarcas (las mismas 43 que en UserComarcasProgressView)
        COMARCAS_CATALUNYA = [
            "Alt Camp",
            "Alt Empordà",
            "Alt Penedès",
            "Alt Urgell",
            "Alta Ribagorça",
            "Anoia",
            "Bages",
            "Baix Camp",
            "Baix Ebre",
            "Baix Empordà",
            "Baix Llobregat",
            "Baix Penedès",
            "Barcelonès",
            "Berguedà",
            "Cerdanya",
            "Conca de Barberà",
            "Garraf",
            "Garrigues",
            "Garrotxa",
            "Gironès",
            "Lluçanès",
            "Maresme",
            "Moianès",
            "Montsià",
            "Noguera",
            "Osona",
            "Pallars Jussà",
            "Pallars Sobirà",
            "Pla de l'Estany",
            "Pla d'Urgell",
            "Priorat",
            "Ribera d'Ebre",
            "Ripollès",
            "Segarra",
            "Segrià",
            "Selva",
            "Solsonès",
            "Tarragonès",
            "Terra Alta",
            "Urgell",
            "Val d'Aran",
            "Vallès Occidental",
            "Vallès Oriental",
        ]

        # 2. Categorías (desde la base de datos)
        categorias = Categoria.objects.filter(activa=True).values("id", "nombre")

        return Response(
            {
                "comarcas": sorted(COMARCAS_CATALUNYA),
                "categorias": list(categorias),
            }
        )
