from django.core.cache import cache
from django.db import connections
from django.db.utils import OperationalError
from django.http import JsonResponse


def health_check(request):
    """Перевірка стану вебсервера, PostgreSQL та Redis."""
    status = {"status": "ok", "database": "ok", "redis": "ok"}
    http_status = 200

    try:
        connections["default"].cursor()
    except OperationalError:
        status["database"] = "unavailable"
        status["status"] = "error"
        http_status = 503

    try:
        cache.set("health_check", "1", timeout=5)
        if cache.get("health_check") != "1":
            raise ValueError("Cache mismatch")
    except Exception:
        status["redis"] = "unavailable"
        status["status"] = "error"
        http_status = 503

    return JsonResponse(status, status=http_status)
