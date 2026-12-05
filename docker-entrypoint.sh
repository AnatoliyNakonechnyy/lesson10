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

echo "Завантаження тестових книг (якщо база порожня)..."
python -c "
import json, os, django
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings.production')
django.setup()
from django.core.management import call_command
from my_app.models import Book

if Book.objects.count() == 0 and os.path.exists('datadump_utf8.json'):
    with open('datadump_utf8.json', encoding='utf-8') as f:
        data = json.load(f)
    catalog_data = [item for item in data if item.get('model') in ('my_app.category', 'my_app.book')]
    with open('/tmp/books_seed.json', 'w', encoding='utf-8') as f:
        json.dump(catalog_data, f, ensure_ascii=False)
    call_command('loaddata', '/tmp/books_seed.json')
    print(f'Успішно завантажено книг: {Book.objects.count()}')
" || true

echo "Збір статичних файлів..."
python manage.py collectstatic --noinput

exec "$@"
