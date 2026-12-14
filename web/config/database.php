<?php
/**
 * CivicSense Core Database & Security Layer
 * Provides:
 * - PDO singleton with prepared statements (emulation disabled)
 * - CORS-controlled JSON API responses
 * - Stateless HMAC-SHA256 Bearer tokens for Mobile API
 * - Strict image/video upload validation (finfo MIME + extension + getimagesize)
 * - SSRF-safe external URL validator
 * - Simple file-based rate limiter
 * - File-backed Gemini API key rotation
 */

require_once __DIR__ . '/env.php';

if (PHP_SAPI !== 'cli' && realpath((string) ($_SERVER['SCRIPT_FILENAME'] ?? '')) === __FILE__) {
    http_response_code(403);
    exit('Forbidden');
}

define('DB_HOST', (string) env('DB_HOST', '127.0.0.1'));
define('DB_PORT', (string) env('DB_PORT', '3306'));
define('DB_NAME', (string) env('DB_NAME', 'civicsense_db'));
define('DB_USER', (string) env('DB_USER', 'civicsense_user'));
define('DB_PASS', (string) env('DB_PASS', ''));
define('DB_CHARSET', 'utf8mb4');

define('APP_ENV', strtolower((string) env('APP_ENV', 'production')));
define('APP_SECRET', trim((string) env('APP_SECRET', '')));
$resolvedAppUrl = trim((string) env('APP_URL', ''));
if ($resolvedAppUrl === '') {
    $vercelHost = trim((string) (env('VERCEL_PROJECT_PRODUCTION_URL', '') ?: env('VERCEL_URL', '')));
    $resolvedAppUrl = $vercelHost !== '' ? ('https://' . $vercelHost) : 'http://localhost:8080';
}
define('APP_URL', rtrim($resolvedAppUrl, '/'));
define('APP_DEBUG', (bool) env('APP_DEBUG', false));

define('UPLOAD_MAX_SIZE', 50 * 1024 * 1024); // 50 MB
define('WEB_ROOT_PATH', dirname(__DIR__));
define('UPLOAD_BASE_PATH', WEB_ROOT_PATH . '/uploads');
define('REPORTS_UPLOAD_PATH', UPLOAD_BASE_PATH . '/reports');
define('PROCESSED_UPLOAD_PATH', REPORTS_UPLOAD_PATH . '/processed');
define('THUMBNAILS_UPLOAD_PATH', REPORTS_UPLOAD_PATH . '/thumbnails');
define('PROFILES_UPLOAD_PATH', UPLOAD_BASE_PATH . '/profiles');

foreach ([REPORTS_UPLOAD_PATH, PROCESSED_UPLOAD_PATH, THUMBNAILS_UPLOAD_PATH, PROFILES_UPLOAD_PATH] as $dir) {
    if (!is_dir($dir)) {
        @mkdir($dir, 0755, true);
    }
}

class Database
{
    private static ?PDO $connection = null;

    public static function getConnection(): PDO
    {
        if (self::$connection === null) {
            try {
                $dsn = sprintf(
                    'mysql:host=%s;port=%s;dbname=%s;charset=%s',
                    DB_HOST,
                    DB_PORT,
                    DB_NAME,
                    DB_CHARSET
                );
                self::$connection = new PDO($dsn, DB_USER, DB_PASS, [
                    PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
                    PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
                    PDO::ATTR_EMULATE_PREPARES => false,
                ]);
            } catch (PDOException $e) {
                error_log('[CivicSense DB] Connection error: ' . $e->getMessage());
                throw new RuntimeException('Database service is temporarily unavailable.');
            }
        }
        return self::$connection;
    }

    public static function closeConnection(): void
    {
        self::$connection = null;
    }
}

function executeQuery(string $query, array $params = []): PDOStatement
{
    $pdo = Database::getConnection();
    $stmt = $pdo->prepare($query);
    $stmt->execute($params);
    return $stmt;
}

function getLastInsertId(): string
{
    return Database::getConnection()->lastInsertId();
}

function runInTransaction(callable $callback)
{
    $pdo = Database::getConnection();
    $started = !$pdo->inTransaction();
    if ($started) {
        $pdo->beginTransaction();
    }
    try {
        $result = $callback($pdo);
        if ($started && $pdo->inTransaction()) {
            $pdo->commit();
        }
        return $result;
    } catch (Throwable $e) {
        if ($started && $pdo->inTransaction()) {
            $pdo->rollBack();
        }
        throw $e;
    }
}

function testDbConnection(): bool
{
    try {
        $stmt = Database::getConnection()->query('SELECT 1');
        return $stmt !== false;
    } catch (Throwable $e) {
        error_log('[CivicSense DB] Health check failed: ' . $e->getMessage());
        return false;
    }
}

// =============================================================================
// CORS & JSON Response Helpers
// =============================================================================

function applyApiCorsHeaders(): void
{
    $allowedRaw = (string) env('CORS_ALLOWED_ORIGINS', '');
    $allowed = array_filter(array_map('trim', explode(',', $allowedRaw)));
    $origin = $_SERVER['HTTP_ORIGIN'] ?? '';

    if ($origin !== '' && in_array($origin, $allowed, true)) {
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Vary: Origin');
    } elseif ($allowedRaw === '*') {
        header('Access-Control-Allow-Origin: *');
    }

    header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
    header('Access-Control-Allow-Headers: Content-Type, Authorization, X-API-Key, X-Worker-Key, X-CSRF-Token');
    header('X-Content-Type-Options: nosniff');
}

function handlePreflightIfOptions(): void
{
    if (($_SERVER['REQUEST_METHOD'] ?? '') === 'OPTIONS') {
        applyApiCorsHeaders();
        http_response_code(204);
        exit;
    }
}

function sendResponse(bool $success, string $message, $data = null, int $code = 200): void
{
    applyApiCorsHeaders();
    http_response_code($code);
    header('Content-Type: application/json; charset=utf-8');

    $response = [
        'success' => $success,
        'message' => $message,
        'timestamp' => date('c'),
    ];
    if ($data !== null) {
        $response['data'] = $data;
    }

    echo json_encode($response, JSON_UNESCAPED_UNICODE);
    exit;
}

function handleError(string $publicMessage, int $code = 500, ?Throwable $exception = null): void
{
    if ($exception !== null) {
        error_log('[CivicSense API Error] ' . $exception->getMessage());
    } else {
        error_log('[CivicSense API Error] ' . $publicMessage);
    }
    sendResponse(false, $publicMessage, null, $code);
}

// =============================================================================
// Output Escaping & Input Helpers
// =============================================================================

function e($value): string
{
    return htmlspecialchars((string) ($value ?? ''), ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
}

function sanitizeText($value, int $maxLength = 5000): string
{
    $clean = trim(strip_tags((string) ($value ?? '')));
    if (function_exists('mb_substr')) {
        return mb_substr($clean, 0, $maxLength, 'UTF-8');
    }
    return substr($clean, 0, $maxLength);
}

function validateRequired(array $fields, array $data): array
{
    $missing = [];
    foreach ($fields as $field) {
        if (!isset($data[$field]) || trim((string) $data[$field]) === '') {
            $missing[] = $field;
        }
    }
    return $missing;
}

// =============================================================================
// Stateless HMAC-SHA256 Bearer Tokens (Mobile API Authentication)
// =============================================================================

function base64UrlEncode(string $data): string
{
    return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
}

function base64UrlDecode(string $data)
{
    $pad = strlen($data) % 4;
    if ($pad > 0) {
        $data .= str_repeat('=', 4 - $pad);
    }
    return base64_decode(strtr($data, '-_', '+/'), true);
}

function getAppSecret(): string
{
    $secret = APP_SECRET;
    $isPlaceholder = $secret === ''
        || stripos($secret, 'replace-with') === 0
        || $secret === 'dev-only-insecure-secret-change-me';

    if ($secret === '' || (APP_ENV !== 'development' && ($isPlaceholder || strlen($secret) < 32))) {
        error_log('[CivicSense Security] APP_SECRET is missing, weak, or still a placeholder.');
        throw new RuntimeException('Server signing secret is not safely configured.');
    }

    if ($isPlaceholder || strlen($secret) < 32) {
        error_log('[CivicSense Security] WARNING: Weak/placeholder APP_SECRET in development mode.');
    }

    return $secret;
}

function issueApiToken(array $claims, int $ttlSeconds = 86400 * 7): string
{
    $secret = getAppSecret();
    $header = base64UrlEncode(json_encode(['alg' => 'HS256', 'typ' => 'JWT']));
    $now = time();
    $payload = array_merge($claims, [
        'iat' => $now,
        'exp' => $now + $ttlSeconds,
    ]);
    $encodedPayload = base64UrlEncode(json_encode($payload));
    $signature = base64UrlEncode(hash_hmac('sha256', "$header.$encodedPayload", $secret, true));
    return "$header.$encodedPayload.$signature";
}

function verifyApiToken(string $token): ?array
{
    try {
        $secret = getAppSecret();
    } catch (RuntimeException $e) {
        return null;
    }

    $parts = explode('.', $token);
    if (count($parts) !== 3) {
        return null;
    }
    [$header, $payload, $sig] = $parts;
    $decodedHeader = json_decode((string) base64UrlDecode($header), true);
    if (!is_array($decodedHeader) || ($decodedHeader['alg'] ?? '') !== 'HS256') {
        return null;
    }
    $expected = base64UrlEncode(hash_hmac('sha256', "$header.$payload", $secret, true));
    if (!hash_equals($expected, $sig)) {
        return null;
    }
    $decoded = json_decode((string) base64UrlDecode($payload), true);
    if (!is_array($decoded) || ($decoded['exp'] ?? 0) < time()) {
        return null;
    }
    return $decoded;
}

function getBearerToken(): ?string
{
    $header = $_SERVER['HTTP_AUTHORIZATION'] ?? $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ?? '';
    if (preg_match('/Bearer\s+(.+)/i', $header, $matches)) {
        return trim($matches[1]);
    }
    return null;
}

function requireApiAuth(?array $allowedRoles = null): array
{
    $token = getBearerToken();
    if ($token === null) {
        sendResponse(false, 'Missing Authorization Bearer token.', null, 401);
    }
    $claims = verifyApiToken($token);
    if ($claims === null) {
        sendResponse(false, 'Invalid or expired authentication token.', null, 401);
    }
    if ($allowedRoles !== null && !in_array($claims['role'] ?? '', $allowedRoles, true)) {
        sendResponse(false, 'Insufficient permissions for this resource.', null, 403);
    }
    return $claims;
}

function isValidServiceKey(string $key, ?string $appEnv = null): bool
{
    $env = $appEnv ?? APP_ENV;
    $trimmed = trim($key);
    if ($trimmed === '') {
        return false;
    }
    $isPlaceholder = stripos($trimmed, 'replace-with') === 0
        || $trimmed === 'dev-only-insecure-secret-change-me';
    if ($env !== 'development' && ($isPlaceholder || strlen($trimmed) < 32)) {
        return false;
    }
    return true;
}

function requireServiceKey(string $headerName, string $envKey): void
{
    $expected = (string) env($envKey, '');
    if (!isValidServiceKey($expected)) {
        error_log("[CivicSense Security] Service API key {$envKey} is missing, weak, or still a placeholder.");
        handleError('Service API key is not safely configured on server.', 503);
    }
    $serverKey = 'HTTP_' . strtoupper(str_replace('-', '_', $headerName));
    $provided = (string) ($_SERVER[$serverKey] ?? '');
    if ($provided === '' || !hash_equals($expected, $provided)) {
        sendResponse(false, 'Unauthorized service request.', null, 401);
    }
}

// =============================================================================
// Simple File-Based Rate Limiter
// =============================================================================

function checkRateLimit(string $bucket, int $maxRequests = 60, int $windowSeconds = 60, ?string $identifier = null): array
{
    $id = $identifier ?? ($_SERVER['REMOTE_ADDR'] ?? 'unknown');
    $key = hash('sha256', $bucket . '|' . $id);
    $file = sys_get_temp_dir() . '/civicsense_rl_' . $key . '.json';
    $now = time();

    $allowed = true;
    $remaining = $maxRequests;
    $resetAt = $now + $windowSeconds;
    $retryAfter = 0;

    $fp = @fopen($file, 'c+');
    if ($fp !== false) {
        if (flock($fp, LOCK_EX)) {
            $raw = stream_get_contents($fp);
            $decoded = json_decode((string) $raw, true);
            $hits = is_array($decoded)
                ? array_values(array_filter($decoded, static fn($ts) => ($now - (int) $ts) < $windowSeconds))
                : [];

            if (count($hits) >= $maxRequests) {
                $allowed = false;
                $oldest = (int) min($hits);
                $resetAt = $oldest + $windowSeconds;
                $retryAfter = max(1, $resetAt - $now);
                $remaining = 0;
            } else {
                $hits[] = $now;
                $remaining = max(0, $maxRequests - count($hits));
                $oldest = (int) min($hits);
                $resetAt = $oldest + $windowSeconds;
            }

            rewind($fp);
            ftruncate($fp, 0);
            fwrite($fp, json_encode($hits));
            fflush($fp);
            flock($fp, LOCK_UN);
        }
        fclose($fp);
    }

    if (!headers_sent()) {
        header('X-RateLimit-Limit: ' . $maxRequests);
        header('X-RateLimit-Remaining: ' . $remaining);
        header('X-RateLimit-Reset: ' . $resetAt);
        if (!$allowed) {
            header('Retry-After: ' . $retryAfter);
        }
    }

    return [
        'allowed' => $allowed,
        'remaining' => $remaining,
        'reset_at' => $resetAt,
        'retry_after' => $retryAfter,
    ];
}

function enforceRateLimit(string $bucket, int $maxRequests = 60, int $windowSeconds = 60, ?string $identifier = null): void
{
    $status = checkRateLimit($bucket, $maxRequests, $windowSeconds, $identifier);
    if (!$status['allowed']) {
        sendResponse(
            false,
            'Too many requests. Please slow down and try again shortly.',
            ['retry_after' => $status['retry_after']],
            429
        );
    }
}

// =============================================================================
// Strict Safe File Upload Validation (Anti-RCE)
// =============================================================================

function validateAndStoreUpload(array $file, string $targetDir, bool $allowVideos = false): array
{
    if (($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
        throw new InvalidArgumentException('File upload failed with error code ' . ($file['error'] ?? -1));
    }

    if (($file['size'] ?? 0) <= 0 || $file['size'] > UPLOAD_MAX_SIZE) {
        throw new InvalidArgumentException('Uploaded file exceeds the 50 MB size limit.');
    }

    $imageMap = [
        'image/jpeg' => 'jpg',
        'image/png' => 'png',
        'image/gif' => 'gif',
        'image/webp' => 'webp',
    ];
    $videoMap = [
        'video/mp4' => 'mp4',
        'video/quicktime' => 'mov',
        'video/webm' => 'webm',
    ];
    $allowedMimes = $allowVideos ? array_merge($imageMap, $videoMap) : $imageMap;

    $finfo = new finfo(FILEINFO_MIME_TYPE);
    $detectedMime = $finfo->file($file['tmp_name']);
    if (!$detectedMime || !isset($allowedMimes[$detectedMime])) {
        throw new InvalidArgumentException('Unsupported or unsafe file MIME type.');
    }

    $isImage = isset($imageMap[$detectedMime]);
    if ($isImage && @getimagesize($file['tmp_name']) === false) {
        throw new InvalidArgumentException('Uploaded file is not a valid image.');
    }

    $ext = $allowedMimes[$detectedMime];
    $safeName = date('YmdHis') . '_' . bin2hex(random_bytes(8)) . '.' . $ext;
    $destPath = rtrim($targetDir, '/\\') . '/' . $safeName;

    if (!is_dir($targetDir)) {
        @mkdir($targetDir, 0755, true);
    }

    $moved = is_uploaded_file($file['tmp_name'])
        ? move_uploaded_file($file['tmp_name'], $destPath)
        : rename($file['tmp_name'], $destPath);

    if (!$moved) {
        throw new RuntimeException('Failed to persist uploaded media file.');
    }

    $relativePath = ltrim(str_replace(WEB_ROOT_PATH, '', $destPath), '/\\');
    $relativePath = str_replace('\\', '/', $relativePath);

    return [
        'filename' => $safeName,
        'relative_path' => $relativePath,
        'full_path' => $destPath,
        'mime_type' => $detectedMime,
        'media_type' => $isImage ? 'image' : 'video',
        'size' => (int) $file['size'],
    ];
}

function createImageThumbnail(string $sourcePath, string $destPath, int $maxWidth = 320): bool
{
    if (!extension_loaded('gd') || !is_file($sourcePath)) {
        return false;
    }

    $info = @getimagesize($sourcePath);
    if ($info === false) {
        return false;
    }

    [$width, $height, $type] = $info;
    if ($width <= 0 || $height <= 0) {
        return false;
    }

    $ratio = min(1.0, $maxWidth / $width);
    $newW = max(1, (int) round($width * $ratio));
    $newH = max(1, (int) round($height * $ratio));

    switch ($type) {
        case IMAGETYPE_JPEG:
            $src = @imagecreatefromjpeg($sourcePath);
            break;
        case IMAGETYPE_PNG:
            $src = @imagecreatefrompng($sourcePath);
            break;
        case IMAGETYPE_GIF:
            $src = @imagecreatefromgif($sourcePath);
            break;
        case IMAGETYPE_WEBP:
            $src = function_exists('imagecreatefromwebp') ? @imagecreatefromwebp($sourcePath) : false;
            break;
        default:
            return false;
    }

    if (!$src) {
        return false;
    }

    $dst = imagecreatetruecolor($newW, $newH);
    imagecopyresampled($dst, $src, 0, 0, 0, 0, $newW, $newH, $width, $height);
    $ok = @imagejpeg($dst, $destPath, 82);
    imagedestroy($src);
    imagedestroy($dst);
    return $ok;
}

// =============================================================================
// SSRF Protection for Webhook Media Downloads
// =============================================================================

function resolveSafeExternalUrl(string $url): ?array
{
    if (!filter_var($url, FILTER_VALIDATE_URL)) {
        return null;
    }
    $parts = parse_url($url);
    $scheme = strtolower((string) ($parts['scheme'] ?? ''));
    if (!in_array($scheme, ['http', 'https'], true)) {
        return null;
    }
    $host = trim((string) ($parts['host'] ?? ''), '[]');
    $hostLower = strtolower($host);
    if (
        $host === ''
        || $hostLower === 'localhost'
        || substr($hostLower, -10) === '.localhost'
        || substr($hostLower, -6) === '.local'
        || substr($hostLower, -9) === '.internal'
    ) {
        return null;
    }

    $port = isset($parts['port'])
        ? (int) $parts['port']
        : ($scheme === 'https' ? 443 : 80);
    if ($port <= 0 || $port > 65535) {
        return null;
    }

    $ips = [];
    if (filter_var($host, FILTER_VALIDATE_IP)) {
        $ips[] = $host;
    } else {
        $records = @dns_get_record($host, DNS_A | DNS_AAAA);
        if (is_array($records)) {
            foreach ($records as $rec) {
                if (!empty($rec['ip'])) {
                    $ips[] = (string) $rec['ip'];
                }
                if (!empty($rec['ipv6'])) {
                    $ips[] = (string) $rec['ipv6'];
                }
            }
        }
        if (empty($ips)) {
            $v4 = @gethostbynamel($host);
            if (is_array($v4)) {
                $ips = $v4;
            }
        }
    }

    $ips = array_values(array_unique($ips));
    if (empty($ips)) {
        return null;
    }

    foreach ($ips as $ip) {
        if (!filter_var($ip, FILTER_VALIDATE_IP, FILTER_FLAG_NO_PRIV_RANGE | FILTER_FLAG_NO_RES_RANGE)) {
            return null;
        }
    }

    return [
        'host' => $host,
        'port' => $port,
        'ip' => $ips[0],
        'ips' => $ips,
    ];
}

function isSafeExternalUrl(string $url): bool
{
    return resolveSafeExternalUrl($url) !== null;
}

// =============================================================================
// Gemini API Key Rotation (Env-Driven, File-Backed Index)
// =============================================================================

function getGeminiApiKey(): ?string
{
    $raw = (string) env('GEMINI_API_KEYS', '');
    $keys = array_values(array_filter(array_map('trim', explode(',', $raw))));
    if (empty($keys)) {
        return null;
    }
    if (count($keys) === 1) {
        return $keys[0];
    }

    $indexFile = sys_get_temp_dir() . '/civicsense_gemini_key_idx.txt';
    $idx = 0;
    if (is_file($indexFile)) {
        $idx = (int) trim((string) @file_get_contents($indexFile));
    }
    $selected = $keys[$idx % count($keys)];
    @file_put_contents($indexFile, (string) (($idx + 1) % count($keys)), LOCK_EX);
    return $selected;
}

function getGeminiEndpoint(): string
{
    $model = preg_replace('/[^a-zA-Z0-9._-]/', '', (string) env('GEMINI_MODEL', 'gemini-2.5-flash'));
    return "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent";
}

// =============================================================================
// Audit Logging
// =============================================================================

function logActivity(?string $userId, string $action, ?string $description = null): void
{
    try {
        executeQuery(
            'INSERT INTO activity_logs (user_id, action, description, ip_address, user_agent) VALUES (?, ?, ?, ?, ?)',
            [
                $userId,
                substr($action, 0, 80),
                $description,
                $_SERVER['REMOTE_ADDR'] ?? null,
                substr((string) ($_SERVER['HTTP_USER_AGENT'] ?? ''), 0, 255),
            ]
        );
    } catch (Throwable $e) {
        error_log('[CivicSense Audit] Failed to log activity: ' . $e->getMessage());
    }
}
