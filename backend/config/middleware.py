"""
Middleware para asegurar que todas las respuestas HTTP tengan el charset UTF-8.
Esto es especialmente importante para que clientes como Flutter interpreten
correctamente caracteres especiales (acentos, tildes, etc.) en JSON responses.
"""


class UTF8CharsetMiddleware:
    """
    Agrega 'charset=utf-8' a todas las respuestas Content-Type que lo requieran.
    """

    def __init__(self, get_response):
        self.get_response = get_response

    def __call__(self, request):
        response = self.get_response(request)

        # Si la respuesta tiene un Content-Type JSON o text, asegurar que incluya charset=utf-8
        content_type = response.get("Content-Type", "")

        if content_type:
            # Si no contiene charset, agregarlo
            if "charset" not in content_type:
                if "application/json" in content_type:
                    response["Content-Type"] = f"{content_type}; charset=utf-8"
                elif "text/" in content_type:
                    response["Content-Type"] = f"{content_type}; charset=utf-8"

        return response
