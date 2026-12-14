<?php
/**
 * CivicSense Web Application Bootstrap
 * Hardens PHP sessions, provides CSRF protection, RBAC enforcement,
 * and parameterized helper functions for the web command center.
 */

require_once __DIR__ . '/database.php';

if (PHP_SAPI !== 'cli' && realpath((string) ($_SERVER['SCRIPT_FILENAME'] ?? '')) === __FILE__) {
    http_response_code(403);
    exit('Forbidden');
}

if (session_status() === PHP_SESSION_NONE) {
    $forwardedProto = strtolower(trim(explode(',', (string) ($_SERVER['HTTP_X_FORWARDED_PROTO'] ?? ''))[0]));
    $isHttps = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off')
        || (($_SERVER['SERVER_PORT'] ?? 80) == 443)
        || $forwardedProto === 'https';

    session_set_cookie_params([
        'lifetime' => 0,
        'path' => '/',
        'httponly' => true,
        'secure' => $isHttps,
        'samesite' => 'Lax',
    ]);
    ini_set('session.use_strict_mode', '1');
    session_start();
}

// =============================================================================
// CSRF Protection
// =============================================================================

function csrfToken(): string
{
    if (empty($_SESSION['csrf_token'])) {
        $_SESSION['csrf_token'] = bin2hex(random_bytes(32));
    }
    return $_SESSION['csrf_token'];
}

function csrfField(): string
{
    return '<input type="hidden" name="csrf_token" value="' . e(csrfToken()) . '">';
}

function verifyCsrfToken(?string $provided = null): bool
{
    $token = $provided ?? ($_POST['csrf_token'] ?? $_SERVER['HTTP_X_CSRF_TOKEN'] ?? '');
    if (empty($_SESSION['csrf_token']) || !is_string($token) || $token === '') {
        return false;
    }
    return hash_equals($_SESSION['csrf_token'], $token);
}

function requireValidCsrf(): void
{
    if (!verifyCsrfToken()) {
        http_response_code(403);
        die('Invalid or missing CSRF token. Please refresh the page and try again.');
    }
}

// =============================================================================
// Authentication & Role-Based Access Control (RBAC)
// =============================================================================

function isAuthenticated(): bool
{
    return !empty($_SESSION['cid']) && !empty($_SESSION['cstatus']);
}

function requireLogin(string $redirectTo = 'login.php'): void
{
    if (!isAuthenticated()) {
        header('Location: ' . $redirectTo);
        exit;
    }
}

function currentUserRole(): string
{
    return (string) ($_SESSION['cstatus'] ?? '');
}

function currentUserId(): string
{
    return (string) ($_SESSION['cid'] ?? '');
}

function currentUserName(): string
{
    return (string) ($_SESSION['cnama'] ?? 'User');
}

function requireRoles(array $allowedRoles): void
{
    requireLogin();
    if (!in_array(currentUserRole(), $allowedRoles, true)) {
        http_response_code(403);
        echo '<div class="max-w-lg mx-auto mt-12 bg-red-50 border border-red-200 rounded-xl p-6 text-center">'
            . '<h2 class="text-lg font-bold text-red-700 mb-2">Access Denied (403)</h2>'
            . '<p class="text-sm text-red-600 mb-4">Your role (' . e(currentUserRole()) . ') does not have permission to access this module.</p>'
            . '<a href="index.php?mnu=home" class="inline-block px-4 py-2 bg-slate-800 text-white text-sm rounded-lg">Return to Dashboard</a>'
            . '</div>';
        exit;
    }
}

// =============================================================================
// Formatting & Lookup Helpers (Parameterized)
// =============================================================================

function formatDateReadable(?string $date): string
{
    if (!$date || strlen($date) < 10) {
        return '-';
    }
    $ts = strtotime($date);
    return $ts ? date('d M Y', $ts) : e($date);
}

function getUserNameById(?string $id): string
{
    if (!$id) {
        return '-';
    }
    $stmt = executeQuery('SELECT nama_user FROM tb_user WHERE id_user = ? LIMIT 1', [$id]);
    $row = $stmt->fetch();
    return $row ? (string) $row['nama_user'] : $id;
}

function getRelawanNameById(?string $id): string
{
    if (!$id) {
        return 'Anonymous / WhatsApp';
    }
    $stmt = executeQuery('SELECT nama_relawan FROM tb_relawan WHERE id_relawan = ? LIMIT 1', [$id]);
    $row = $stmt->fetch();
    return $row ? (string) $row['nama_relawan'] : $id;
}

function sourceBadgeHtml(string $source): string
{
    $map = [
        'mobile_visual_ai' => ['Mobile Visual AI', 'bg-indigo-100 text-indigo-800 border-indigo-200'],
        'mobile_app' => ['Mobile App', 'bg-sky-100 text-sky-800 border-sky-200'],
        'whatsapp_webhook' => ['WhatsApp AI', 'bg-emerald-100 text-emerald-800 border-emerald-200'],
        'web_portal' => ['Web Portal', 'bg-slate-100 text-slate-700 border-slate-200'],
    ];
    [$label, $classes] = $map[$source] ?? [$source, 'bg-slate-100 text-slate-700 border-slate-200'];
    return '<span class="inline-flex items-center px-2 py-0.5 text-xs font-medium rounded-full border ' . $classes . '">' . e($label) . '</span>';
}

function statusBadgeHtml(string $status): string
{
    $map = [
        'Selesai' => 'bg-emerald-100 text-emerald-800',
        'Ditindaklanjuti' => 'bg-blue-100 text-blue-800',
        'Proses' => 'bg-amber-100 text-amber-800',
        'Ditolak' => 'bg-rose-100 text-rose-800',
    ];
    $classes = $map[$status] ?? 'bg-slate-100 text-slate-700';
    return '<span class="inline-flex items-center px-2.5 py-0.5 text-xs font-semibold rounded-full ' . $classes . '">' . e($status) . '</span>';
}

function urgencyBadgeHtml(string $urgency): string
{
    $map = [
        'Kritis' => 'bg-red-600 text-white',
        'Tinggi' => 'bg-orange-100 text-orange-800',
        'Menengah' => 'bg-yellow-100 text-yellow-800',
        'Rendah' => 'bg-slate-100 text-slate-700',
    ];
    $classes = $map[$urgency] ?? 'bg-slate-100 text-slate-700';
    return '<span class="inline-flex items-center px-2 py-0.5 text-xs font-semibold rounded ' . $classes . '">' . e($urgency) . '</span>';
}

function maskNik(?string $nik): string
{
    if (!$nik || strlen($nik) < 8) {
        return '-';
    }
    return substr($nik, 0, 4) . str_repeat('*', max(0, strlen($nik) - 8)) . substr($nik, -4);
}
