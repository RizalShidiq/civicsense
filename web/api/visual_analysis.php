<?php
/**
 * POST /api/visual_analysis.php
 * Unified CivicSense Mobile Visual AI Sync Endpoint.
 * Bridges the Flutter Visual AI App directly into the Web Command Center (`tb_laporan`).
 *
 * Supported actions:
 *   - action = "save_analysis" (default): Accepts multipart (image + analysis_json) or raw JSON.
 *     Idempotently upserts by `client_analysis_id`, auto-maps Visual AI fields into 5W+1H,
 *     stores full `visual_analysis_json`, creates thumbnail, and queues image for face-blurring.
 *   - action = "save_notes": Updates `user_notes` on the linked `tb_laporan` record by `analysis_id`.
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_visual_analysis', 40, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

// Resolve Bearer authentication (required for updates & save_notes; configurable for new inserts)
$actorId = null;
$actorRole = '';
$actorType = '';
$isAuthenticated = false;
$claims = null;
$bearer = getBearerToken();
if ($bearer !== null) {
    $claims = verifyApiToken($bearer);
    if ($claims === null) {
        sendResponse(false, 'Invalid or expired authentication token.', null, 401);
    }
    $isAuthenticated = true;
    $actorRole = (string) ($claims['role'] ?? '');
    $actorType = (string) ($claims['account_type'] ?? '');
    if ($actorType === 'volunteer') {
        $actorId = (string) ($claims['sub'] ?? '');
    }
}
$isOperator = $isAuthenticated && $actorType === 'operator' && in_array($actorRole, ['Admin', 'Staf'], true);
$allowAnonymousInsert = (bool) env('ALLOW_ANONYMOUS_MOBILE_REPORTS', true);

$contentType = $_SERVER['CONTENT_TYPE'] ?? '';
if (stripos($contentType, 'application/json') !== false) {
    $payload = json_decode((string) file_get_contents('php://input'), true);
    if (!is_array($payload)) {
        sendResponse(false, 'Invalid JSON payload.', null, 400);
    }
    $action = (string) ($payload['action'] ?? 'save_analysis');
    $data = isset($payload['analysis']) && is_array($payload['analysis']) ? $payload['analysis'] : $payload;
} else {
    $action = (string) ($_POST['action'] ?? 'save_analysis');
    $rawAnalysis = (string) ($_POST['analysis_json'] ?? '');
    $data = $rawAnalysis !== '' ? json_decode($rawAnalysis, true) : $_POST;
    if (!is_array($data)) {
        sendResponse(false, 'Invalid analysis_json field.', null, 400);
    }
}

try {
    // -------------------------------------------------------------------------
    // Action: Save / Update Quick Notes linked to a Visual AI Analysis
    // Requires Bearer authentication + report ownership (or Admin/Staf role)
    // -------------------------------------------------------------------------
    if ($action === 'save_notes') {
        if (!$isAuthenticated) {
            sendResponse(false, 'Authentication required to update report notes.', null, 401);
        }

        $analysisId = sanitizeText($data['analysis_id'] ?? '', 64);
        $content = sanitizeText($data['content'] ?? '', 5000);
        if ($analysisId === '' || $content === '') {
            sendResponse(false, 'Both analysis_id and content are required.', null, 400);
        }

        $target = executeQuery(
            'SELECT id_laporan, id_relawan FROM tb_laporan WHERE client_analysis_id = ? LIMIT 1',
            [$analysisId]
        )->fetch();
        if (!$target) {
            sendResponse(false, 'No synced report found for this analysis_id.', null, 404);
        }

        $isOwner = $actorId !== null
            && $target['id_relawan'] !== null
            && hash_equals((string) $target['id_relawan'], $actorId);
        if (!$isOperator && !$isOwner) {
            sendResponse(false, 'Forbidden: you do not own this report.', null, 403);
        }

        executeQuery(
            'UPDATE tb_laporan SET user_notes = ?, updated_at = NOW() WHERE id_laporan = ?',
            [$content, (int) $target['id_laporan']]
        );

        logActivity($actorId ?? (is_array($claims) ? (string) ($claims['sub'] ?? '') : null), 'sync_visual_notes', "Updated notes for analysis $analysisId");
        sendResponse(true, 'Field notes synced successfully.', ['analysis_id' => $analysisId]);
    }

    // -------------------------------------------------------------------------
    // Action: Save / Upsert CivicSense Visual AI Analysis
    // -------------------------------------------------------------------------
    $clientAnalysisId = sanitizeText($data['id'] ?? '', 64);
    if ($clientAnalysisId !== '' && !preg_match('/^[a-zA-Z0-9._-]{4,64}$/', $clientAnalysisId)) {
        sendResponse(false, 'Invalid client analysis id format.', null, 400);
    }
    if ($clientAnalysisId === '') {
        $clientAnalysisId = 'vis_' . bin2hex(random_bytes(8));
    }

    $contextualDesc = sanitizeText($data['contextual_description'] ?? '', 3000);
    $objects = is_array($data['objects'] ?? null) ? $data['objects'] : [];
    $persons = is_array($data['persons'] ?? null) ? $data['persons'] : [];
    $technical = is_array($data['technical'] ?? null) ? $data['technical'] : null;
    $historical = is_array($data['historical'] ?? null) ? $data['historical'] : null;
    $relationships = is_array($data['relationships'] ?? null) ? $data['relationships'] : [];
    $metadata = is_array($data['metadata'] ?? null) ? $data['metadata'] : [];
    $userNotes = sanitizeText($data['user_notes'] ?? '', 3000);
    $language = sanitizeText($data['language'] ?? 'en', 10);

    // Derive structured 5W+1H fields automatically from Visual AI output
    $what = $contextualDesc;
    if ($what === '' && !empty($objects)) {
        $names = array_map(static fn($o) => (string) ($o['name'] ?? ''), array_slice($objects, 0, 4));
        $what = 'Visual AI detected: ' . implode(', ', array_filter($names));
    }
    if ($what === '') {
        $what = 'Visual AI Civic Report';
    }

    $lat = isset($metadata['latitude']) && is_numeric($metadata['latitude']) ? (float) $metadata['latitude'] : null;
    $lng = isset($metadata['longitude']) && is_numeric($metadata['longitude']) ? (float) $metadata['longitude'] : null;
    $where = sanitizeText($metadata['address'] ?? '', 500);
    if ($where === '' && $lat !== null && $lng !== null) {
        $where = sprintf('GPS: %.6f, %.6f', $lat, $lng);
    }
    if ($where === '') {
        $where = 'Location not provided';
    }

    $timestampStr = (string) ($data['timestamp'] ?? $metadata['timestamp'] ?? date('c'));
    $ts = strtotime($timestampStr) ?: time();
    $tanggal = date('Y-m-d', $ts);
    $jam = date('H:i:s', $ts);
    $when = date('Y-m-d H:i:s', $ts);

    $personNames = array_filter(array_map(static fn($p) => trim((string) ($p['name'] ?? '')), $persons));
    $who = !empty($personNames) ? implode(', ', array_slice($personNames, 0, 5)) : 'Citizen Mobile Reporter';
    $why = sanitizeText((string) ($historical['historical_significance'] ?? $historical['cultural_context'] ?? ''), 1000);

    $relSummary = [];
    foreach (array_slice($relationships, 0, 3) as $r) {
        $e1 = trim((string) ($r['entity1'] ?? ''));
        $e2 = trim((string) ($r['entity2'] ?? ''));
        $rtype = trim((string) ($r['relationship_type'] ?? ''));
        if ($e1 !== '' && $e2 !== '') {
            $relSummary[] = "$e1 -> $e2 ($rtype)";
        }
    }
    $how = !empty($relSummary) ? implode('; ', $relSummary) : 'Captured and analyzed via CivicSense Visual AI';

    // Smart category & urgency inference from visual intelligence text
    $combinedLower = strtolower($what . ' ' . json_encode($objects) . ' ' . json_encode($persons));
    $kategori = 'Visual Intelligence';
    $urgency = 'Menengah';
    if (preg_match('/flood|banjir|fire|kebakaran|earthquake|gempa|landslide|longsor|bnpb|rescue/', $combinedLower)) {
        $kategori = 'Bencana Alam';
        $urgency = 'Tinggi';
    } elseif (preg_match('/protest|demo|riot|polisi|polri|crowd|confrontation|weapon|kerusuhan/', $combinedLower)) {
        $kategori = 'Keamanan & Ketertiban';
        $urgency = 'Tinggi';
    } elseif (preg_match('/pothole|road|jalan|bridge|jembatan|pipe|pipa|lamp|listrik|outage|infrastructure/', $combinedLower)) {
        $kategori = 'Infrastruktur';
        $urgency = 'Menengah';
    } elseif (preg_match('/waste|trash|sampah|pollution|limbah|mining|tambang/', $combinedLower)) {
        $kategori = 'Lingkungan';
        $urgency = 'Menengah';
    }

    $visualBundle = json_encode([
        'contextual_description' => $contextualDesc,
        'objects' => $objects,
        'persons' => $persons,
        'technical' => $technical,
        'historical' => $historical,
        'relationships' => $relationships,
    ], JSON_UNESCAPED_UNICODE);

    $deviceInfo = sanitizeText($metadata['device_info'] ?? '', 120);

    // Check existing record BEFORE persisting any uploaded image to disk
    $existing = executeQuery(
        'SELECT id_laporan, id_relawan, media_path, thumbnail_path, media_type, media_size, face_detection_status
         FROM tb_laporan WHERE client_analysis_id = ? LIMIT 1',
        [$clientAnalysisId]
    )->fetch();

    if ($existing) {
        if (!$isAuthenticated) {
            sendResponse(false, 'Authentication required to update an existing report.', null, 401);
        }
        $isOwner = $actorId !== null
            && $existing['id_relawan'] !== null
            && hash_equals((string) $existing['id_relawan'], $actorId);
        if (!$isOperator && !$isOwner) {
            sendResponse(false, 'Forbidden: you do not have permission to modify this report.', null, 403);
        }
    } elseif (!$isAuthenticated && !$allowAnonymousInsert) {
        sendResponse(false, 'Authentication required to submit mobile visual reports.', null, 401);
    }

    // Optional photo upload
    $mediaType = 'none';
    $mediaPath = null;
    $thumbnailPath = null;
    $mediaSize = null;
    $faceStatus = 'not_applicable';

    if (isset($_FILES['image']) && ($_FILES['image']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
        $stored = validateAndStoreUpload($_FILES['image'], REPORTS_UPLOAD_PATH, false);
        $mediaType = $stored['media_type'];
        $mediaPath = $stored['relative_path'];
        $mediaSize = $stored['size'];
        $faceStatus = 'pending';

        $thumbName = 'thumb_' . pathinfo($stored['filename'], PATHINFO_FILENAME) . '.jpg';
        $thumbFull = THUMBNAILS_UPLOAD_PATH . '/' . $thumbName;
        if (createImageThumbnail($stored['full_path'], $thumbFull, 320)) {
            $thumbnailPath = 'uploads/reports/thumbnails/' . $thumbName;
        }
    }

    if ($actorId !== null) {
        $exists = executeQuery('SELECT 1 FROM tb_relawan WHERE id_relawan = ? LIMIT 1', [$actorId])->fetchColumn();
        if (!$exists) {
            $actorId = null;
        }
    }

    if ($existing) {
        $reportId = (int) $existing['id_laporan'];
        executeQuery(
            'UPDATE tb_laporan
             SET kategori = ?, `what` = ?, `where` = ?, `when` = ?, `who` = ?, `why` = ?, `how` = ?,
                 latitude = ?, longitude = ?,
                 media_type = COALESCE(?, media_type),
                 media_path = COALESCE(?, media_path),
                 thumbnail_path = COALESCE(?, thumbnail_path),
                 media_size = COALESCE(?, media_size),
                 processed_media_path = CASE WHEN ? IS NOT NULL THEN NULL ELSE processed_media_path END,
                 face_detection_status = CASE WHEN ? IS NOT NULL THEN "pending" ELSE face_detection_status END,
                 visual_analysis_json = ?, user_notes = COALESCE(?, user_notes),
                 device_info = ?, language = ?, urgency_level = ?
             WHERE id_laporan = ?',
            [
                $kategori,
                $what,
                $where,
                $when,
                $who,
                $why,
                $how,
                $lat,
                $lng,
                $mediaPath ? $mediaType : null,
                $mediaPath,
                $thumbnailPath,
                $mediaSize,
                $mediaPath,
                $mediaPath,
                $visualBundle,
                $userNotes !== '' ? $userNotes : null,
                $deviceInfo !== '' ? $deviceInfo : null,
                $language,
                $urgency,
                $reportId,
            ]
        );
    } else {
        executeQuery(
            'INSERT INTO tb_laporan
             (client_analysis_id, id_relawan, tanggal, jam, kategori, `what`, `where`, `when`, `who`, `why`, `how`,
              latitude, longitude, media_type, media_path, thumbnail_path, media_size,
              face_detection_status, visual_analysis_json, user_notes, device_info, language,
              reporter_type, urgency_level, verification_status, source, status, keterangan)
             VALUES
             (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?,
              ?, ?, ?, ?, ?, ?,
              ?, ?, ?, ?, ?,
              ?, ?, "Unverified", "mobile_visual_ai", "Proses", "Synced from CivicSense Mobile Visual AI")',
            [
                $clientAnalysisId,
                $actorId,
                $tanggal,
                $jam,
                $kategori,
                $what,
                $where,
                $when,
                $who,
                $why,
                $how,
                $lat,
                $lng,
                $mediaType,
                $mediaPath,
                $thumbnailPath,
                $mediaSize,
                $faceStatus,
                $visualBundle,
                $userNotes !== '' ? $userNotes : null,
                $deviceInfo !== '' ? $deviceInfo : null,
                $language,
                $actorId ? 'volunteer' : 'citizen',
                $urgency,
            ]
        );
        $reportId = (int) getLastInsertId();
    }

    logActivity($actorId, 'sync_visual_analysis', "Synced Visual AI analysis $clientAnalysisId -> Report #$reportId");

    sendResponse(true, 'Visual AI analysis synced to CivicSense Command Center.', [
        'id_laporan' => $reportId,
        'client_analysis_id' => $clientAnalysisId,
        'kategori' => $kategori,
        'urgency_level' => $urgency,
        'media_url' => $mediaPath ? (APP_URL . '/' . $mediaPath) : null,
        'face_detection_status' => $faceStatus,
    ], $existing ? 200 : 201);
} catch (InvalidArgumentException $e) {
    sendResponse(false, $e->getMessage(), null, 400);
} catch (Throwable $e) {
    handleError('Failed to sync Visual AI analysis.', 500, $e);
}
