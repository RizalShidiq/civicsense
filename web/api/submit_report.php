<?php
/**
 * POST /api/submit_report.php
 * Unified citizen report submission endpoint (supports multipart/form-data or JSON).
 * Accepts classic 5W+1H reports and optional Visual AI JSON attachments.
 * Fixes legacy FK violation by resolving authenticated volunteer ID or storing NULL safely.
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_submit_report', 30, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

// Resolve optional Bearer token (supports authenticated volunteers and anonymous citizen reporting)
$actorId = null;
$bearer = getBearerToken();
if ($bearer !== null) {
    $claims = verifyApiToken($bearer);
    if ($claims === null) {
        sendResponse(false, 'Invalid or expired authentication token.', null, 401);
    }
    if (($claims['account_type'] ?? '') === 'volunteer') {
        $actorId = (string) $claims['sub'];
    }
}

$contentType = $_SERVER['CONTENT_TYPE'] ?? '';
$input = (stripos($contentType, 'application/json') !== false)
    ? (json_decode((string) file_get_contents('php://input'), true) ?: [])
    : $_POST;

$what = sanitizeText($input['what'] ?? $input['title'] ?? $input['description'] ?? '', 2000);
$where = sanitizeText($input['where'] ?? $input['address'] ?? $input['location'] ?? '', 500);
$when = sanitizeText($input['when'] ?? date('Y-m-d H:i'), 255);
$who = sanitizeText($input['who'] ?? 'Citizen Reporter', 500);
$why = sanitizeText($input['why'] ?? '', 1000);
$how = sanitizeText($input['how'] ?? '', 1000);
$kategori = sanitizeText($input['kategori'] ?? $input['category'] ?? 'Umum', 80);
$urgency = sanitizeText($input['urgency_level'] ?? 'Menengah', 20);
$reporterType = sanitizeText($input['reporter_type'] ?? ($actorId ? 'volunteer' : 'citizen'), 40);
$userNotes = sanitizeText($input['user_notes'] ?? '', 2000);
$deviceInfo = sanitizeText($input['device_info'] ?? '', 120);
$language = sanitizeText($input['language'] ?? 'id', 10);
$source = sanitizeText($input['source'] ?? 'mobile_app', 30);

if ($what === '' || $where === '') {
    sendResponse(false, 'Both "what" (incident description) and "where" (location) are required.', null, 400);
}

if (!in_array($urgency, ['Rendah', 'Menengah', 'Tinggi', 'Kritis'], true)) {
    $urgency = 'Menengah';
}
if (!in_array($source, ['mobile_visual_ai', 'mobile_app', 'whatsapp_webhook', 'web_portal'], true)) {
    $source = 'mobile_app';
}

$latitude = isset($input['latitude']) && is_numeric($input['latitude']) ? (float) $input['latitude'] : null;
$longitude = isset($input['longitude']) && is_numeric($input['longitude']) ? (float) $input['longitude'] : null;

$visualJson = null;
if (!empty($input['visual_analysis_json'])) {
    $rawVisual = is_string($input['visual_analysis_json'])
        ? $input['visual_analysis_json']
        : json_encode($input['visual_analysis_json'], JSON_UNESCAPED_UNICODE);
    if (json_decode((string) $rawVisual, true) !== null) {
        $visualJson = $rawVisual;
    }
}

$mediaType = 'none';
$mediaPath = null;
$thumbnailPath = null;
$mediaSize = null;
$faceStatus = 'not_applicable';

try {
    if (isset($_FILES['media_file']) && ($_FILES['media_file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
        $stored = validateAndStoreUpload($_FILES['media_file'], REPORTS_UPLOAD_PATH, true);
        $mediaType = $stored['media_type'];
        $mediaPath = $stored['relative_path'];
        $mediaSize = $stored['size'];

        if ($mediaType === 'image') {
            $faceStatus = 'pending';
            $thumbName = 'thumb_' . pathinfo($stored['filename'], PATHINFO_FILENAME) . '.jpg';
            $thumbFull = THUMBNAILS_UPLOAD_PATH . '/' . $thumbName;
            if (createImageThumbnail($stored['full_path'], $thumbFull, 320)) {
                $thumbnailPath = 'uploads/reports/thumbnails/' . $thumbName;
            }
        }
    }

    // Verify volunteer exists before linking FK
    if ($actorId !== null) {
        $exists = executeQuery('SELECT 1 FROM tb_relawan WHERE id_relawan = ? LIMIT 1', [$actorId])->fetchColumn();
        if (!$exists) {
            $actorId = null;
        }
    }

    executeQuery(
        'INSERT INTO tb_laporan
         (id_relawan, tanggal, jam, kategori, `what`, `where`, `when`, `who`, `why`, `how`,
          latitude, longitude, media_type, media_path, thumbnail_path, media_size,
          face_detection_status, visual_analysis_json, user_notes, device_info, language,
          reporter_type, urgency_level, verification_status, source, status)
         VALUES
         (?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?,
          ?, ?, "Unverified", ?, "Proses")',
        [
            $actorId,
            $kategori,
            $what,
            $where,
            $when,
            $who,
            $why,
            $how,
            $latitude,
            $longitude,
            $mediaType,
            $mediaPath,
            $thumbnailPath,
            $mediaSize,
            $faceStatus,
            $visualJson,
            $userNotes !== '' ? $userNotes : null,
            $deviceInfo !== '' ? $deviceInfo : null,
            $language,
            $reporterType,
            $urgency,
            $source,
        ]
    );

    $reportId = (int) getLastInsertId();
    logActivity($actorId, 'submit_report', "Submitted report #$reportId via $source");

    sendResponse(true, 'Report submitted successfully.', [
        'id_laporan' => $reportId,
        'media_path' => $mediaPath,
        'thumbnail_path' => $thumbnailPath,
        'face_detection_status' => $faceStatus,
        'status' => 'Proses',
    ], 201);
} catch (InvalidArgumentException $e) {
    sendResponse(false, $e->getMessage(), null, 400);
} catch (Throwable $e) {
    handleError('Failed to submit report.', 500, $e);
}
