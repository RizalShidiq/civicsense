# CivicSense System Architecture

CivicSense unifies two complementary civic-reporting modalities into a single **Multi-Channel Civic Intelligence Platform**:

1. **Mobile Visual AI Client (`mobile/` — Flutter/Dart):** Citizens or field observers capture a photo, and Google Gemini 2.5 Flash extracts deep visual context (scene description, objects/symbols with confidence scores, actors, technical details, historical context, and entity relationships) enriched with GPS coordinates, reverse-geocoded street address, and device metadata. Reports sync automatically (with offline queue support) to `POST /api/visual_analysis.php`.
2. **WhatsApp Informal NLP Pipeline (`web/whatsapp/` — PHP + Fonnte + Gemini):** Citizens send casual Indonesian/English messages or photos via WhatsApp. Gemini extracts 5W+1H fields, detects spam, validates completeness, persists into the shared `tb_laporan` table, logs to `tb_wa`, and sends an instant structured confirmation reply.
3. **Privacy Face-Blurring Pipeline (`web/api/privacy/`):** An authenticated OpenCV Python worker polls `GET /api/privacy/pending_images.php` for unblurred images from *any* channel, blurs detected faces, and uploads sanitized copies via `POST /api/privacy/upload_blurred.php`.
4. **Unified Web Command Center & AI Analyst (`web/` — PHP 8.2 + MySQL 8 + Tailwind):** Government operators inspect unified reports, review Visual AI object/entity breakdowns side-by-side with face-blurred evidence, resolve similar incident clusters in bulk, record follow-up actions, and query incident data in natural language via the RAG-style AI Analytics Chatbot.

```mermaid
flowchart TB
    subgraph Channels["Citizen & Field Reporting Channels"]
        Mob["CivicSense Mobile App\n(Flutter + Gemini 2.5 Flash\n+ FlutterSecureStorage)"]
        WA["WhatsApp Citizens\n(Fonnte Gateway / Bot)"]
        WebPort["Web Volunteer Portal\n(Browser)"]
    end

    subgraph Backend["CivicSense Unified Backend (PHP 8.2 + MySQL 8)"]
        VisAPI["POST /api/visual_analysis.php\n(Multipart Photo + Visual AI JSON\n-> Auto-Map 5W+1H)"]
        WAHook["POST /whatsapp/webhook.php\n(Anti-SSRF + Gemini 5W+1H)"]
        PrivAPI["/api/privacy/*\n(X-Worker-Key Auth)"]
        DB[("Unified MySQL Schema\ntb_laporan, tb_tindakan,\ntb_relawan, tb_user,\ntb_wa, tb_report_groups,\nactivity_logs")]
        Cmd["Web Command Center\n(RBAC + CSRF + Visual AI Inspector\n+ Similar Incident Clustering)"]
        Chat["AI Analytics Chatbot\n(RAG over SQL + Gemini)"]
    end

    Worker["Python OpenCV Worker\n(Automated Face Blurring)"]

    Mob -->|"Bearer Auth + Multipart"| VisAPI --> DB
    WA -->|"Webhook Secret"| WAHook --> DB
    WebPort -->|"Session + CSRF"| Cmd --> DB
    Worker <-->|"Poll & Upload Blurred"| PrivAPI <--> DB
    Cmd <--> DB
    Chat <--> DB
```

## Unified Data Model Highlights (`database/schema.sql`)

- **`tb_laporan`**: Central incident store shared across `mobile_visual_ai`, `mobile_app`, `whatsapp_webhook`, and `web_portal`. Includes idempotent `client_analysis_id`, 5W+1H fields, GPS coordinates, original & face-blurred media paths (`media_path`, `processed_media_path`), and `visual_analysis_json` for rich Visual AI insights.
- **`tb_relawan` & `tb_user`**: Unified bcrypt-hashed user tables supporting both Web Command Center login and Mobile API Bearer authentication without schema drift.
- **`tb_tindakan`**: Action audit log linked via `id_laporan` FK; recording a `Penyelesaian` action automatically resolves the parent incident.
- **`tb_wa` & `activity_logs`**: Full messaging provenance and security audit trail.
