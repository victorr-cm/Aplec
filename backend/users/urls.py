from rest_framework_simplejwt.views import TokenRefreshView

from django.urls import path

from .views import (
    AvatarUploadView,
    ChangePasswordView,
    DeleteAccountView,
    LoginView,
    LogoutView,
    ProfileView,
    RegisterView,
    UserGustosView,
)

auth_urlpatterns = [
    path("auth/register/", RegisterView.as_view(), name="register"),
    path("auth/login/", LoginView.as_view(), name="login"),
    path("auth/logout/", LogoutView.as_view(), name="logout"),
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
]

urlpatterns = auth_urlpatterns + perfil_urlpatterns
