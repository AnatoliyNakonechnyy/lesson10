#!/bin/bash
set -e

echo "Очікування запуску PostgreSQL..."
python -c "
import os
import socket
import time
from urllib.parse import urlparse

db_url = os.environ.get('DATABASE_URL')
if db_url:
    parsed = urlparse(db_url)
    host = parsed.hostname
    port = parsed.port or 5432
else:
    host = os.environ.get('DB_HOST', 'db')
    port = int(os.environ.get('DB_PORT', 5432))

if host:
    while True:
        try:
            with socket.create_connection((host, port), timeout=2):
                break
        except OSError:
            time.sleep(0.5)
"
echo "PostgreSQL запущено!"

echo "Застосування міграцій бази даних..."
python manage.py migrate --noinput

echo "Створення суперкористувача (якщо задано змінні)..."
python manage.py createsuperuser --noinput || true

echo "Збір статичних файлів..."
python manage.py collectstatic --noinput

exec "$@"
