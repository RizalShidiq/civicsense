<?php
/**
 * CivicSense WhatsApp AI Integration Helpers
 * - Env-driven Fonnte messaging client
 * - Env-driven Gemini 5W+1H extraction with key rotation
 * - SSRF-protected media downloader
 * - Unified parameterized report persistence
 */

require_once dirname(__DIR__) . '/config/database.php';

function sendFonnteMessage(string $target, string $message): bool
{
    $token = (string) env('FONNTE_API_TOKEN', '');
    if ($token === '' || $target === '' || $message === '') {
        return false;
    }

    $ch = curl_init('https://api.fonnte.com/send');
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POST => true,
        CURLOPT_TIMEOUT => 20,
        CURLOPT_HTTPHEADER => [
            'Authorization: ' . $token,
        ],
        CURLOPT_POSTFIELDS => [
            'target' => $target,
            'message' => $message,
        ],
    ]);

    $response = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $curlErr = curl_error($ch);
    curl_close($ch);

    if ($curlErr || $httpCode < 200 || $httpCode >= 300) {
        error_log("[CivicSense WA] Fonnte send failed ($httpCode): $curlErr $response");
        return false;
    }
    return true;
}

function downloadSafeWebhookMedia(string $url): ?array
{
    if (!isSafeExternalUrl($url)) {
        error_log('[CivicSense WA] Blocked unsafe/SSRF media URL.');
        return null;
    }

    $tmpFile = tempnam(sys_get_temp_dir(), 'cs_wa_');
    if ($tmpFile === false) {
        return null;
    }

    $fp = fopen($tmpFile, 'wb');
    if (!$fp) {
        @unlink($tmpFile);
        return null;
    }

    $ch = curl_init($url);
    curl_setopt_array($ch, [
        CURLOPT_FILE => $fp,
        CURLOPT_FOLLOWLOCATION => false, // Prevent redirect-based SSRF
        CURLOPT_TIMEOUT => 25,
        CURLOPT_SSL_VERIFYPEER => true,
        CURLOPT_MAXFILESIZE => 25 * 1024 * 1024,
    ]);
    $ok = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);
    fclose($fp);

    if (!$ok || $httpCode < 200 || $httpCode >= 300 || filesize($tmpFile) <= 0) {
        @unlink($tmpFile);
        return null;
    }

    try {
        $stored = validateAndStoreUpload([
            'name' => 'whatsapp_media',
            'tmp_name' => $tmpFile,
            'error' => UPLOAD_ERR_OK,
            'size' => filesize($tmpFile),
        ], REPORTS_UPLOAD_PATH, true);

        $thumbnailPath = null;
        if ($stored['media_type'] === 'image') {
            $thumbName = 'thumb_' . pathinfo($stored['filename'], PATHINFO_FILENAME) . '.jpg';
            $thumbFull = THUMBNAILS_UPLOAD_PATH . '/' . $thumbName;
            if (createImageThumbnail($stored['full_path'], $thumbFull, 320)) {
                $thumbnailPath = 'uploads/reports/thumbnails/' . $thumbName;
            }
        }
        $stored['thumbnail_path'] = $thumbnailPath;
        return $stored;
    } catch (Throwable $e) {
        error_log('[CivicSense WA] Rejected media file: ' . $e->getMessage());
        if (is_file($tmpFile)) {
            @unlink($tmpFile);
        }
        return null;
    }
}

function callGeminiForWhatsApp(string $userMessage, string $senderName, string $senderNumber): ?array
{
    $apiKey = getGeminiApiKey();
    if ($apiKey === null) {
        error_log('[CivicSense WA] GEMINI_API_KEYS is not configured.');
        return null;
    }

    $templatePath = __DIR__ . '/prompt_template.txt';
    $template = is_file($templatePath) ? (string) file_get_contents($templatePath) : '';
    $prompt = str_replace(
        ['{{NAMA_PENGGUNA}}', '{{NOMOR_PENGIRIM}}'],
        [$senderName, $senderNumber],
        $template
    );
    $prompt .= "\n\nCitizen Message:\n" . $userMessage;

    $payload = [
        'contents' => [
            ['parts' => [['text' => $prompt]]],
        ],
        'generationConfig' => [
            'temperature' => 0.2,
            'maxOutputTokens' => 1024,
            'responseMimeType' => 'application/json',
        ],
    ];

    $ch = curl_init(getGeminiEndpoint());
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POST => true,
        CURLOPT_TIMEOUT => 30,
        CURLOPT_HTTPHEADER => [
            'Content-Type: application/json',
            'x-goog-api-key: ' . $apiKey,
        ],
        CURLOPT_POSTFIELDS => json_encode($payload),
    ]);

    $raw = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($httpCode < 200 || $httpCode >= 300 || !$raw) {
        error_log("[CivicSense WA] Gemini API error ($httpCode)");
        return null;
    }

    $decoded = json_decode($raw, true);
    $text = $decoded['candidates'][0]['content']['parts'][0]['text'] ?? '';
    $text = preg_replace('/^```(?:json)?\s*|\s*```$/m', '', trim((string) $text));
    $parsed = json_decode((string) $text, true);

    return is_array($parsed) ? $parsed : null;
}

function saveWhatsAppReport(array $analysis, ?array $mediaInfo = null): int
{
    $what = sanitizeText($analysis['what'] ?? '', 2000);
    $where = sanitizeText($analysis['where'] ?? '', 500);
    $when = sanitizeText($analysis['when'] ?? date('Y-m-d H:i'), 255);
    $who = sanitizeText($analysis['who'] ?? 'Warga Pelapor', 500);
    $why = sanitizeText($analysis['why'] ?? '', 1000);
    $how = sanitizeText($analysis['how'] ?? '', 1000);
    $topik = sanitizeText($analysis['topik'] ?? 'Umum', 80);
    $urgency = sanitizeText($analysis['urgency_level'] ?? 'Menengah', 20);
    if (!in_array($urgency, ['Rendah', 'Menengah', 'Tinggi', 'Kritis'], true)) {
        $urgency = 'Menengah';
    }

    $mediaType = $mediaInfo['media_type'] ?? 'none';
    $mediaPath = $mediaInfo['relative_path'] ?? null;
    $thumbPath = $mediaInfo['thumbnail_path'] ?? null;
    $mediaSize = $mediaInfo['size'] ?? null;
    $faceStatus = ($mediaType === 'image') ? 'pending' : 'not_applicable';

    executeQuery(
        'INSERT INTO tb_laporan
         (id_relawan, tanggal, jam, kategori, `what`, `where`, `when`, `who`, `why`, `how`,
          media_type, media_path, thumbnail_path, media_size, face_detection_status,
          reporter_type, urgency_level, verification_status, source, status, keterangan)
         VALUES
         (NULL, CURDATE(), CURTIME(), ?, ?, ?, ?, ?, ?, ?,
          ?, ?, ?, ?, ?,
          "citizen", ?, "Unverified", "whatsapp_webhook", "Proses", "Via WhatsApp AI Pipeline")',
        [
            $topik,
            $what,
            $where,
            $when,
            $who,
            $why,
            $how,
            $mediaType,
            $mediaPath,
            $thumbPath,
            $mediaSize,
            $faceStatus,
            $urgency,
        ]
    );

    return (int) getLastInsertId();
}
