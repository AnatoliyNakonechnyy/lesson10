FROM python:3.12-slim AS builder

WORKDIR /app

RUN apt-get update && apt-get install -y gcc libpq-dev && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .

RUN pip install --no-cache-dir --user -r requirements.txt


FROM python:3.12-slim AS runner

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH=/root/.local/bin:$PATH

WORKDIR /app

# Додано gettext, щоб команда makemessages працювала всередині контейнера
RUN apt-get update && apt-get install -y libpq-dev gettext && rm -rf /var/lib/apt/lists/*

COPY --from=builder /root/.local /root/.local
COPY . .

# Збираємо статичні файли для WhiteNoise під час білду образу
RUN SECRET_KEY=build-only-key \
    DATABASE_URL=postgres://user:pass@localhost:5432/db \
    REDIS_URL=redis://localhost:6379/1 \
    python manage.py collectstatic --noinput --settings=config.settings.production

RUN chmod +x /app/docker-entrypoint.sh

EXPOSE 8000

ENTRYPOINT ["/app/docker-entrypoint.sh"]
CMD ["sh", "-c", "gunicorn config.wsgi:application --bind 0.0.0.0:${PORT:-8000} --workers 3 --timeout 120"]
