<?php
/**
 * POST /api/auth_login.php
 * Authenticates a volunteer (tb_relawan) or operator (tb_user) and returns
 * a stateless HMAC-SHA256 Bearer token for subsequent Mobile API calls.
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_login', 20, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

$input = json_decode((string) file_get_contents('php://input'), true);
if (!is_array($input)) {
    $input = $_POST;
}

$username = trim((string) ($input['username'] ?? ''));
$password = (string) ($input['password'] ?? '');

if ($username === '' || $password === '') {
    sendResponse(false, 'Username/email and password are required.', null, 400);
}

// Per-account rate limit prevents distributed credential stuffing against a single account
enforceRateLimit('api_login_account', 15, 60, strtolower($username));

try {
    // 1. Check volunteers table first
    $stmt = executeQuery(
        'SELECT id_relawan, nama_relawan, username, email, no_telepon, role, is_active, is_verified, password_hash
         FROM tb_relawan
         WHERE (username = ? OR email = ?)
         LIMIT 1',
        [$username, $username]
    );
    $volunteer = $stmt->fetch();

    if ($volunteer && (int) $volunteer['is_active'] === 1 && password_verify($password, (string) $volunteer['password_hash'])) {
        executeQuery('UPDATE tb_relawan SET last_login = NOW() WHERE id_relawan = ?', [$volunteer['id_relawan']]);
        logActivity($volunteer['id_relawan'], 'api_login', 'Volunteer authenticated via Mobile API');

        $token = issueApiToken([
            'sub' => $volunteer['id_relawan'],
            'name' => $volunteer['nama_relawan'],
            'role' => 'Relawan',
            'account_type' => 'volunteer',
        ]);

        sendResponse(true, 'Login successful.', [
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => [
                'id' => $volunteer['id_relawan'],
                'name' => $volunteer['nama_relawan'],
                'username' => $volunteer['username'],
                'email' => $volunteer['email'],
                'phone' => $volunteer['no_telepon'],
                'role' => 'Relawan',
                'is_verified' => (bool) $volunteer['is_verified'],
            ],
        ]);
    }

    // 2. Fallback to operators table (Admin / Staf / Pimpinan)
    $stmtOp = executeQuery(
        'SELECT id_user, nama_user, username, email, telepon, level, status, password_hash
         FROM tb_user
         WHERE (username = ? OR email = ?)
         LIMIT 1',
        [$username, $username]
    );
    $operator = $stmtOp->fetch();

    if ($operator && $operator['status'] === 'Aktif' && password_verify($password, (string) $operator['password_hash'])) {
        executeQuery('UPDATE tb_user SET last_login = NOW() WHERE id_user = ?', [$operator['id_user']]);
        logActivity($operator['id_user'], 'api_login', 'Operator authenticated via Mobile API');

        $token = issueApiToken([
            'sub' => $operator['id_user'],
            'name' => $operator['nama_user'],
            'role' => $operator['level'],
            'account_type' => 'operator',
        ]);

        sendResponse(true, 'Login successful.', [
            'token' => $token,
            'token_type' => 'Bearer',
            'user' => [
                'id' => $operator['id_user'],
                'name' => $operator['nama_user'],
                'username' => $operator['username'],
                'email' => $operator['email'],
                'phone' => $operator['telepon'],
                'role' => $operator['level'],
                'is_verified' => true,
            ],
        ]);
    }

    sendResponse(false, 'Invalid credentials or inactive account.', null, 401);
} catch (Throwable $e) {
    handleError('Authentication failed due to a server error.', 500, $e);
}
