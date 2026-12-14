#!/usr/bin/env python3
"""
CivicSense Privacy Face-Blurring Worker (OpenCV)

Polls GET /api/privacy/pending_images.php (SKIP LOCKED queue),
detects frontal & profile faces using OpenCV Haar cascades,
applies strong Gaussian anonymization blur, and uploads the sanitized
image back to POST /api/privacy/upload_blurred.php.
"""

from __future__ import annotations

import logging
import os
import signal
import sys
import time
from typing import Any
from urllib.parse import urljoin

import cv2
import numpy as np
import requests

logging.basicConfig(
    level=os.getenv("LOG_LEVEL", "INFO").upper(),
    format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
)
logger = logging.getLogger("civicsense.privacy_worker")


def _get_env_int(name: str, default: int, minimum: int, maximum: int) -> int:
    try:
        val = int(os.getenv(name, str(default)))
    except ValueError:
        val = default
    return max(minimum, min(maximum, val))


class PrivacyWorker:
    def __init__(self) -> None:
        # Prefer Vercel's injected service binding (WEB_URL), falling back to Docker/local env
        raw_base = (
            os.getenv("WEB_URL")
            or os.getenv("CIVICSENSE_API_URL")
            or "http://web"
        ).strip()
        self.api_base = raw_base.rstrip("/")
        self.worker_key = os.getenv("PRIVACY_WORKER_API_KEY", "").strip()
        self.poll_interval = _get_env_int("POLL_INTERVAL_SECONDS", 5, 2, 300)
        self.batch_limit = _get_env_int("BATCH_LIMIT", 10, 1, 50)
        self.max_image_bytes = _get_env_int("MAX_IMAGE_BYTES", 25 * 1024 * 1024, 1024, 50 * 1024 * 1024)
        kernel = _get_env_int("BLUR_KERNEL_SIZE", 51, 15, 151)
        self.blur_kernel = kernel if kernel % 2 == 1 else kernel + 1
        self.running = True

        if not self.worker_key or self.worker_key.startswith("replace-with"):
            raise RuntimeError(
                "PRIVACY_WORKER_API_KEY is missing or still set to a placeholder. "
                "Set a strong key in environment variables before running the privacy worker."
            )

        self.session = requests.Session()
        self.session.headers.update({"X-Worker-Key": self.worker_key})

        frontal_path = os.path.join(cv2.data.haarcascades, "haarcascade_frontalface_default.xml")
        profile_path = os.path.join(cv2.data.haarcascades, "haarcascade_profileface.xml")
        self.frontal_cascade = cv2.CascadeClassifier(frontal_path)
        self.profile_cascade = cv2.CascadeClassifier(profile_path)
        if self.frontal_cascade.empty():
            raise RuntimeError(f"Failed to load OpenCV frontal face cascade: {frontal_path}")

    def stop(self, *_args: Any) -> None:
        logger.info("Shutdown signal received; finishing current cycle.")
        self.running = False

    def _build_url(self, relative_path: str) -> str:
        return urljoin(f"{self.api_base}/", relative_path.lstrip("/"))

    def _safe_media_url(self, media_path: str) -> str:
        clean = media_path.lstrip("/")
        if not clean or ".." in clean.split("/") or not clean.startswith("uploads/"):
            raise ValueError(f"Unsafe media_path rejected: {media_path!r}")
        return self._build_url(clean)

    def _download_image(self, media_path: str) -> np.ndarray:
        url = self._safe_media_url(media_path)
        with self.session.get(url, timeout=25, stream=True, allow_redirects=False) as resp:
            resp.raise_for_status()
            chunks: list[bytes] = []
            total = 0
            for chunk in resp.iter_content(chunk_size=65536):
                if not chunk:
                    continue
                total += len(chunk)
                if total > self.max_image_bytes:
                    raise ValueError("Image exceeds MAX_IMAGE_BYTES limit")
                chunks.append(chunk)

        raw = b"".join(chunks)
        arr = np.frombuffer(raw, dtype=np.uint8)
        image = cv2.imdecode(arr, cv2.IMREAD_COLOR)
        if image is None:
            raise ValueError("OpenCV failed to decode image bytes")
        return image

    def _detect_and_blur_faces(self, image: np.ndarray) -> tuple[np.ndarray, int]:
        gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)
        gray = cv2.equalizeHist(gray)

        boxes: list[tuple[int, int, int, int]] = []
        frontal = self.frontal_cascade.detectMultiScale(
            gray, scaleFactor=1.1, minNeighbors=5, minSize=(30, 30)
        )
        for x, y, w, h in frontal:
            boxes.append((int(x), int(y), int(w), int(h)))

        if not self.profile_cascade.empty():
            profile = self.profile_cascade.detectMultiScale(
                gray, scaleFactor=1.1, minNeighbors=5, minSize=(30, 30)
            )
            for x, y, w, h in profile:
                boxes.append((int(x), int(y), int(w), int(h)))

        if not boxes:
            return image, 0

        height, width = image.shape[:2]
        output = image.copy()
        for x, y, w, h in boxes:
            pad_x = int(w * 0.15)
            pad_y = int(h * 0.15)
            x1 = max(0, x - pad_x)
            y1 = max(0, y - pad_y)
            x2 = min(width, x + w + pad_x)
            y2 = min(height, y + h + pad_y)
            roi = output[y1:y2, x1:x2]
            if roi.size > 0:
                output[y1:y2, x1:x2] = cv2.GaussianBlur(
                    roi, (self.blur_kernel, self.blur_kernel), 0
                )

        return output, len(boxes)

    def _upload_result(
        self,
        record_id: int,
        original_media_path: str,
        blurred_image: np.ndarray | None = None,
        has_faces: bool = False,
        error_message: str | None = None,
    ) -> None:
        endpoint = self._build_url("api/privacy/upload_blurred.php")

        if error_message is not None:
            resp = self.session.post(
                endpoint,
                json={
                    "record_id": record_id,
                    "original_media_path": original_media_path,
                    "error": error_message[:500],
                },
                timeout=20,
            )
            resp.raise_for_status()
            return

        if not has_faces or blurred_image is None:
            resp = self.session.post(
                endpoint,
                json={
                    "record_id": record_id,
                    "original_media_path": original_media_path,
                    "has_faces": False,
                },
                timeout=20,
            )
            resp.raise_for_status()
            return

        ok, encoded = cv2.imencode(".jpg", blurred_image, [int(cv2.IMWRITE_JPEG_QUALITY), 88])
        if not ok:
            raise RuntimeError("Failed to encode blurred JPEG image")

        resp = self.session.post(
            endpoint,
            data={
                "record_id": str(record_id),
                "original_media_path": original_media_path,
                "has_faces": "true",
            },
            files={"processed_image": (f"blurred_{record_id}.jpg", encoded.tobytes(), "image/jpeg")},
            timeout=30,
        )
        resp.raise_for_status()

    def process_batch(self) -> int:
        poll_url = self._build_url("api/privacy/pending_images.php")
        resp = self.session.get(poll_url, params={"limit": self.batch_limit}, timeout=15)
        resp.raise_for_status()
        payload = resp.json()
        images = payload.get("data", {}).get("images", [])
        if not images:
            return 0

        processed = 0
        for item in images:
            if not self.running:
                break
            record_id = int(item["id_laporan"])
            media_path = str(item["media_path"])
            try:
                img = self._download_image(media_path)
                blurred, face_count = self._detect_and_blur_faces(img)
                if face_count > 0:
                    self._upload_result(
                        record_id=record_id,
                        original_media_path=media_path,
                        blurred_image=blurred,
                        has_faces=True,
                    )
                    logger.info("Report #%d: blurred %d detected face region(s).", record_id, face_count)
                else:
                    self._upload_result(
                        record_id=record_id,
                        original_media_path=media_path,
                        has_faces=False,
                    )
                    logger.info("Report #%d: no faces detected.", record_id)
                processed += 1
            except Exception as exc:
                logger.warning("Report #%d processing error: %s", record_id, exc)
                try:
                    self._upload_result(
                        record_id=record_id,
                        original_media_path=media_path,
                        error_message=str(exc),
                    )
                except Exception as report_exc:
                    logger.error("Report #%d failed to report error status: %s", record_id, report_exc)

        return processed

    def run_forever(self) -> None:
        logger.info(
            "CivicSense Privacy Worker started (api=%s, poll=%ss, batch=%d)",
            self.api_base,
            self.poll_interval,
            self.batch_limit,
        )
        backoff = self.poll_interval
        while self.running:
            try:
                count = self.process_batch()
                backoff = self.poll_interval
                if count == 0:
                    time.sleep(self.poll_interval)
            except requests.RequestException as exc:
                logger.warning("Backend unreachable (%s); retrying in %ss", exc, backoff)
                time.sleep(backoff)
                backoff = min(backoff * 2, 60)
            except Exception as exc:
                logger.exception("Unexpected worker error: %s", exc)
                time.sleep(backoff)
                backoff = min(backoff * 2, 60)


def main() -> None:
    try:
        worker = PrivacyWorker()
    except RuntimeError as exc:
        logger.error("%s", exc)
        sys.exit(1)
    signal.signal(signal.SIGINT, worker.stop)
    signal.signal(signal.SIGTERM, worker.stop)
    worker.run_forever()


if __name__ == "__main__":
    main()
