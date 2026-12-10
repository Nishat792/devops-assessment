
import os
import time
import logging
import sys
from pythonjsonlogger.json import JsonFormatter
from fastapi import FastAPI, Request
from fastapi.responses import Response

from prometheus_client import (
    Counter,
    Histogram,
    generate_latest,
    CONTENT_TYPE_LATEST
)

# ==================================
# 1. Environment Configuration
# ==================================

APP_NAME = os.getenv("APP_NAME", "DevOps Assessment API")
APP_VERSION = os.getenv("APP_VERSION", "1.0.0")
ENVIRONMENT = os.getenv("ENVIRONMENT", "development")

PORT = int(os.getenv("PORT", "8080"))
LOG_LEVEL = os.getenv("LOG_LEVEL", "info").lower()


# Configure JSON logging
logger = logging.getLogger("devops_app")
logger.setLevel(logging.INFO)

handler = logging.StreamHandler(sys.stdout)

formatter = JsonFormatter(
    "%(asctime)s %(levelname)s %(name)s %(message)s"
)

handler.setFormatter(formatter)

logger.addHandler(handler)
logger.propagate = False

# ==================================
# 2. FastAPI Application
# ==================================

app = FastAPI(
    title=APP_NAME,
    description="A simple web service for DevOps Engineer Assessment",
    version=APP_VERSION
)


@app.on_event("shutdown")
async def shutdown_event():
    logger.info(
        "Application is shutting down",
        extra={
            "application": APP_NAME,
            "environment": ENVIRONMENT
        }
    )

# ==================================
# 3. Prometheus Metrics
# ==================================

REQUEST_COUNT = Counter(
    "app_requests_total",
    "Total number of HTTP requests",
    ["method", "status"]
)

ERROR_COUNT = Counter(
    "app_errors_total",
    "Total number of HTTP errors",
    ["method", "status"]
)

REQUEST_LATENCY = Histogram(
    "app_request_latency_seconds",
    "HTTP request latency in seconds",
    ["method"]
)


# ==================================
# 4. Request Monitoring Middleware
# ==================================


@app.middleware("http")
async def monitor_requests(request: Request, call_next):
    start_time = time.time()

    try:
        response = await call_next(request)
        status = response.status_code

    except Exception:
        status = 500

        if request.url.path != "/metrics":
            REQUEST_COUNT.labels(
                method=request.method,
                status=str(status)
            ).inc()

            ERROR_COUNT.labels(
                method=request.method,
                status=str(status)
            ).inc()

            REQUEST_LATENCY.labels(
                method=request.method
            ).observe(time.time() - start_time)

            logger.exception(
                "Request failed",
                extra={
                    "method": request.method,
                    "path": request.url.path,
                    "status_code": status,
                    "environment": ENVIRONMENT
                }
            )

        raise

    duration = time.time() - start_time

    if request.url.path != "/metrics":
        REQUEST_COUNT.labels(
            method=request.method,
            status=str(status)
        ).inc()

        if status >= 400:
            ERROR_COUNT.labels(
                method=request.method,
                status=str(status)
            ).inc()

        REQUEST_LATENCY.labels(
            method=request.method
        ).observe(duration)

        logger.info(
            "Request completed",
            extra={
                "method": request.method,
                "path": request.url.path,
                "status_code": status,
                "duration_seconds": round(duration, 4),
                "environment": ENVIRONMENT
            }
        )

    return response




# =================================
# 5. Application Endpoints
# ==================================

@app.get("/")
def home():
    return {
        "message": "Hello from DevOps Task!",
        "status": "running",
        "application": APP_NAME,
        "version": APP_VERSION,
        "environment": ENVIRONMENT
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy"
    }


@app.get("/metrics")
def metrics():
    return Response(
        content=generate_latest(),
        media_type=CONTENT_TYPE_LATEST
    )

