<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Relawan']);

// Always scope profile strictly to authenticated session ID (fixes IDOR!)
$myId = currentUserId();
$flash = '';
$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    $nama = sanitizeText($_POST['nama_relawan'] ?? '', 100);
    $phone = sanitizeText($_POST['no_telepon'] ?? '', 25);
    $email = trim((string) ($_POST['email'] ?? ''));
    $alamat = sanitizeText($_POST['alamat'] ?? '', 500);
    $newPass = (string) ($_POST['new_password'] ?? '');

    if ($nama === '') {
        $error = 'Full name is required.';
    } elseif ($newPass !== '' && strlen($newPass) < 8) {
        $error = 'New password must be at least 8 characters.';
    } else {
        if ($newPass !== '') {
            executeQuery(
                'UPDATE tb_relawan SET nama_relawan = ?, no_telepon = ?, email = ?, alamat = ?, password_hash = ? WHERE id_relawan = ?',
                [$nama, $phone, $email !== '' ? $email : null, $alamat, password_hash($newPass, PASSWORD_BCRYPT), $myId]
            );
        } else {
            executeQuery(
                'UPDATE tb_relawan SET nama_relawan = ?, no_telepon = ?, email = ?, alamat = ? WHERE id_relawan = ?',
                [$nama, $phone, $email !== '' ? $email : null, $alamat, $myId]
            );
        }
        $_SESSION['cnama'] = $nama;
        logActivity($myId, 'update_volunteer_profile', 'Volunteer updated own profile');
        $flash = 'Profile updated successfully.';
    }
}

$me = executeQuery('SELECT * FROM tb_relawan WHERE id_relawan = ? LIMIT 1', [$myId])->fetch();
?>

<div class="max-w-xl mx-auto space-y-5">
    <h1 class="text-2xl font-bold text-slate-900">My Volunteer Profile</h1>
    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <form method="POST" action="index.php?mnu=profil_relawan" class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm space-y-4">
        <?= csrfField() ?>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Full Name</label>
            <input type="text" name="nama_relawan" required value="<?= e($me['nama_relawan'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Phone</label>
            <input type="text" name="no_telepon" value="<?= e($me['no_telepon'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Email</label>
            <input type="email" name="email" value="<?= e($me['email'] ?? '') ?>" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">Address</label>
            <textarea name="alamat" rows="2" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg"><?= e($me['alamat'] ?? '') ?></textarea>
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-700 mb-1">New Password (leave blank to keep current)</label>
            <input type="password" name="new_password" minlength="8" autocomplete="new-password" class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <button type="submit" class="px-5 py-2.5 bg-[#33609c] text-white text-sm font-semibold rounded-xl">Save Changes</button>
    </form>
</div>
