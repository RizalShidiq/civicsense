# CivicSense REST API Reference

Base URL (local Docker): `http://localhost:8080`

## Public & Health Endpoints

### `GET /api/health.php`
Returns service and database health status.

### `GET / POST /api/maintenance.php`
- `GET`: Returns current maintenance mode notice (`is_active`, `maintenance_type`, `message`, `bypass_enabled`, `contact_info`). Never exposes the bypass PIN.
- `POST`: Body `{"pin": "..."}` — verifies developer bypass PIN server-side.

---

## Authentication Endpoints

### `POST /api/auth_register.php`
Registers a new citizen volunteer (`tb_relawan`) and returns a Bearer JWT-style HMAC-SHA256 token.
```json
{
  "nama_relawan": "Jane Citizen",
  "username": "janecitizen",
  "email": "jane@example.com",
  "password": "StrongPassword123!",
  "no_telepon": "+6281200000099"
}
```

### `POST /api/auth_login.php`
Authenticates a volunteer or operator and returns a Bearer token.
```json
{
  "username": "volunteer",
  "password": "password"
}
```

---

## Unified Reporting & Visual AI Sync Endpoints

### `POST /api/visual_analysis.php`
Bridges the CivicSense Flutter Visual AI App directly into `tb_laporan`.
- Optional Header: `Authorization: Bearer <token>`
- **Save / Upsert Visual AI Analysis** (`multipart/form-data` with `image` file + `analysis_json`, or `application/json`):
  - Idempotently upserts by `id` (`client_analysis_id`).
  - Automatically maps `contextual_description`, GPS address, detected objects/persons, and relationships into 5W+1H fields, infers category & urgency, stores full `visual_analysis_json`, creates a 320px thumbnail, and queues the image for face-blurring (`face_detection_status = "pending"`).
- **Sync Quick Notes** (`application/json`):
```json
{
  "action": "save_notes",
  "analysis_id": "uuid-from-mobile",
  "content": "Water level rose 15cm in the last 20 minutes."
}
```

### `POST /api/submit_report.php`
Classic 5W+1H report submission (`multipart/form-data` with optional `media_file`, or `application/json`).

### `GET /api/reports.php`
Requires `Authorization: Bearer <token>`. Supports `?limit=20&offset=0&source=mobile_visual_ai&status=Proses`. Volunteers only receive their own reports; operators receive all reports.

---

## WhatsApp & Privacy Worker Service Endpoints

### `POST /whatsapp/webhook.php`
Fonnte webhook receiver. Requires `X-Webhook-Secret` header (or `?secret=`) matching `WHATSAPP_WEBHOOK_SECRET`.

### `POST /whatsapp/bot_ingest.php`
External WhatsApp bot ingestion endpoint. Requires `X-API-Key: <BOT_INGEST_API_KEY>`.

### `GET /api/privacy/pending_images.php` & `POST /api/privacy/upload_blurred.php`
Authenticated endpoints for the Python OpenCV face-blurring worker. Both require `X-Worker-Key: <PRIVACY_WORKER_API_KEY>`.
