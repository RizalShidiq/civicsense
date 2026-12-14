"""
CivicSense Privacy Worker — Vercel Python Service Entrypoint (WSGI `app:app`)

Provides a stateless HTTP interface for running face-blurring batches on Vercel
Services using the injected `WEB_URL` service binding.
"""

from __future__ import annotations

import hmac
import json
import logging
import os
from typing import Any, Callable, Iterable

from worker import PrivacyWorker

logger = logging.getLogger("civicsense.privacy_worker.http")


def _json_response(
    start_response: Callable[..., Any],
    status: str,
    payload: dict[str, Any],
) -> list[bytes]:
    body = json.dumps(payload).encode("utf-8")
    start_response(
        status,
        [
            ("Content-Type", "application/json; charset=utf-8"),
            ("Content-Length", str(len(body))),
            ("X-Content-Type-Options", "nosniff"),
        ],
    )
    return [body]


def _is_authorized(environ: dict[str, Any]) -> bool:
    expected_worker_key = os.getenv("PRIVACY_WORKER_API_KEY", "").strip()
    provided_worker_key = str(environ.get("HTTP_X_WORKER_KEY", "")).strip()
    if (
        expected_worker_key
        and not expected_worker_key.startswith("replace-with")
        and provided_worker_key
        and hmac.compare_digest(expected_worker_key, provided_worker_key)
    ):
        return True

    cron_secret = os.getenv("CRON_SECRET", "").strip()
    auth_header = str(environ.get("HTTP_AUTHORIZATION", "")).strip()
    if cron_secret and auth_header.startswith("Bearer "):
        token = auth_header[7:].strip()
        if token and hmac.compare_digest(cron_secret, token):
            return True

    return False


def app(environ: dict[str, Any], start_response: Callable[..., Any]) -> Iterable[bytes]:
    path = str(environ.get("PATH_INFO", "/")).rstrip("/") or "/"
    method = str(environ.get("REQUEST_METHOD", "GET")).upper()

    if path == "/health" and method == "GET":
        return _json_response(
            start_response,
            "200 OK",
            {
                "success": True,
                "service": "civicsense-privacy-worker",
                "web_binding_configured": bool(
                    (os.getenv("WEB_URL") or os.getenv("CIVICSENSE_API_URL") or "").strip()
                ),
            },
        )

    if path in ("/", "/run") and method in ("GET", "POST"):
        if not _is_authorized(environ):
            return _json_response(
                start_response,
                "401 Unauthorized",
                {"success": False, "message": "Unauthorized worker trigger."},
            )

        try:
            # Resolve WEB_URL service binding at request runtime
            worker = PrivacyWorker()
            processed = worker.process_batch()
            return _json_response(
                start_response,
                "200 OK",
                {
                    "success": True,
                    "processed": processed,
                    "message": f"Processed {processed} pending image(s).",
                },
            )
        except RuntimeError as exc:
            logger.error("Worker configuration error: %s", exc)
            return _json_response(
                start_response,
                "503 Service Unavailable",
                {"success": False, "message": "Privacy worker is not configured."},
            )
        except Exception as exc:
            logger.exception("Batch processing failed: %s", exc)
            return _json_response(
                start_response,
                "500 Internal Server Error",
                {"success": False, "message": "Failed to process pending images."},
            )

    return _json_response(
        start_response,
        "404 Not Found",
        {"success": False, "message": "Endpoint not found."},
    )
