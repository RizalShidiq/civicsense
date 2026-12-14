<?php
/**
 * GET /api/reports.php
 * Authenticated REST endpoint for listing unified reports (Mobile Visual AI, WhatsApp, Web).
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_reports', 60, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'GET') {
    sendResponse(false, 'Method not allowed. Use GET.', null, 405);
}

$claims = requireApiAuth();
$role = (string) ($claims['role'] ?? '');
$sub = (string) ($claims['sub'] ?? '');

$limit = max(1, min(100, (int) ($_GET['limit'] ?? 20)));
$offset = max(0, (int) ($_GET['offset'] ?? 0));
$cursor = isset($_GET['cursor']) && is_numeric($_GET['cursor']) ? (int) $_GET['cursor'] : null;
$source = sanitizeText($_GET['source'] ?? '', 30);
$status = sanitizeText($_GET['status'] ?? '', 30);

try {
    $where = ['1=1'];
    $params = [];

    if ($role === 'Relawan') {
        $where[] = 'id_relawan = ?';
        $params[] = $sub;
    }
    if ($source !== '' && in_array($source, ['mobile_visual_ai', 'mobile_app', 'whatsapp_webhook', 'web_portal'], true)) {
        $where[] = 'source = ?';
        $params[] = $source;
    }
    if ($status !== '' && in_array($status, ['Proses', 'Ditindaklanjuti', 'Selesai', 'Ditolak'], true)) {
        $where[] = 'status = ?';
        $params[] = $status;
    }
    if ($cursor !== null && $cursor > 0) {
        $where[] = 'id_laporan < ?';
        $params[] = $cursor;
    }

    // Fetch limit + 1 to compute has_next without an extra COUNT(*) scan
    $fetchLimit = $limit + 1;
    $sql = 'SELECT id_laporan, client_analysis_id, group_id, tanggal, jam, kategori, `what`, `where`, `when`, `who`, `why`, `how`,
                   latitude, longitude, media_type, media_path, thumbnail_path, processed_media_path,
                   face_detection_status, visual_analysis_json, user_notes, urgency_level, verification_status,
                   source, status, created_at
            FROM tb_laporan
            WHERE ' . implode(' AND ', $where) . '
            ORDER BY id_laporan DESC
            LIMIT ?' . ($cursor === null ? ' OFFSET ?' : '');

    $pdo = Database::getConnection();
    $stmt = $pdo->prepare($sql);
    $idx = 1;
    foreach ($params as $p) {
        $stmt->bindValue($idx++, $p);
    }
    $stmt->bindValue($idx++, $fetchLimit, PDO::PARAM_INT);
    if ($cursor === null) {
        $stmt->bindValue($idx++, $offset, PDO::PARAM_INT);
    }
    $stmt->execute();

    $rows = $stmt->fetchAll();
    $hasNext = count($rows) > $limit;
    if ($hasNext) {
        array_pop($rows);
    }

    foreach ($rows as &$row) {
        $row['visual_analysis'] = $row['visual_analysis_json'] ? json_decode($row['visual_analysis_json'], true) : null;
        unset($row['visual_analysis_json']);
        $row['media_url'] = $row['media_path'] ? APP_URL . '/' . ltrim($row['media_path'], '/') : null;
        $row['processed_media_url'] = $row['processed_media_path'] ? APP_URL . '/' . ltrim($row['processed_media_path'], '/') : null;
    }

    $nextCursor = ($hasNext && !empty($rows)) ? (int) end($rows)['id_laporan'] : null;

    sendResponse(true, 'Reports retrieved successfully.', [
        'count' => count($rows),
        'limit' => $limit,
        'offset' => $cursor === null ? $offset : null,
        'has_next' => $hasNext,
        'next_cursor' => $nextCursor,
        'reports' => $rows,
    ]);
} catch (Throwable $e) {
    handleError('Failed to retrieve reports.', 500, $e);
}
