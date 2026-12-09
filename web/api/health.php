<?php
/**
 * GET /api/health.php
 * Minimal public health check endpoint (never leaks internal paths, versions, or table counts).
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_health', 60, 60);

$dbOk = testDbConnection();
sendResponse(
    $dbOk,
    $dbOk ? 'CivicSense API is operational.' : 'Database connectivity check failed.',
    [
        'service' => 'civicsense-unified-api',
        'status' => $dbOk ? 'healthy' : 'degraded',
        'database' => $dbOk ? 'connected' : 'unavailable',
    ],
    $dbOk ? 200 : 503
);
