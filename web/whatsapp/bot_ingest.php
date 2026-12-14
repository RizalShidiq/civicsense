<?php
/**
 * POST /whatsapp/bot_ingest.php
 * Authenticated ingestion endpoint for external WhatsApp bots (replaces legacy api/apinyawa/*).
 * Requires header: X-API-Key: <BOT_INGEST_API_KEY>
 */

require_once __DIR__ . '/functions.php';

handlePreflightIfOptions();
requireServiceKey('X-API-Key', 'BOT_INGEST_API_KEY');
enforceRateLimit('bot_ingest', 60, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

try {
    $contentType = $_SERVER['CONTENT_TYPE'] ?? '';
    $isJson = stripos($contentType, 'application/json') !== false;
    $input = $isJson ? (json_decode((string) file_get_contents('php://input'), true) ?: []) : $_POST;

    $analysis = $input['gemini_analysis'] ?? $input;
    if (is_string($analysis)) {
        $analysis = json_decode($analysis, true) ?: [];
    }

    if (empty($analysis['what']) || empty($analysis['where'])) {
        sendResponse(false, 'Structured fields "what" and "where" are required.', null, 400);
    }

    $mediaInfo = null;
    if (!$isJson && isset($_FILES['file']) && ($_FILES['file']['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_NO_FILE) {
        $mediaInfo = validateAndStoreUpload($_FILES['file'], REPORTS_UPLOAD_PATH, true);
        if ($mediaInfo['media_type'] === 'image') {
            $thumbName = 'thumb_' . pathinfo($mediaInfo['filename'], PATHINFO_FILENAME) . '.jpg';
            $thumbFull = THUMBNAILS_UPLOAD_PATH . '/' . $thumbName;
            if (createImageThumbnail($mediaInfo['full_path'], $thumbFull, 320)) {
                $mediaInfo['thumbnail_path'] = 'uploads/reports/thumbnails/' . $thumbName;
            }
        }
    }

    $externalMsgId = sanitizeText($input['external_message_id'] ?? $input['message_id'] ?? '', 120);
    $dedupKey = $externalMsgId !== '' ? 'bot_' . $externalMsgId : null;
    if ($dedupKey !== null) {
        $existingWa = executeQuery(
            'SELECT id_laporan FROM tb_wa WHERE external_message_id = ? LIMIT 1',
            [$dedupKey]
        )->fetch();
        if ($existingWa) {
            sendResponse(true, 'Duplicate bot report ignored (idempotent).', [
                'id_laporan' => $existingWa['id_laporan'] !== null ? (int) $existingWa['id_laporan'] : null,
                'duplicate' => true,
            ], 200);
        }
    }

    $sender = sanitizeText($input['sender'] ?? 'external_bot', 30);
    $senderName = sanitizeText($input['sender_name'] ?? 'WhatsApp Bot User', 100);
    $textMsg = sanitizeText($input['text_message'] ?? ($analysis['what'] ?? ''), 4000);

    $reportId = runInTransaction(static function () use ($analysis, $mediaInfo, $dedupKey, $senderName, $sender, $textMsg): int {
        $reportId = saveWhatsAppReport($analysis, $mediaInfo);

        executeQuery(
            'INSERT INTO tb_wa (external_message_id, id_laporan, tanggal, jam, nama_wa, no_hp, pesan_type, pesan, media_path, status, keterangan)
             VALUES (?, ?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, "Valid", ?)',
            [
                $dedupKey,
                $reportId,
                $senderName,
                $sender,
                $mediaInfo ? $mediaInfo['media_type'] : 'text',
                $textMsg,
                $mediaInfo['relative_path'] ?? null,
                "Ingested via bot API -> Report #$reportId",
            ]
        );

        return $reportId;
    });

    sendResponse(true, 'Bot report ingested successfully.', [
        'id_laporan' => $reportId,
        'media_path' => $mediaInfo['relative_path'] ?? null,
        'thumbnail_path' => $mediaInfo['thumbnail_path'] ?? null,
    ], 201);
} catch (InvalidArgumentException $e) {
    sendResponse(false, $e->getMessage(), null, 400);
} catch (Throwable $e) {
    handleError('Failed to ingest bot report.', 500, $e);
}
