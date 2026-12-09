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

$expectedSecret = (string) env('WHATSAPP_WEBHOOK_SECRET', '');
if ($expectedSecret !== '') {
    $providedSecret = (string) ($_SERVER['HTTP_X_WEBHOOK_SECRET'] ?? $_GET['secret'] ?? '');
    if ($providedSecret === '' || !hash_equals($expectedSecret, $providedSecret)) {
        sendResponse(false, 'Invalid webhook secret.', null, 401);
    }
}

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

try {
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

    if (is_array($aiResult)) {
        if (!empty($aiResult['is_image_report'])) {
            $waStatus = 'Pending';
            $replyText = (string) ($aiResult['reply'] ?? $replyText);
        } elseif (!empty($aiResult['security_analysis']['is_spam'])) {
            $waStatus = 'Spam';
            $replyText = 'Pesan Anda terdeteksi bukan sebagai laporan layanan publik.';
        } elseif (!empty($aiResult['report_analysis']['is_valid'])) {
            $reportId = saveWhatsAppReport($aiResult['report_analysis'], $mediaInfo);
            $waStatus = 'Valid';
            $replyText = (string) ($aiResult['report_analysis']['reply']
                ?? "Laporan #$reportId berhasil dicatat. Terima kasih atas partisipasi Anda.");
        } else {
            $waStatus = 'Invalid';
            $replyText = (string) ($aiResult['report_analysis']['reply']
                ?? 'Mohon lengkapi detail APA kejadiannya dan DI MANA lokasinya agar laporan dapat diproses.');
        }
    }

    // Log WhatsApp message AFTER saveWhatsAppReport() so id_laporan is linked!
    executeQuery(
        'INSERT INTO tb_wa
         (id_laporan, tanggal, jam, nama_wa, no_hp, pesan_type, pesan, media_path, status, keterangan)
         VALUES (?, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, ?, ?)',
        [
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

    sendFonnteMessage($sender, $replyText);

    sendResponse(true, 'Webhook processed.', [
        'id_laporan' => $reportId,
        'status' => $waStatus,
        'reply' => $replyText,
    ]);
} catch (Throwable $e) {
    handleError('Failed to process WhatsApp webhook.', 500, $e);
}
