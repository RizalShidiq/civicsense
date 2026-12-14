<?php
/**
 * POST /whatsapp/webhook.php
 * Hardened Fonnte WhatsApp Webhook for CivicSense 5W+1H AI Triage.
 *
 * Security & Bug Fixes over legacy aiwa/webhook.php:
 * - POST-only + verifies shared WHATSAPP_WEBHOOK_SECRET (header or query param)
 * - SSRF-safe media download with strict MIME validation
 * - Persists tb_laporan FIRST so tb_wa.id_laporan is accurately linked (fixes NULL FK bug)
 * - Properly handles `is_image_report` short-caption prompts
 */

require_once __DIR__ . '/functions.php';

enforceRateLimit('whatsapp_webhook', 60, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

// Fail-closed shared secret verification via header only (never via URL query string)
requireServiceKey('X-Webhook-Secret', 'WHATSAPP_WEBHOOK_SECRET');

$rawBody = (string) file_get_contents('php://input');
$data = json_decode($rawBody, true);
if (!is_array($data)) {
    $data = $_POST;
}

$sender = sanitizeText($data['sender'] ?? '', 30);
$senderName = sanitizeText($data['name'] ?? 'Warga', 100);
$message = sanitizeText($data['message'] ?? '', 4000);
$mediaUrl = trim((string) ($data['url'] ?? ''));

if ($sender === '' || ($message === '' && $mediaUrl === '')) {
    sendResponse(false, 'Sender and message/media are required.', null, 400);
}

$rawExternalId = sanitizeText($data['id'] ?? $data['message_id'] ?? '', 120);
$dedupKey = $rawExternalId !== ''
    ? 'wa_' . $rawExternalId
    : 'wa_hash_' . hash('sha256', $sender . '|' . $message . '|' . $mediaUrl . '|' . floor(time() / 300));

try {
    // Idempotency check before calling external Gemini API or downloading media
    $duplicate = executeQuery(
        'SELECT id_wa, id_laporan, status FROM tb_wa WHERE external_message_id = ? LIMIT 1',
        [$dedupKey]
    )->fetch();
    if ($duplicate) {
        sendResponse(true, 'Duplicate webhook delivery ignored (idempotent).', [
            'id_wa' => (int) $duplicate['id_wa'],
            'id_laporan' => $duplicate['id_laporan'] !== null ? (int) $duplicate['id_laporan'] : null,
            'status' => $duplicate['status'],
            'duplicate' => true,
        ]);
    }

    $mediaInfo = null;
    if ($mediaUrl !== '') {
        $mediaInfo = downloadSafeWebhookMedia($mediaUrl);
    }

    $aiResult = callGeminiForWhatsApp(
        $message !== '' ? $message : '[Photo sent without caption]',
        $senderName,
        $sender
    );

    $reportId = null;
    $waStatus = 'Pending';
    $replyText = 'Terima kasih telah menghubungi CivicSense. Laporan Anda sedang ditinjau oleh petugas.';

    // Persist report + WhatsApp audit log atomically inside a DB transaction
    $persisted = runInTransaction(static function () use ($aiResult, $mediaInfo, $dedupKey, $senderName, $sender, $message, $replyText): array {
        $reportId = null;
        $waStatus = 'Pending';
        $finalReply = $replyText;

        if (is_array($aiResult)) {
            if (!empty($aiResult['is_image_report'])) {
                $waStatus = 'Pending';
                $finalReply = (string) ($aiResult['reply'] ?? $finalReply);
            } elseif (!empty($aiResult['security_analysis']['is_spam'])) {
                $waStatus = 'Spam';
                $finalReply = 'Pesan Anda terdeteksi bukan sebagai laporan layanan publik.';
            } elseif (!empty($aiResult['report_analysis']['is_valid'])) {
                $reportId = saveWhatsAppReport($aiResult['report_analysis'], $mediaInfo);
                $waStatus = 'Valid';
                $finalReply = (string) ($aiResult['report_analysis']['reply']
                    ?? "Laporan #$reportId berhasil dicatat. Terima kasih atas partisipasi Anda.");
            } else {
                $waStatus = 'Invalid';
                $finalReply = (string) ($aiResult['report_analysis']['reply']
                    ?? 'Mohon lengkapi detail APA kejadiannya dan DI MANA lokasinya agar laporan dapat diproses.');
            }
        }

        // Log WhatsApp message AFTER saveWhatsAppReport() so id_laporan is linked atomically
        executeQuery(
            'INSERT INTO tb_wa
             (external_message_id, id_laporan, tanggal, jam, nama_wa, no_hp, pesan_type, pesan, media_path, status, keterangan)
             VALUES (?, ?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, ?, ?)',
            [
                $dedupKey,
                $reportId,
                $senderName,
                $sender,
                $mediaInfo ? $mediaInfo['media_type'] : 'text',
                $message !== '' ? $message : '[Media attachment]',
                $mediaInfo['relative_path'] ?? null,
                $waStatus,
                $reportId ? "Linked to Report #$reportId" : 'Awaiting complete details',
            ]
        );

        return [$reportId, $waStatus, $finalReply];
    });

    [$reportId, $waStatus, $replyText] = $persisted;

    sendFonnteMessage($sender, $replyText);

    sendResponse(true, 'Webhook processed.', [
        'id_laporan' => $reportId,
        'status' => $waStatus,
        'reply' => $replyText,
    ]);
} catch (Throwable $e) {
    handleError('Failed to process WhatsApp webhook.', 500, $e);
}
