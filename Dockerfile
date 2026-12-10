
# Stage 1: Builder
FROM python:3.12-slim-bookworm AS builder

WORKDIR /build

RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt


# Stage 2: Production
FROM python:3.12-slim-bookworm AS production

LABEL org.opencontainers.image.title="DevOps Assessment API" \
      org.opencontainers.image.description="FastAPI service for DevOps Engineer Assessment" \
      org.opencontainers.image.version="1.0.0"

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    APP_NAME="DevOps Assessment API" \
    APP_VERSION="1.0.0" \
    ENVIRONMENT="production" \
    PORT=8080 \
    LOG_LEVEL="info"

WORKDIR /app

# Copy installed dependencies from builder
COPY --from=builder /opt/venv /opt/venv

# Copy application source
COPY app/ ./app/

# Create non-root user
RUN useradd --system --uid 10001 --no-create-home appuser \
    && chown -R appuser:appuser /app

USER appuser

EXPOSE 8080

# Container health check
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8080/health', timeout=3)" || exit 1

CMD ["sh", "-c", "uvicorn app.main:app --host 0.0.0.0 --port \"$PORT\" --log-level \"$LOG_LEVEL\""]
