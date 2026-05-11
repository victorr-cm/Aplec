import re

from django.conf import settings


def get_banned_words():
    """
    Obtiene la lista de palabras prohibidas desde settings.
    """
    return getattr(settings, "CHAT_BANNED_WORDS", [])


def contains_banned_words(text):
    """
    Verifica si el texto contiene palabras prohibidas.
    Retorna (bool, list) - (tiene_palabras_prohibidas, lista_de_palabras_encontradas)
    """
    text_lower = text.lower()
    found_words = []
    banned_words = get_banned_words()

    for word in banned_words:
        pattern = r"\b" + re.escape(word) + r"\b"
        if re.search(pattern, text_lower):
            found_words.append(word)

    return len(found_words) > 0, found_words


def sanitize_message(text):
    """
    Censura palabras prohibidas reemplazándolas con asteriscos.
    """
    text_sanitized = text
    banned_words = get_banned_words()

    for word in banned_words:
        pattern = r"\b(" + re.escape(word) + r")\b"
        replacement = "*" * len(word)
        text_sanitized = re.sub(pattern, replacement, text_sanitized, flags=re.IGNORECASE)

    return text_sanitized
