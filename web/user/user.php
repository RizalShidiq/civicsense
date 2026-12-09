<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin']);

$flash = '';
$error = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    $action = (string) ($_POST['action'] ?? '');

    if ($action === 'create') {
        $nama = sanitizeText($_POST['nama_user'] ?? '', 100);
        $level = (string) ($_POST['level'] ?? 'Staf');
        $email = trim((string) ($_POST['email'] ?? ''));
        $username = sanitizeText($_POST['username'] ?? '', 50);
        $password = (string) ($_POST['password'] ?? '');

        if (!in_array($level, ['Admin', 'Staf', 'Pimpinan'], true)) {
            $level = 'Staf';
        }
        if ($nama === '' || $username === '' || !filter_var($email, FILTER_VALIDATE_EMAIL) || strlen($password) < 8) {
            $error = 'Valid name, username, email, and password (min 8 chars) are required.';
        } else {
            try {
                $id = 'USR' . strtoupper(bin2hex(random_bytes(3)));
                executeQuery(
                    'INSERT INTO tb_user (id_user, nama_user, level, email, username, password_hash, status)
                     VALUES (?, ?, ?, ?, ?, ?, "Aktif")',
                    [$id, $nama, $level, $email, $username, password_hash($password, PASSWORD_BCRYPT)]
                );
                logActivity(currentUserId(), 'create_staff_user', "Created operator $id ($level)");
                $flash = "Operator $nama ($level) created.";
            } catch (Throwable $e) {
                $error = 'Could not create user (username or email may already exist).';
            }
        }
    } elseif ($action === 'delete') {
        $id = sanitizeText($_POST['id_user'] ?? '', 20);
        if ($id === currentUserId()) {
            $error = 'You cannot delete your own active admin account.';
        } else {
            executeQuery('DELETE FROM tb_user WHERE id_user = ?', [$id]);
            logActivity(currentUserId(), 'delete_staff_user', "Deleted operator $id");
            $flash = "Operator $id removed.";
        }
    }
}

$users = executeQuery('SELECT id_user, nama_user, level, email, username, status, last_login FROM tb_user ORDER BY id_user ASC')->fetchAll();
?>

<div class="space-y-6">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">Staff &amp; Operator Accounts</h1>
            <p class="text-sm text-slate-500">Admin-only RBAC user management (bcrypt-hashed, never exposes passwords)</p>
        </div>
        <a href="user/user_print.php" target="_blank" class="px-3.5 py-2 bg-white border border-slate-300 text-slate-700 text-xs font-semibold rounded-lg">Print List</a>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <form method="POST" action="index.php?mnu=user" class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm grid grid-cols-1 sm:grid-cols-3 gap-3">
        <?= csrfField() ?>
        <input type="hidden" name="action" value="create">
        <input type="text" name="nama_user" required placeholder="Full Name *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
        <input type="text" name="username" required placeholder="Username *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
        <input type="email" name="email" required placeholder="Email *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
        <input type="password" name="password" required minlength="8" placeholder="Password (min 8 chars) *" class="px-3 py-2 text-sm border border-slate-300 rounded-lg">
        <select name="level" class="px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
            <option value="Staf">Staf</option>
            <option value="Pimpinan">Pimpinan</option>
            <option value="Admin">Admin</option>
        </select>
        <button type="submit" class="px-4 py-2 bg-[#33609c] hover:bg-[#234370] text-white text-sm font-semibold rounded-lg">+ Create Operator</button>
    </form>

    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-200 text-sm">
            <thead class="bg-slate-50 text-left text-xs font-semibold uppercase text-slate-500">
                <tr>
                    <th class="px-4 py-3">Name &amp; ID</th>
                    <th class="px-4 py-3">Role</th>
                    <th class="px-4 py-3">Username / Email</th>
                    <th class="px-4 py-3">Status</th>
                    <th class="px-4 py-3 text-right">Action</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
                <?php foreach ($users as $u): ?>
                    <tr>
                        <td class="px-4 py-3">
                            <div class="font-semibold text-slate-900"><?= e($u['nama_user']) ?></div>
                            <div class="text-xs font-mono text-slate-400"><?= e($u['id_user']) ?></div>
                        </td>
                        <td class="px-4 py-3 font-semibold text-xs text-indigo-700"><?= e($u['level']) ?></td>
                        <td class="px-4 py-3 text-xs text-slate-600">@<?= e($u['username']) ?> &middot; <?= e($u['email']) ?></td>
                        <td class="px-4 py-3 text-xs"><?= e($u['status']) ?></td>
                        <td class="px-4 py-3 text-right">
                            <?php if ($u['id_user'] !== currentUserId()): ?>
                                <form method="POST" action="index.php?mnu=user" class="inline"
                                      onsubmit="return confirm('Delete operator <?= e($u['nama_user']) ?>?');">
                                    <?= csrfField() ?>
                                    <input type="hidden" name="action" value="delete">
                                    <input type="hidden" name="id_user" value="<?= e($u['id_user']) ?>">
                                    <button type="submit" class="px-2.5 py-1 text-xs font-semibold bg-rose-50 text-rose-700 border border-rose-200 rounded-lg">Delete</button>
                                </form>
                            <?php else: ?>
                                <span class="text-xs text-slate-400">Current session</span>
                            <?php endif; ?>
                        </td>
                    </tr>
                <?php endforeach; ?>
            </tbody>
        </table>
    </div>
</div>
