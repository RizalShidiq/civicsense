<?php
/**
 * GET / POST /api/maintenance.php
 * Secure replacement for unauthenticated Firebase `app_maintenance.json`.
 * - GET: Returns public maintenance notice (NEVER exposes bypass PIN!).
 * - POST { "pin": "..." }: Verifies developer bypass PIN server-side.
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_maintenance', 30, 60);

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
$isActive = (bool) env('MAINTENANCE_ACTIVE', false);
$bypassPin = (string) env('MAINTENANCE_BYPASS_PIN', '');

if ($method === 'POST') {
    $input = json_decode((string) file_get_contents('php://input'), true) ?: $_POST;
    $providedPin = (string) ($input['pin'] ?? '');

    if ($bypassPin === '' || $providedPin === '') {
        sendResponse(false, 'Bypass PIN is not enabled or empty.', ['verified' => false], 403);
    }

    $verified = hash_equals($bypassPin, $providedPin);
    if (!$verified) {
        sendResponse(false, 'Invalid bypass PIN.', ['verified' => false], 403);
    }

    sendResponse(true, 'Developer bypass verified.', ['verified' => true]);
}

sendResponse(true, 'Maintenance status retrieved.', [
    'is_active' => $isActive,
    'maintenance_type' => (string) env('MAINTENANCE_TYPE', 'scheduled'),
    'message' => (string) env('MAINTENANCE_MESSAGE', 'System is under maintenance.'),
    'start_time' => null,
    'end_time' => null,
    'bypass_enabled' => $bypassPin !== '',
    'contact_info' => [
        'email' => (string) env('MAINTENANCE_CONTACT_EMAIL', ''),
        'phone' => (string) env('MAINTENANCE_CONTACT_PHONE', ''),
    ],
]);
