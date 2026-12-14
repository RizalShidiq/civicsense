<?php
/**
 * CivicSense PHP Backend Security Unit Tests
 * Run: php tests/php_security_tests.php
 */

declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit('CLI only.');
}

// Inject deterministic test secret before loading config
putenv('APP_ENV=testing');
putenv('APP_SECRET=' . str_repeat('a', 64));

require_once dirname(__DIR__) . '/web/config/app.php';

$passed = 0;
$failed = 0;

function assertTrue(bool $cond, string $label): void
{
    global $passed, $failed;
    if ($cond) {
        $passed++;
        echo "[PASS] $label\n";
    } else {
        $failed++;
        echo "[FAIL] $label\n";
    }
}

// 1. Bearer JWT-style HMAC token round-trip, tamper rejection & expiry
$token = issueApiToken(['sub' => 'RLA001', 'role' => 'Relawan', 'account_type' => 'volunteer'], 300);
$claims = verifyApiToken($token);
assertTrue(is_array($claims) && ($claims['sub'] ?? '') === 'RLA001', 'Valid Bearer token verifies cleanly');

$tampered = $token . 'x';
assertTrue(verifyApiToken($tampered) === null, 'Tampered Bearer token is rejected');

$expired = issueApiToken(['sub' => 'RLA001'], -10);
assertTrue(verifyApiToken($expired) === null, 'Expired Bearer token is rejected');

$noneHeader = base64UrlEncode(json_encode(['alg' => 'none', 'typ' => 'JWT']));
$fakePayload = base64UrlEncode(json_encode(['sub' => 'USR001', 'role' => 'Admin', 'exp' => time() + 600]));
$fakeSig = base64UrlEncode(hash_hmac('sha256', "$noneHeader.$fakePayload", getAppSecret(), true));
assertTrue(verifyApiToken("$noneHeader.$fakePayload.$fakeSig") === null, 'Non-HS256 alg header is rejected');

// 2. SSRF URL guard (IPv4 private, loopback, metadata, IPv6 loopback, non-HTTP schemes)
$unsafeUrls = [
    'http://localhost/admin',
    'http://127.0.0.1/secret',
    'http://169.254.169.254/latest/meta-data/',
    'http://10.0.0.5/internal',
    'http://192.168.1.1/',
    'http://[::1]/secret',
    'http://service.internal/api',
    'http://printer.local/',
    'file:///etc/passwd',
    'gopher://127.0.0.1:6379/',
];
foreach ($unsafeUrls as $badUrl) {
    assertTrue(!isSafeExternalUrl($badUrl), "SSRF blocks unsafe URL: $badUrl");
}

// 3. Atomic rate limiter enforcement
$bucket = 'unit_test_' . bin2hex(random_bytes(6));
$r1 = checkRateLimit($bucket, 2, 60, '198.51.100.1');
$r2 = checkRateLimit($bucket, 2, 60, '198.51.100.1');
$r3 = checkRateLimit($bucket, 2, 60, '198.51.100.1');
assertTrue($r1['allowed'] === true && $r2['allowed'] === true, 'Rate limiter allows requests within limit');
assertTrue($r3['allowed'] === false && $r3['retry_after'] >= 1, 'Rate limiter blocks requests over limit with retry_after');

// 4. XSS escaping and PII NIK masking
assertTrue(
    e('<script>alert("x")</script>') === '&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt;',
    'HTML escaping neutralizes script tags'
);
assertTrue(maskNik('3174000000000001') === '3174********0001', 'maskNik masks middle 8 digits of 16-digit NIK');
assertTrue(maskNik('') === '-', 'maskNik handles empty input safely');

// 5. Service API key fail-closed validation
assertTrue(!isValidServiceKey('', 'production'), 'Empty service key is rejected');
assertTrue(!isValidServiceKey('replace-with-strong-random-key-at-least-32-chars', 'production'), 'Placeholder service key is rejected in production');
assertTrue(!isValidServiceKey('short-key-123', 'production'), 'Short service key (<32 chars) is rejected in production');
assertTrue(isValidServiceKey(str_repeat('k', 32), 'production'), 'Strong 32-char service key is accepted in production');

echo "\nSummary: $passed passed, $failed failed.\n";
exit($failed > 0 ? 1 : 0);
