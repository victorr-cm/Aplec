import json
import logging
import os

import firebase_admin
from firebase_admin import credentials

logger = logging.getLogger(__name__)

_firebase_app = None


def initialize_firebase():
    global _firebase_app
    if _firebase_app is not None:
        return _firebase_app

    try:
        # 1. Intentar cargar desde variable de entorno con el JSON directo
        creds_json = os.environ.get("FIREBASE_CREDENTIALS_JSON")
        if creds_json:
            creds_dict = json.loads(creds_json)
            cred = credentials.Certificate(creds_dict)
        else:
            # 2. Intentar cargar desde ruta de archivo definida en entorno
            creds_path = os.environ.get("FIREBASE_CREDENTIALS_PATH")
            if creds_path and os.path.exists(creds_path):
                cred = credentials.Certificate(creds_path)
            else:
                logger.warning("Firebase credentials not found. Push notifications will fail.")
                return None

        _firebase_app = firebase_admin.initialize_app(cred)
        return _firebase_app
    except Exception as e:
        logger.error(f"Error initializing Firebase: {e}")
        return None
