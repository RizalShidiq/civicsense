<?php
/**
 * GET /api/privacy/pending_images.php
 * Authenticated worker endpoint returning report images awaiting face-blurring.
 * Requires header: X-Worker-Key: <PRIVACY_WORKER_API_KEY>
 */

require_once dirname(__DIR__, 2) . '/config/database.php';

handlePreflightIfOptions();
requireServiceKey('X-Worker-Key', 'PRIVACY_WORKER_API_KEY');
enforceRateLimit('privacy_worker_poll', 120, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    sendResponse(false, 'Method not allowed. Use GET.', null, 405);
}

$limit = max(1, min(50, (int) ($_GET['limit'] ?? 20)));

try {
    $pdo = Database::getConnection();
    $stmt = $pdo->prepare(
        'SELECT id_laporan, media_path, source, tanggal, jam
         FROM tb_laporan
         WHERE media_type = "image"
           AND media_path IS NOT NULL
           AND media_path <> ""
           AND (processed_media_path IS NULL OR processed_media_path = "")
           AND face_detection_status IN ("pending", "error")
         ORDER BY id_laporan ASC
         LIMIT ?'
    );
    $stmt->bindValue(1, $limit, PDO::PARAM_INT);
    $stmt->execute();

    $items = [];
    foreach ($stmt->fetchAll() as $row) {
        $fullPath = WEB_ROOT_PATH . '/' . ltrim((string) $row['media_path'], '/');
        if (is_file($fullPath) && @getimagesize($fullPath) !== false) {
            $items[] = [
                'id_laporan' => (int) $row['id_laporan'],
                'media_path' => $row['media_path'],
                'full_url' => APP_URL . '/' . ltrim((string) $row['media_path'], '/'),
                'source' => $row['source'],
            ];
        }
    }

    sendResponse(true, 'Pending images fetched successfully.', [
        'count' => count($items),
        'images' => $items,
    ]);
} catch (Throwable $e) {
    handleError('Failed to retrieve pending images.', 500, $e);
}
