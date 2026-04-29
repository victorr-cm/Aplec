from django.urls import path

from .views import EventFeedView, SwipeEventCreateView

urlpatterns = [
    path("eventos/feed/", EventFeedView.as_view(), name="event-feed"),
    path("swipes/", SwipeEventCreateView.as_view(), name="swipe-create"),
]
