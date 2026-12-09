<?php
/**
 * POST /api/privacy/upload_blurred.php
 * Authenticated worker endpoint accepting face-blurred output images (multipart or base64 JSON).
 * Security fixes over legacy api_upload_py.php:
 * - Requires X-Worker-Key authentication
 * - Strictly validates image MIME type via finfo + getimagesize() (prevents .php RCE)
 * - Verifies original_media_path match via prepared statements
 */

require_once dirname(__DIR__, 2) . '/config/database.php';

handlePreflightIfOptions();
requireServiceKey('X-Worker-Key', 'PRIVACY_WORKER_API_KEY');
enforceRateLimit('privacy_worker_upload', 120, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

try {
    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    $isJson = stripos($contentType, 'application/json') !== false;
    $input = $isJson ? (json_decode((string) file_get_contents('php://input'), true) ?: []) : $_POST;

    $recordId = (int) ($input['record_id'] ?? $input['id_laporan'] ?? 0);
    $originalPath = trim((string) ($input['original_media_path'] ?? ''));
    $hasFaces = isset($input['has_faces']) ? filter_var($input['has_faces'], FILTER_VALIDATE_BOOLEAN) : true;
    $workerError = sanitizeText($input['error'] ?? '', 500);

    if ($recordId <= 0) {
        sendResponse(false, 'Valid record_id is required.', null, 400);
    }

    $row = executeQuery(
        'SELECT id_laporan, media_path FROM tb_laporan WHERE id_laporan = ? LIMIT 1',
        [$recordId]
    )->fetch();

    if (!$row) {
        sendResponse(false, 'Report record not found.', null, 404);
    }
    if ($originalPath !== '' && $row['media_path'] !== $originalPath) {
        sendResponse(false, 'original_media_path does not match database record.', null, 409);
    }

    if ($workerError !== '') {
        executeQuery(
            'UPDATE tb_laporan SET face_detection_status = "error" WHERE id_laporan = ?',
            [$recordId]
        );
        sendResponse(true, 'Marked face processing status as error.', ['id_laporan' => $recordId]);
    }

    if (!$hasFaces) {
        executeQuery(
            'UPDATE tb_laporan SET face_detection_status = "no_faces" WHERE id_laporan = ?',
            [$recordId]
        );
        sendResponse(true, 'No faces detected; status updated.', [
            'id_laporan' => $recordId,
            'face_detection_status' => 'no_faces',
        ]);
    }

    $stored = null;
    if (!$isJson && isset($_FILES['processed_image'])) {
        $stored = validateAndStoreUpload($_FILES['processed_image'], PROCESSED_UPLOAD_PATH, false);
    } elseif (!empty($input['processed_image_base64'])) {
        $rawB64 = preg_replace('/^data:image\/[a-zA-Z0-9+.-]+;base64,/', '', (string) $input['processed_image_base64']);
        $binary = base64_decode((string) $rawB64, true);
        if ($binary === false || strlen($binary) === 0 || strlen($binary) > UPLOAD_MAX_SIZE) {
            throw new InvalidArgumentException('Invalid or oversized base64 image payload.');
        }

        $tmpFile = tempnam(sys_get_temp_dir(), 'cs_blur_');
        if ($tmpFile === false) {
            throw new RuntimeException('Failed to allocate temporary file.');
        }
        file_put_contents($tmpFile, $binary);

        try {
            $stored = validateAndStoreUpload([
                'name' => 'blurred.jpg',
                'tmp_name' => $tmpFile,
                'error' => UPLOAD_ERR_OK,
                'size' => strlen($binary),
            ], PROCESSED_UPLOAD_PATH, false);
        } finally {
            if (is_file($tmpFile)) {
                @unlink($tmpFile);
            }
        }
    } else {
        sendResponse(false, 'Either processed_image file or processed_image_base64 is required.', null, 400);
    }

    executeQuery(
        'UPDATE tb_laporan
         SET processed_media_path = ?, face_detection_status = "faces_blurred"
         WHERE id_laporan = ?',
        [$stored['relative_path'], $recordId]
    );

    logActivity('privacy_worker', 'face_blur_complete', "Stored face-blurred image for Report #$recordId");

    sendResponse(true, 'Face-blurred image uploaded and linked.', [
        'id_laporan' => $recordId,
        'processed_media_path' => $stored['relative_path'],
        'processed_media_url' => APP_URL . '/' . $stored['relative_path'],
        'face_detection_status' => 'faces_blurred',
    ]);
} catch (InvalidArgumentException $e) {
    sendResponse(false, $e->getMessage(), null, 400);
} catch (Throwable $e) {
    handleError('Failed to process blurred image upload.', 500, $e);
}
