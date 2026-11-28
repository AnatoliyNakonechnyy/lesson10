import csv
import os
from datetime import datetime
from celery import shared_task
from django.conf import settings
from django.core.mail import send_mail
from django.core.management import call_command
from my_app.models import Order


@shared_task
def send_order_confirmation_email_task(order_id):
    """Асинхронна відправка листа підтвердження замовлення."""
    try:
        order = Order.objects.prefetch_related("items__book").get(id=order_id)
    except Order.DoesNotExist:
        return f"Order #{order_id} not found"

    subject = f"BookStore — Order #{order.id} Confirmed!"
    message = (
        f"Dear {order.first_name},\n\n"
        f"Thank you for your purchase! Your payment for order #{order.id} was successfully processed.\n\n"
        f"Order Details:\n"
        f"-------------------------\n"
    )
    for item in order.items.all():
        message += f"- {item.book.title} ({item.quantity}x) — {item.price} грн\n"
    message += (
        f"-------------------------\n"
        f"Total Cost: {order.get_total_cost()} грн\n\n"
        f"Delivery Address: {order.city}, {order.address}\n\n"
        f"Best regards,\nBookStore Team 📚"
    )

    send_mail(
        subject=subject,
        message=message,
        from_email=settings.DEFAULT_FROM_EMAIL,
        recipient_list=[order.email],
        fail_silently=False,
    )
    return f"Confirmation email sent for Order #{order.id}"


@shared_task
def generate_sales_report():
    """Періодична генерація CSV-звіту про замовлення."""
    reports_dir = os.path.join(settings.MEDIA_ROOT, "reports")
    os.makedirs(reports_dir, exist_ok=True)

    filename = f"sales_report_{datetime.now().strftime('%Y%m%d_%H%M')}.csv"
    filepath = os.path.join(reports_dir, filename)

    orders = Order.objects.all()
    with open(filepath, mode="w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file)
        writer.writerow(
            ["Order ID", "Customer", "Email", "Status", "Total Cost", "Created At"]
        )
        for order in orders:
            writer.writerow(
                [
                    order.id,
                    f"{order.first_name} {order.last_name}",
                    order.email,
                    order.status,
                    order.get_total_cost(),
                    getattr(order, "created_at", ""),
                ]
            )

    return f"Report generated: {filepath}"


@shared_task
def cleanup_expired_sessions():
    """Періодичне очищення прострочених сесій."""
    call_command("clearsessions")
    return "Expired sessions cleared"
