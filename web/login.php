<?php
/**
 * CivicSense Unified Login (Operators & Volunteers)
 * Security fixes:
 * - 100% parameterized queries (no SQL injection)
 * - bcrypt password_verify() across both tb_user and unified tb_relawan
 * - CSRF verification + session_regenerate_id(true) + rate limiting
 */

require_once __DIR__ . '/config/app.php';

if (isAuthenticated()) {
    header('Location: index.php?mnu=home');
    exit;
}

$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    $ipLimit = checkRateLimit('web_login_ip', 10, 60);
    if (!$ipLimit['allowed']) {
        http_response_code(429);
        $error = 'Too many login attempts. Please wait ' . (int) $ipLimit['retry_after'] . ' seconds before trying again.';
    } elseif (!verifyCsrfToken()) {
        $error = 'Session expired or invalid CSRF token. Please try again.';
    } else {
        $username = trim((string) ($_POST['username'] ?? ''));
        $password = (string) ($_POST['password'] ?? '');

        if ($username === '' || $password === '') {
            $error = 'Please enter both username and password.';
        } else {
            $acctLimit = checkRateLimit('web_login_account', 10, 60, strtolower($username));
            if (!$acctLimit['allowed']) {
                http_response_code(429);
                $error = 'Too many login attempts for this account. Please wait ' . (int) $acctLimit['retry_after'] . ' seconds.';
            } else {
                try {
                    // 1. Check Operator / Staff / Pimpinan (`tb_user`)
                    $stmtUser = executeQuery(
                        'SELECT id_user, nama_user, level, status, password_hash
                         FROM tb_user
                         WHERE (username = ? OR email = ?)
                         LIMIT 1',
                        [$username, $username]
                    );
                    $user = $stmtUser->fetch();

                    if ($user && $user['status'] === 'Aktif' && password_verify($password, (string) $user['password_hash'])) {
                        session_regenerate_id(true);
                        $_SESSION['cid'] = $user['id_user'];
                        $_SESSION['cnama'] = $user['nama_user'];
                        $_SESSION['cstatus'] = $user['level'];

                        executeQuery('UPDATE tb_user SET last_login = NOW() WHERE id_user = ?', [$user['id_user']]);
                        logActivity($user['id_user'], 'web_login', 'Operator signed in to Command Center');

                        header('Location: index.php?mnu=home');
                        exit;
                    }

                    // 2. Check Citizen Volunteer (`tb_relawan` unified schema)
                    $stmtVol = executeQuery(
                        'SELECT id_relawan, nama_relawan, is_active, password_hash
                         FROM tb_relawan
                         WHERE (username = ? OR email = ?)
                         LIMIT 1',
                        [$username, $username]
                    );
                    $vol = $stmtVol->fetch();

                    if ($vol && (int) $vol['is_active'] === 1 && password_verify($password, (string) $vol['password_hash'])) {
                        session_regenerate_id(true);
                        $_SESSION['cid'] = $vol['id_relawan'];
                        $_SESSION['cnama'] = $vol['nama_relawan'];
                        $_SESSION['cstatus'] = 'Relawan';

                        executeQuery('UPDATE tb_relawan SET last_login = NOW() WHERE id_relawan = ?', [$vol['id_relawan']]);
                        logActivity($vol['id_relawan'], 'web_login', 'Volunteer signed in to Web Portal');

                        header('Location: index.php?mnu=home');
                        exit;
                    }

                    logActivity(null, 'web_login_failed', 'Failed login attempt for identifier: ' . substr($username, 0, 64));
                    $error = 'Invalid username or password.';
                } catch (Throwable $e) {
                    error_log('[CivicSense Login] ' . $e->getMessage());
                    $error = 'Authentication service is temporarily unavailable.';
                }
            }
        }
    }
}
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Sign In &mdash; CivicSense Command Center</title>
    <script src="https://cdn.tailwindcss.com"></script>
</head>
<body class="min-h-screen bg-gradient-to-br from-slate-900 via-blue-950 to-slate-900 flex items-center justify-center p-4">
    <div class="w-full max-w-md bg-white rounded-2xl shadow-2xl overflow-hidden">
        <div class="bg-[#1e3a5f] px-8 py-7 text-white text-center">
            <div class="w-12 h-12 rounded-xl bg-white/15 border border-white/20 mx-auto mb-3 flex items-center justify-center font-extrabold text-xl">CS</div>
            <h1 class="text-2xl font-bold tracking-tight">CivicSense</h1>
            <p class="text-xs text-blue-200 mt-1">Unified Civic Intelligence &amp; Command Center</p>
        </div>

        <form method="POST" action="login.php" class="p-8 space-y-5">
            <?= csrfField() ?>

            <?php if ($error !== ''): ?>
                <div class="p-3 rounded-lg bg-rose-50 border border-rose-200 text-rose-700 text-sm">
                    <?= e($error) ?>
                </div>
            <?php endif; ?>

            <div>
                <label class="block text-sm font-medium text-slate-700 mb-1.5" for="username">Username or Email</label>
                <input
                    id="username"
                    name="username"
                    type="text"
                    required
                    autocomplete="username"
                    class="w-full px-4 py-2.5 rounded-xl border border-slate-300 text-sm focus:outline-none focus:ring-2 focus:ring-blue-600"
                    placeholder="admin / staff / volunteer"
                >
            </div>

            <div>
                <label class="block text-sm font-medium text-slate-700 mb-1.5" for="password">Password</label>
                <input
                    id="password"
                    name="password"
                    type="password"
                    required
                    autocomplete="current-password"
                    class="w-full px-4 py-2.5 rounded-xl border border-slate-300 text-sm focus:outline-none focus:ring-2 focus:ring-blue-600"
                    placeholder="Enter your password"
                >
            </div>

            <button
                type="submit"
                class="w-full py-2.5 px-4 bg-[#33609c] hover:bg-[#234370] text-white font-semibold rounded-xl text-sm transition shadow-sm"
            >
                Sign In to Command Center
            </button>

            <div class="pt-3 border-t border-slate-100 text-xs text-slate-500 text-center">
                Demo accounts (local dev): <code class="bg-slate-100 px-1.5 py-0.5 rounded">admin</code>,
                <code class="bg-slate-100 px-1.5 py-0.5 rounded">staff</code>,
                <code class="bg-slate-100 px-1.5 py-0.5 rounded">volunteer</code>
                &middot; password: <code class="bg-slate-100 px-1.5 py-0.5 rounded">password</code>
            </div>
        </form>
    </div>
</body>
</html>
