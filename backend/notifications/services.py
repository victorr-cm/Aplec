import logging

from firebase_admin import messaging

from .firebase_setup import initialize_firebase
from .models import FCMDevice, Notification

logger = logging.getLogger(__name__)


def send_push_notification(user, title, body, data=None, n_type="recordatorio", event=None):
    """
    Envía una notificación push a todos los dispositivos activos de un usuario.
    También registra la notificación en la base de datos interna si no está silenciada.
    """
    # 1. Obtener preferencias del usuario
    from .models import UserNotificationSetting

    settings_obj, _ = UserNotificationSetting.objects.get_or_create(user=user)
    # Si la preferencia para este tipo está desactivada, bloqueamos el envío (y el registro)
    if not getattr(settings_obj, n_type, True):
        logger.info(f"Notification type {n_type} is muted for user {user.email}")
        return

    # 2. Registrar en la base de datos interna
    Notification.objects.create(
        user=user,
        type=n_type,
        message=f"{title}: {body}",
        event=event,
    )

    # 3. Obtener tokens de dispositivos
    devices = FCMDevice.objects.filter(user=user, active=True)
    if not devices.exists():
        logger.info(f"No active devices found for user {user.email}")
        return

    tokens = [d.registration_id for d in devices]

    # 3. Inicializar Firebase si no lo está
    app = initialize_firebase()
    if not app:
        logger.error("Could not send push: Firebase not initialized")
        return

    # 4. Construir y enviar mensaje
    try:
        fcm_data = data or {}
        if event:
            fcm_data["event_id"] = str(event.id)

        message = messaging.MulticastMessage(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data=fcm_data,
            tokens=tokens,
        )
        response = messaging.send_each_for_multicast(message)
        logger.info(f"Successfully sent {response.success_count} messages to user {user.email}")

        # Manejar tokens inválidos
        if response.failure_count > 0:
            for idx, resp in enumerate(response.responses):
                if not resp.success:
                    # Si el error indica que el token ya no es válido, lo desactivamos
                    # Note: response.responses match the order of tokens list
                    token_fallido = tokens[idx]
                    FCMDevice.objects.filter(registration_id=token_fallido).update(active=False)

    except Exception as e:
        logger.error(f"Error sending push notification: {e}")
