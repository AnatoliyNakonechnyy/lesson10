from django.db.models.signals import post_save, post_delete
from django.dispatch import receiver
from django.core.cache import cache
from django.core.cache.utils import make_template_fragment_key
from my_app.models import Book


@receiver([post_save, post_delete], sender=Book)
def invalidate_book_cache(sender, instance, **kwargs):
    # 1. Видаляємо low-level кеш детальної сторінки книги
    cache.delete(f"book_detail_{instance.pk}")

    # 2. Видаляємо template fragment кеш картки книги в каталозі
    fragment_key = make_template_fragment_key("book_card_info", [instance.pk])
    cache.delete(fragment_key)
