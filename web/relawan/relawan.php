<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$isAdmin = (currentUserRole() === 'Admin');
$flash = '';
$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $isAdmin) {
    requireValidCsrf();
    $action = (string) ($_POST['action'] ?? '');

    if ($action === 'create') {
        $nama = sanitizeText($_POST['nama_relawan'] ?? '', 100);
        $username = sanitizeText($_POST['username'] ?? '', 50);
        $email = trim((string) ($_POST['email'] ?? ''));
        $phone = sanitizeText($_POST['no_telepon'] ?? '', 25);
        $nik = preg_replace('/\D/', '', (string) ($_POST['nik'] ?? ''));
        $password = (string) ($_POST['password'] ?? '');

        if ($nama === '' || $username === '' || strlen($password) < 8) {
            $error = 'Name, username, and password (min 8 chars) are required.';
        } else {
            try {
                $id = 'RLA' . date('ym') . strtoupper(bin2hex(random_bytes(3)));
                executeQuery(
                    'INSERT INTO tb_relawan (id_relawan, nik, nama_relawan, no_telepon, email, username, password_hash, role, is_active, is_verified)
                     VALUES (?, ?, ?, ?, ?, ?, ?, "volunteer", 1, 1)',
                    [$id, $nik !== '' ? $nik : null, $nama, $phone, $email !== '' ? $email : null, $username, password_hash($password, PASSWORD_BCRYPT)]
                );
                logActivity(currentUserId(), 'create_volunteer', "Created volunteer $id");
                $flash = "Volunteer $nama ($id) created.";
            } catch (Throwable $e) {
                $error = 'Could not create volunteer (username or email may already exist).';
            }
        }
    } elseif ($action === 'toggle') {
        $id = sanitizeText($_POST['id_relawan'] ?? '', 20);
        $active = (int) ($_POST['is_active'] ?? 0) === 1 ? 0 : 1;
        executeQuery('UPDATE tb_relawan SET is_active = ? WHERE id_relawan = ?', [$active, $id]);
        $flash = "Updated active status for $id.";
    }
}

$volunteers = executeQuery(
    'SELECT id_relawan, nik, nama_relawan, username, email, no_telepon, is_active
     FROM tb_relawan ORDER BY created_at DESC LIMIT 100'
)->fetchAll();
?>

<div class="space-y-6">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">Citizen Volunteers</h1>
            <p class="text-sm text-slate-500">Unified mobile &amp; web volunteer directory (bcrypt-secured)</p>
        </div>
        <a href="relawan/relawan_print.php" target="_blank"
           class="px-3.5 py-2 bg-white border border-slate-300 text-slate-700 text-xs font-semibold rounded-lg">Print Directory</a>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <?php if ($isAdmin): ?>
        <form method="POST" action="index.php?mnu=relawan" class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm grid grid-cols-1 sm:grid-cols-3 gap-3">
            <?= csrfField() ?>
            <input type="hidden" name="action" value="create">
            <input type="text" name="nama_relawan" required placeholder="Full Name *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
            <input type="text" name="username" required placeholder="Username *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
            <input type="password" name="password" required minlength="8" placeholder="Password (min 8 chars) *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
            <input type="email" name="email" placeholder="Email" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
            <input type="text" name="no_telepon" placeholder="Phone" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
            <button type="submit" class="px-4 py-2 bg-[#33609c] hover:bg-[#234370] text-white text-sm font-semibold rounded-lg">+ Add Volunteer</button>
        </form>
    <?php endif; ?>

    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-200 text-sm">
            <thead class="bg-slate-50 text-left text-xs font-semibold uppercase text-slate-500">
                <tr>
                    <th class="px-4 py-3">ID &amp; Name</th>
                    <th class="px-4 py-3">Username / Contact</th>
                    <th class="px-4 py-3">NIK (Masked)</th>
                    <th class="px-4 py-3">Status</th>
                    <th class="px-4 py-3 text-right">Action</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
                <?php foreach ($volunteers as $v): ?>
                    <tr>
                        <td class="px-4 py-3">
                            <div class="font-semibold text-slate-900"><?= e($v['nama_relawan']) ?></div>
                            <div class="text-xs font-mono text-slate-600"><?= e($v['id_relawan']) ?></div>
                        </td>
                        <td class="px-4 py-3 text-xs text-slate-600">
                            <div>@<?= e($v['username']) ?></div>
                            <div><?= e($v['email'] ?: '-') ?> &middot; <?= e($v['no_telepon'] ?: '-') ?></div>
                        </td>
                        <td class="px-4 py-3 font-mono text-xs text-slate-500"><?= e(maskNik($v['nik'])) ?></td>
                        <td class="px-4 py-3">
                            <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full <?= (int) $v['is_active'] === 1 ? 'bg-emerald-100 text-emerald-800' : 'bg-slate-200 text-slate-600' ?>">
                                <?= (int) $v['is_active'] === 1 ? 'Active' : 'Inactive' ?>
                            </span>
                        </td>
                        <td class="px-4 py-3 text-right">
                            <?php if ($isAdmin): ?>
                                <form method="POST" action="index.php?mnu=relawan" class="inline">
                                    <?= csrfField() ?>
                                    <input type="hidden" name="action" value="toggle">
                                    <input type="hidden" name="id_relawan" value="<?= e($v['id_relawan']) ?>">
                                    <input type="hidden" name="is_active" value="<?= (int) $v['is_active'] ?>">
                                    <button type="submit" class="px-2.5 py-1 text-xs font-semibold border border-slate-300 rounded-lg hover:bg-slate-50">
                                        <?= (int) $v['is_active'] === 1 ? 'Deactivate' : 'Activate' ?>
                                    </button>
                                </form>
                            <?php else: ?>
                                <span class="text-xs text-slate-600">Read-only</span>
                            <?php endif; ?>
                        </td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>
</div>
