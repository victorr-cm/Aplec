#!/bin/bash
set -e

echo "Esperando a que PostgreSQL esté listo..."
while ! python -c "
import socket, os, sys
s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
try:
    s.connect((os.environ.get('DB_HOST', 'db'), int(os.environ.get('DB_PORT', '5432'))))
    s.close()
    sys.exit(0)
except Exception:
    sys.exit(1)
" 2>/dev/null; do
    echo "PostgreSQL no disponible, reintentando en 1s..."
    sleep 1
done

echo "PostgreSQL listo. Ejecutando migraciones..."
python manage.py migrate --noinput

echo "Arrancando servidor..."
exec "$@"
