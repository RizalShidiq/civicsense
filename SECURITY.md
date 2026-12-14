# Security Policy & Hardening Summary

## Implemented Security Controls

CivicSense has been engineered and hardened for public deployment with defense-in-depth across both the PHP/MySQL Command Center and the Flutter Mobile client:

| Area | Control Implemented |
| :--- | :--- |
| **Secrets Management** | Zero hardcoded credentials, database passwords, or API keys in source control. All server secrets are loaded from `.env` (`.env` is git-ignored). Mobile API keys and Bearer tokens are encrypted at rest via `FlutterSecureStorage`. |
| **SQL Injection Prevention** | 100% PDO prepared statements with native parameterization (`PDO::ATTR_EMULATE_PREPARES => false`). |
| **Authentication & Passwords** | `password_hash(..., PASSWORD_BCRYPT)` and `password_verify()` for all operator and volunteer accounts; stateless HMAC-SHA256 Bearer tokens for Mobile REST APIs; session cookie hardening (`HttpOnly`, `SameSite=Lax`, `use_strict_mode`) with `session_regenerate_id(true)`. |
| **Authorization (RBAC & Anti-IDOR)** | Explicit route-to-role allowlist in `web/index.php` plus per-page `requireRoles()` checks (including all `*_print.php` views). Profile updates and volunteer report details strictly enforce `$_SESSION['cid']` ownership. |
| **File Upload / Anti-RCE** | Server-side MIME inspection via `finfo`, strict extension mapping, `getimagesize()` verification for images, randomized filenames, and `web/uploads/.htaccess` disabling PHP/script execution inside `uploads/`. |
| **XSS & Prompt-Injection Defense** | Universal HTML escaping (`e()`) across all server templates; zero inline `<script>` blocks or `on*=` handlers (all JS in `/assets/app.js`) enforcing strict `script-src` CSP without `'unsafe-inline'`; Gemini API prompts isolate system instructions via `systemInstruction`; AI Analytics Chatbot strips HTML tags server-side and renders answers via DOM `textContent` with allowlisted URL creation. |
| **CSRF Protection** | Synchronizer CSRF tokens verified on every state-changing POST request across dashboard forms and the chatbot API. |
| **SSRF Protection** | WhatsApp webhook media downloads validate scheme (`http`/`https`), resolve both IPv4 (`A`) and IPv6 (`AAAA`) records, reject private/loopback/reserved ranges, pin resolved IPs via `CURLOPT_RESOLVE` against DNS rebinding, and disable redirects (`CURLOPT_FOLLOWLOCATION => false`). |
| **Service & Worker Auth** | Fail-closed WhatsApp webhook secret verification (`X-Webhook-Secret` header only) with `external_message_id` idempotency, bot ingestion key (`X-API-Key`), atomic `SKIP LOCKED` privacy worker queue (`X-Worker-Key`), per-IP + per-account rate limiting with `Retry-After`, and server-side maintenance PIN verification via `hash_equals()`. |
| **Privacy & PII Hygiene** | Automated face-blurring pipeline for citizen photos, masked NIK display in tables/print views, and zero real citizen data in the public repository. |

## Reporting a Vulnerability

If you discover a security vulnerability, please open a private security advisory on GitHub or contact the maintainers directly rather than posting exploit details in a public issue.
