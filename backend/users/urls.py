from rest_framework_simplejwt.views import TokenRefreshView

from django.urls import path

from gamification.views import (
    CategoriaRankingView,
    ComarcaRankingView,
    GlobalRankingView,
    RankingOptionsView,
    UserBadgeProgressView,
    UserComarcasProgressView,
)

from .views import (
    AvatarUploadView,
    ChangePasswordView,
    CheckUsernameView,
    DeleteAccountView,
    GoogleAuthView,
    LoginView,
    LogoutView,
    PasswordResetConfirmView,
    PasswordResetRequestView,
    ProfileView,
    RegisterView,
    UserGustosView,
    UserLocationUpdateView,
)

auth_urlpatterns = [
    path("auth/register/", RegisterView.as_view(), name="register"),
    path("auth/login/", LoginView.as_view(), name="login"),
    path("auth/logout/", LogoutView.as_view(), name="logout"),
    path("auth/google/", GoogleAuthView.as_view(), name="google-auth"),
    path(
        "auth/check-username/",
        CheckUsernameView.as_view(),
        name="check-username",
    ),
    path(
        "auth/password-reset/",
        PasswordResetRequestView.as_view(),
        name="password-reset",
    ),
    path(
        "auth/password-reset/confirm/",
        PasswordResetConfirmView.as_view(),
        name="password-reset-confirm",
    ),
    path(
        "auth/token/refresh/",
        TokenRefreshView.as_view(),
        name="token-refresh",
    ),
]

perfil_urlpatterns = [
    path("perfil/me/", ProfileView.as_view(), name="profile"),
    path(
        "perfil/me/avatar/",
        AvatarUploadView.as_view(),
        name="avatar-upload",
    ),
    path(
        "perfil/me/change-password/",
        ChangePasswordView.as_view(),
        name="change-password",
    ),
    path(
        "perfil/me/delete/",
        DeleteAccountView.as_view(),
        name="delete-account",
    ),
    path("perfil/me/gustos/", UserGustosView.as_view(), name="user-gustos"),
    path("perfil/me/location/", UserLocationUpdateView.as_view(), name="user-location-update"),
]

usuarios_urlpatterns = [
    path("usuarios/me/insignias/", UserBadgeProgressView.as_view(), name="user-badges-progress"),
    path(
        "usuarios/me/comarcas/", UserComarcasProgressView.as_view(), name="user-comarcas-progress"
    ),
]

ranking_urlpatterns = [
    path("rankings/global/", GlobalRankingView.as_view(), name="ranking-global"),
    path("rankings/comarca/", ComarcaRankingView.as_view(), name="ranking-comarca"),
    path("rankings/categoria/", CategoriaRankingView.as_view(), name="ranking-categoria"),
    path("rankings/options/", RankingOptionsView.as_view(), name="ranking-options"),
]

urlpatterns = auth_urlpatterns + perfil_urlpatterns + usuarios_urlpatterns + ranking_urlpatterns
