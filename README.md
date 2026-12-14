# CivicSense — Multi-Channel Civic Intelligence Platform

> **See the Context, Not Just the Picture.**
> Turning unstructured citizen photos and WhatsApp messages into structured, actionable public-service intelligence in seconds.

Developed by **ISTN Unity Lab** (National Institute of Science and Technology, Jakarta) for the **APICTA Awards 2025 (Kaohsiung, Taiwan — Tertiary Student Project)**.

---

## Overview

Public service agencies face a paradox: opening informal reporting channels boosts citizen participation, yet floods staff with unstructured text, duplicate reports, and context-free photos.

**CivicSense** solves this by unifying two field reporting pipelines into a single hardened Command Center:

1. **Mobile Visual AI (`mobile/` — Flutter & Gemini 2.5 Flash):** Citizens or field reporters snap a photo and receive structured intelligence within seconds — scene context, detected objects & emblems with confidence scores, actors, technical specs, historical context, entity relationships, GPS address, and field notes — synced directly to the Command Center with offline-queue resilience.
2. **WhatsApp Informal NLP Bot (`web/whatsapp/` — PHP, Fonnte & Gemini AI):** Citizens message an agency's WhatsApp number in everyday informal language. CivicSense extracts 5W+1H fields, filters spam, logs the incident, and replies with an instant structured confirmation.
3. **Privacy Face-Blurring Bridge (`web/api/privacy/`):** Authenticated worker endpoints allow an OpenCV face-blurring service to automatically anonymize citizen photos uploaded from either channel.
4. **Unified Web Command Center & AI Analyst (`web/` — PHP 8.2, MySQL 8, Tailwind CSS):** Operators monitor incoming multi-channel reports, inspect Visual AI intelligence cards alongside face-blurred media, resolve clustered similar reports in bulk, track follow-up actions, and ask analytical questions via an integrated RAG-style AI Assistant.

---

## Architecture

```mermaid
flowchart LR
    Mobile["Flutter Mobile App\n(Camera + Gemini 2.5 Vision\n+ Offline Sync)"] -->|"POST /api/visual_analysis.php"| API["CivicSense Unified Backend\n(PHP 8.2 + MySQL 8)"]
    WA["WhatsApp Citizens\n(Informal Text & Photo)"] -->|"POST /whatsapp/webhook.php"| API
    Privacy["Python OpenCV Worker\n(Face Blurring)"] <-->|"/api/privacy/*"| API
    API --> Command["Web Command Center\n(RBAC Dashboard + Visual AI Inspector\n+ Incident Clustering + AI Analyst)"]
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/API.md](docs/API.md) for deep technical specifications.

---

## Key Features

- **3-Second Visual AI Reporting:** Capture or upload a field photo; Gemini 2.5 Flash returns structured JSON covering context, objects, actors, technical specs, historical context, and entity relationships across 4 languages (`en`, `id`, `ja`, `zh-TW`).
- **Zero-Friction WhatsApp 5W+1H Triage:** Informal citizen messages are automatically parsed into What/Where/When/Who/Why/How, categorized, scored for urgency, and linked to `tb_wa` audit logs.
- **Unified Incident Command Center:** Single dashboard aggregating Mobile Visual AI, WhatsApp AI, and Web Portal submissions with rich Visual AI inspection, GPS maps, original vs. face-blurred photo views, and bulk similar-incident resolution.
- **Operator AI Analytics Assistant:** Ask natural-language questions over live database records with XSS-safe plain-text answers and clickable report links.
- **Hardened Security Posture:** Prepared SQL everywhere, bcrypt password hashing, RBAC route allowlists, CSRF tokens, HMAC-SHA256 Bearer tokens, encrypted on-device secret storage (`FlutterSecureStorage`), anti-RCE file uploads, anti-SSRF media fetching, and `.env`-only configuration (see [SECURITY.md](SECURITY.md)).

---

## Repository Structure

```text
civicsense/
├── docker-compose.yml        # One-command Web + MySQL 8 + phpMyAdmin stack
├── .env.example              # Environment template (never commit .env)
├── database/
│   ├── schema.sql            # Unified InnoDB UTF8MB4 database schema
│   └── seed.sql              # Synthetic demo accounts & sample reports (no PII)
├── web/                      # PHP 8.2 Command Center, REST APIs, WA Bot & Chatbot
│   ├── api/                  # Unified Mobile REST API + Privacy Worker bridge
│   ├── whatsapp/             # Fonnte webhook & decoupled bot ingestion
│   ├── chatbot/              # Authenticated Operator AI Analytics Assistant
│   ├── laporan/              # Incident management, Visual AI inspector & clustering
│   ├── tindakan/             # Follow-up action tracking
│   ├── relawan/              # Volunteer management & self-profile
│   └── user/                 # Admin RBAC staff management
├── mobile/                   # Flutter CivicSense Visual AI mobile app
│   ├── pubspec.yaml
│   └── lib/
├── privacy-worker/           # Python OpenCV face-blurring worker
│   ├── Dockerfile
│   ├── requirements.txt
│   └── worker.py
└── docs/                     # Architecture & API documentation
```

---

## Quick Start (Web Command Center & Unified API)

### Prerequisites
- Docker & Docker Compose (or PHP 8.2+ & MySQL 8.0+)
- A [Google Gemini API Key](https://aistudio.google.com/apikey) (optional for basic dashboard browsing; required for AI extraction & chatbot)

### 1. Configure Environment
```bash
cp .env.example .env
# Edit .env and set APP_SECRET, DB_PASS, and GEMINI_API_KEYS
```

### 2. Launch with Docker Compose
```bash
# Core stack (Web Command Center + MySQL 8 + phpMyAdmin)
docker compose up -d --build

# Or include the automated OpenCV face-blurring worker:
docker compose --profile privacy up -d --build
```

- **Web Command Center:** `http://localhost:8080`
- **Health Check API:** `http://localhost:8080/api/health.php`
- **phpMyAdmin:** `http://localhost:8081`

### 3. Local Demo Credentials (`database/seed.sql`)
| Role | Username | Password |
| :--- | :--- | :--- |
| Admin | `admin` | `password` |
| Staff Officer | `staff` | `password` |
| Director | `director` | `password` |
| Citizen Volunteer | `volunteer` | `password` |

> **Security Reminder:** Change all default demo passwords and generate fresh secrets in `.env` before deploying outside local development.

---

## Running the Flutter Mobile App

```bash
cd mobile
flutter pub get

# Run against local Docker backend (Android emulator uses 10.0.2.2)
flutter run --dart-define=CIVICSENSE_API_URL=http://10.0.2.2:8080
```

During first launch (or in **Settings > AI & Command Center**):
1. Add your personal **Google Gemini API Key** (encrypted on-device via `FlutterSecureStorage`).
2. Verify the **Command Center Backend URL** (defaults to `http://10.0.2.2:8080` on Android emulator).

---

## Team & Recognition

Built by **ISTN Unity Lab** — National Institute of Science and Technology (ISTN), Jakarta:
- **Rizal Nur Afifuddin Shidiq** — Systems Architect, Backend & AI Engineering
- **Arvin Fawwaz Nasution** — UI/UX, Mobile Development & Business Process Design

Represented Indonesia as a Finalist in **APICTA Awards 2025 (Kaohsiung, Taiwan)** — *Tertiary Student Project (Innovative Solutions)*.

## License

Released under the [MIT License](LICENSE).
