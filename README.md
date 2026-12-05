# Lesson 10 — Bookstore (Production-Ready Django)

[![Django CI/CD Pipeline](https://github.com/AnatoliyNakonechnyy/lesson10/actions/workflows/django.yml/badge.svg?branch=master)](https://github.com/AnatoliyNakonechnyy/lesson10/actions/workflows/django.yml)
[![codecov](https://codecov.io/gh/AnatoliyNakonechnyy/lesson10/branch/master/graph/badge.svg)](https://codecov.io/gh/AnatoliyNakonechnyy/lesson10)
[![Docker Hub](https://img.shields.io/docker/v/anatoliynakonechnyy/lesson10-bookstore?label=Docker%20Hub&logo=docker)](https://hub.https://docker.com)

## Live Demo (Render Cloud)

Застосунок задеплоєно в хмарне середовище **Render.com** з використанням керованих **PostgreSQL** та **Redis**:

- **Головна сторінка (UK / EN):** [https://lesson10-4p7t.onrender.com/uk/](https://lesson10-4p7t.onrender.com/uk/) | [https://lesson10-4p7t.onrender.com/en/](https://lesson10-4p7t.onrender.com/en/)
- **Health Check Endpoint:** [https://lesson10-4p7t.onrender.com/health/](https://lesson10-4p7t.onrender.com/health/)
- **Swagger API Documentation:** [https://lesson10-4p7t.onrender.com/api/docs/](https://lesson10-4p7t.onrender.com/api/docs/)
- **Адмін-панель Django:** [https://lesson10-4p7t.onrender.com/uk/admin/](https://lesson10-4p7t.onrender.com/uk/admin/)
- **Docker Hub образ:** `anatoliynakonechnyy/lesson10-bookstore:latest`

---

## CI/CD & Cloud Deployment

- **GitHub Actions (`.github/workflows/django.yml`):** автоматичний лінтинг (`black`, `flake8`), запуск тестів (`pytest` із покриттям коду `78%` у зв'язці з PostgreSQL та Redis) та збірка/пуш Docker-образу до Docker Hub при пуші в гілку `master`.
- **Модульні налаштування (`config/settings/`):** розділено на `base.py`, `development.py` та `production.py` (`DEBUG=False`, HSTS, SSL security headers, змінні середовища).
- **Статика та WSGI:** роздача статичних файлів через **WhiteNoise**, вебсервер **Gunicorn**, ендпоінт моніторингу `/health/`.

---

## Production Infrastructure & Optimization

У проєкті реалізовано повний стек для роботи в production-середовищі з використанням Docker:

1. **Redis Caching & Cache Invalidation:**
   - **View Cache:** кешування головної сторінки (`HomePageView`) за допомогою `@cache_page`.
   - **Template Fragment Cache:** кешування інформаційних карток книг у каталозі (`book_list.html`) через тег `{% cache %}` з ізоляцією форм та CSRF-токенів.
   - **Low-Level Cache:** кешування об'єктів книг на сторінці деталей (`AsyncBookDetailView`) через `cache.get` / `cache.set`.
   - **Signals Invalidation:** автоматичне очищення кешу конкретної книги та її фрагмента шаблону при оновленні або видаленні (`post_save`, `post_delete` у `my_app/signals.py`).

2. **Celery & Celery Beat (Асинхронні та періодичні завдання):**
   - Інтегровано Celery з брокером **Redis** (`my_app/tasks.py`).
   - Асинхронна відправка email-підтвердження після оплати замовлення (через `transaction.on_commit`).
   - Періодичні завдання у **Celery Beat**: щоденна генерація CSV-звітів про замовлення (`media/reports/`) та автоматичне очищення прострочених сесій (`clearsessions`).

3. **NGINX, Gunicorn & Sentry:**
   - Замінено `runserver` на **Gunicorn** (3 воркери).
   - Налаштовано **NGINX** як reverse proxy (порт `8080`) із прямою роздачею `/static/` та `/media/`.
   - Підключено **Sentry SDK** для моніторингу помилок та продуктивності в реальному часі.

## Запуск проєкту в Docker

1. Створіть файл `.env` на основі змінних оточення (`DB_*`, `REDIS_URL`, `STRIPE_*`, `SENTRY_DSN`).
2. Зберіть та запустіть усі контейнери (`web`, `db`, `redis`, `celery`, `celery-beat`, `nginx`, `stripe-cli`):
   ```bash
   docker-compose up --build -d
   ```
3. Застосунок доступний за адресою: `http://localhost:8080/uk/` (адмін-панель: `http://localhost:8080/uk/admin/`).

---

## AI Usage

Цей проєкт було оптимізовано та протестовано за допомогою AI (Штучного Інтелекту) відповідно до інженерних практик.

### Що було зроблено:

1. **Code Review:** Проведено аудит 3 складних асинхронних views. Виправлено логічну помилку зрізів QuerySet пагінації та замінено `sync_to_async` обгортки на чисті асинхронні методи Django ORM (`acount`, `aget`, `adelete`).
2. **Документація:** Додано стандартизовані docstrings (PEP 257) для всіх класів відображень.
3. **Генерація тестів:** Створено набір асинхронних та синхронних тестів для моделей із покриттям коду > 60% (поточне покриття — **78%**).
4. **Production & CI/CD Setup:** Налаштовано багаторівневе кешування Redis, інвалідацію через сигнали, фонові черги Celery/Beat, поділ налаштувань (`base`/`development`/`production`), WhiteNoise, `/health/`, GitHub Actions CI/CD, Docker Hub та деплой на Render.

_Повний список промптів та детальний звіт рев'ю збережено у файлах `AI_PROMPTS.md` та `AI_REVIEW.md` відповідно._
