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
    // Atomically claim pending/stale jobs with FOR UPDATE SKIP LOCKED so concurrent workers never duplicate work
    $claimedRows = runInTransaction(static function (PDO $pdo) use ($limit): array {
        $stmt = $pdo->prepare(
            'SELECT id_laporan, media_path, source, tanggal, jam
             FROM tb_laporan
             WHERE media_type = "image"
               AND media_path IS NOT NULL
               AND media_path <> ""
               AND (processed_media_path IS NULL OR processed_media_path = "")
               AND (
                   face_detection_status IN ("pending", "error")
                   OR (face_detection_status = "processing" AND updated_at < DATE_SUB(NOW(), INTERVAL 10 MINUTE))
               )
             ORDER BY id_laporan ASC
             LIMIT ?
             FOR UPDATE SKIP LOCKED'
        );
        $stmt->bindValue(1, $limit, PDO::PARAM_INT);
        $stmt->execute();
        $rows = $stmt->fetchAll();

        if (!empty($rows)) {
            $ids = array_map(static fn($r) => (int) $r['id_laporan'], $rows);
            $placeholders = implode(',', array_fill(0, count($ids), '?'));
            $upd = $pdo->prepare(
                "UPDATE tb_laporan
                 SET face_detection_status = 'processing', updated_at = NOW()
                 WHERE id_laporan IN ($placeholders)"
            );
            $upd->execute($ids);
        }

        return $rows;
    });

    $items = [];
    $invalidIds = [];
    foreach ($claimedRows as $row) {
        $fullPath = WEB_ROOT_PATH . '/' . ltrim((string) $row['media_path'], '/');
        if (is_file($fullPath) && @getimagesize($fullPath) !== false) {
            $items[] = [
                'id_laporan' => (int) $row['id_laporan'],
                'media_path' => $row['media_path'],
                'full_url' => APP_URL . '/' . ltrim((string) $row['media_path'], '/'),
                'source' => $row['source'],
            ];
        } else {
            $invalidIds[] = (int) $row['id_laporan'];
        }
    }

    if (!empty($invalidIds)) {
        $placeholders = implode(',', array_fill(0, count($invalidIds), '?'));
        executeQuery(
            "UPDATE tb_laporan SET face_detection_status = 'error' WHERE id_laporan IN ($placeholders)",
            $invalidIds
        );
    }

    sendResponse(true, 'Pending images claimed successfully.', [
        'count' => count($items),
        'images' => $items,
    ]);
} catch (Throwable $e) {
    handleError('Failed to retrieve pending images.', 500, $e);
}
