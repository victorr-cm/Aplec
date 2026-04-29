import logging

from firebase_admin import messaging

from .firebase_setup import initialize_firebase
from .models import FCMDevice, Notification

logger = logging.getLogger(__name__)


def send_push_notification(user, title, body, data=None):
    """
    Envía una notificación push a todos los dispositivos activos de un usuario.
    También registra la notificación en la base de datos interna.
    """
    # 1. Registrar en la base de datos interna (opcional, pero recomendado según requerimientos)
    Notification.objects.create(
        user=user,
        type="recordatorio",  # Por defecto para este servicio, o pasar por parámetro
        message=f"{title}: {body}",
    )

    # 2. Obtener tokens de dispositivos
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
        message = messaging.MulticastMessage(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data=data or {},
            tokens=tokens,
        )
        response = messaging.send_multicast(message)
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
