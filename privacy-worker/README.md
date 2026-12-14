# CivicSense Privacy Face-Blurring Worker

Headless Python OpenCV service that polls `/api/privacy/pending_images.php` (atomic `SKIP LOCKED` claim), detects frontal and profile faces using OpenCV Haar cascades, applies strong Gaussian blur, and uploads sanitized copies to `/api/privacy/upload_blurred.php`.

## Run via Docker Compose (Recommended)

Ensure `PRIVACY_WORKER_API_KEY` is set to a strong secret in the root `.env`, then start the stack with the `privacy` profile:

```bash
docker compose --profile privacy up -d --build
```

## Run Standalone (Local Python 3.10+)

```bash
cd privacy-worker
pip install -r requirements.txt
export CIVICSENSE_API_URL=http://localhost:8080
export PRIVACY_WORKER_API_KEY=your_strong_worker_key
python worker.py
```
