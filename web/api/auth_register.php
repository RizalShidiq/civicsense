<?php
/**
 * POST /api/auth_register.php
 * Registers a new citizen volunteer in unified tb_relawan with bcrypt hashing.
 */

require_once dirname(__DIR__) . '/config/database.php';

handlePreflightIfOptions();
enforceRateLimit('api_register', 10, 60);

if (($_SERVER['REQUEST_METHOD'] ?? '') !== 'POST') {
    sendResponse(false, 'Method not allowed. Use POST.', null, 405);
}

$input = json_decode((string) file_get_contents('php://input'), true);
if (!is_array($input)) {
    $input = $_POST;
}

$nama = sanitizeText($input['nama_relawan'] ?? $input['name'] ?? '', 100);
$username = sanitizeText($input['username'] ?? '', 50);
$email = trim((string) ($input['email'] ?? ''));
$password = (string) ($input['password'] ?? '');
$phone = sanitizeText($input['no_telepon'] ?? $input['telepon'] ?? $input['phone'] ?? '', 25);
$nik = preg_replace('/\D/', '', (string) ($input['nik'] ?? ''));
$alamat = sanitizeText($input['alamat'] ?? '', 500);
$gender = sanitizeText($input['jenis_kelamin'] ?? '', 15);
$dob = trim((string) ($input['tanggal_lahir'] ?? ''));

if ($nama === '' || $username === '' || $password === '') {
    sendResponse(false, 'Name, username, and password are required.', null, 400);
}
if (!preg_match('/^[a-zA-Z0-9._-]{3,50}$/', $username)) {
    sendResponse(false, 'Username must be 3-50 characters (letters, numbers, dot, underscore, hyphen).', null, 400);
}
if (strlen($password) < 8) {
    sendResponse(false, 'Password must be at least 8 characters long.', null, 400);
}
if ($email !== '' && !filter_var($email, FILTER_VALIDATE_EMAIL)) {
    sendResponse(false, 'Invalid email format.', null, 400);
}
if ($nik !== '' && strlen($nik) !== 16) {
    sendResponse(false, 'NIK must be exactly 16 numeric digits if provided.', null, 400);
}
if ($gender !== '' && !in_array($gender, ['Laki-laki', 'Perempuan', 'Lainnya'], true)) {
    $gender = null;
}
if ($dob !== '' && !preg_match('/^\d{4}-\d{2}-\d{2}$/', $dob)) {
    $dob = null;
}

try {
    // Ensure unique username and email
    $dup = executeQuery(
        'SELECT id_relawan FROM tb_relawan WHERE username = ? OR (? <> "" AND email = ?) LIMIT 1',
        [$username, $email, $email]
    )->fetch();
    if ($dup) {
        sendResponse(false, 'Username or email is already registered.', null, 409);
    }

    // Generate collision-free volunteer ID
    $idRelawan = 'RLA' . date('ym') . strtoupper(bin2hex(random_bytes(3)));
    $passwordHash = password_hash($password, PASSWORD_BCRYPT);

    executeQuery(
        'INSERT INTO tb_relawan
         (id_relawan, nik, nama_relawan, tanggal_lahir, jenis_kelamin, alamat, no_telepon, email, username, password_hash, role, is_active, is_verified)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, "volunteer", 1, 0)',
        [
            $idRelawan,
            $nik !== '' ? $nik : null,
            $nama,
            $dob !== '' ? $dob : null,
            $gender !== '' ? $gender : null,
            $alamat !== '' ? $alamat : null,
            $phone !== '' ? $phone : null,
            $email !== '' ? $email : null,
            $username,
            $passwordHash,
        ]
    );

    logActivity($idRelawan, 'api_register', 'New volunteer registered via Mobile API');

    $token = issueApiToken([
        'sub' => $idRelawan,
        'name' => $nama,
        'role' => 'Relawan',
        'account_type' => 'volunteer',
    ]);

    sendResponse(true, 'Volunteer registered successfully.', [
        'token' => $token,
        'token_type' => 'Bearer',
        'user' => [
            'id' => $idRelawan,
            'name' => $nama,
            'username' => $username,
            'email' => $email !== '' ? $email : null,
            'role' => 'Relawan',
        ],
    ], 201);
} catch (Throwable $e) {
    handleError('Registration failed due to a server error.', 500, $e);
}
