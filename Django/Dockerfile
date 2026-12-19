FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PGSSLROOTCERT=/opt/certs/global-bundle.pem

WORKDIR /app

# Create a non-root application user
RUN groupadd --gid 10001 django && \
    useradd --uid 10001 \
    --gid django \
    --create-home \
    --shell /usr/sbin/nologin \
    django

# Download Amazon RDS CA certificates
RUN mkdir -p /opt/certs && \
    python -c "import urllib.request; urllib.request.urlretrieve('https://truststore.pki.rds.amazonaws.com/global/global-bundle.pem', '/opt/certs/global-bundle.pem')" && \
    chmod 644 /opt/certs/global-bundle.pem

# Install Python dependencies
COPY app/requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt

# Copy Django application
COPY app/ .

# Collect static files using temporary build settings
RUN POSTGRES_DB=build \
    POSTGRES_USER=build \
    POSTGRES_PASSWORD=build \
    POSTGRES_HOST=localhost \
    DJANGO_SECRET_KEY=build-only-placeholder \
    DJANGO_DEBUG=false \
    python manage.py collectstatic --noinput

# Run application without root privileges
USER 10001:10001

EXPOSE 8000

CMD ["gunicorn", "config.wsgi:application", \
     "--bind", "0.0.0.0:8000", \
     "--workers", "2", \
     "--threads", "2", \
     "--timeout", "60", \
     "--access-logfile", "-", \
     "--error-logfile", "-"]