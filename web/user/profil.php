<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

// Strictly scoped to authenticated user ID (fixes IDOR!)
$myId = currentUserId();
$flash = '';
$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    $nama = sanitizeText($_POST['nama_user'] ?? '', 100);
    $email = trim((string) ($_POST['email'] ?? ''));
    $telepon = sanitizeText($_POST['telepon'] ?? '', 25);
    $newPass = (string) ($_POST['new_password'] ?? '');

    if ($nama === '' || !filter_var($email, FILTER_VALIDATE_EMAIL)) {
        $error = 'Valid name and email are required.';
    } elseif ($newPass !== '' && strlen($newPass) < 8) {
        $error = 'New password must be at least 8 characters.';
    } else {
        if ($newPass !== '') {
            executeQuery(
                'UPDATE tb_user SET nama_user = ?, email = ?, telepon = ?, password_hash = ? WHERE id_user = ?',
                [$nama, $email, $telepon, password_hash($newPass, PASSWORD_BCRYPT), $myId]
            );
        } else {
            executeQuery(
                'UPDATE tb_user SET nama_user = ?, email = ?, telepon = ? WHERE id_user = ?',
                [$nama, $email, $telepon, $myId]
            );
        }
        $_SESSION['cnama'] = $nama;
        logActivity($myId, 'update_operator_profile', 'Operator updated own profile');
        $flash = 'Profile updated successfully.';
    }
}

$me = executeQuery('SELECT id_user, nama_user, level, email, telepon, username FROM tb_user WHERE id_user = ? LIMIT 1', [$myId])->fetch();
?>

<div class="max-w-xl mx-auto space-y-5">
    <h1 class="text-2xl font-bold text-slate-900">My Operator Profile</h1>
    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <form method="POST" action="index.php?mnu=profil" class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm space-y-4">
        <?= csrfField() ?>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Full Name</label>
            <input type="text" name="nama_user" required value="<?= e($me['nama_user'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Email</label>
            <input type="email" name="email" required value="<?= e($me['email'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Phone</label>
            <input type="text" name="telepon" value="<?= e($me['telepon'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">New Password (leave blank to keep current)</label>
            <input type="password" name="new_password" minlength="8" autocomplete="new-password" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <button type="submit" class="px-5 py-2.5 bg-[#33609c] text-white text-sm font-semibold rounded-xl">Save Changes</button>
    </form>
</div>
