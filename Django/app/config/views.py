import os

from django.db import Error, connection
from django.http import HttpResponse, JsonResponse
from django.utils.html import format_html
from django.views.decorators.http import require_safe


@require_safe
def home(request):
    return HttpResponse(
        format_html(
            "<h1>Django · Final Project</h1>"
            "<p>Version: {}</p>"
            '<a href="/admin/">Django administration</a>',
            os.getenv("APP_VERSION", "local"),
        )
    )


@require_safe
def live(request):
    return JsonResponse({"status": "ok"})


@require_safe
def ready(request):
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
    except Error:
        return JsonResponse(
            {"status": "unavailable"},
            status=503,
        )

    return JsonResponse({"status": "ready"})
