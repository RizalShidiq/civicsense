<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$isAdmin = (currentUserRole() === 'Admin');
$flash = '';

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST' && $isAdmin) {
    requireValidCsrf();
    if (($_POST['action'] ?? '') === 'delete') {
        $id = (int) ($_POST['id_tindakan'] ?? 0);
        if ($id > 0) {
            executeQuery('DELETE FROM tb_tindakan WHERE id_tindakan = ?', [$id]);
            logActivity(currentUserId(), 'delete_action', "Deleted follow-up action #$id");
            $flash = "Action #$id deleted.";
        }
    }
}

$actions = executeQuery(
    'SELECT t.*, l.kategori, l.`what`, u.nama_user
     FROM tb_tindakan t
     LEFT JOIN tb_laporan l ON l.id_laporan = t.id_laporan
     LEFT JOIN tb_user u ON u.id_user = t.id_user
     ORDER BY t.id_tindakan DESC LIMIT 100'
)->fetchAll();
?>

<div class="space-y-5">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">Follow-up Actions</h1>
            <p class="text-sm text-slate-500">Audit trail of field dispatches, verifications, and resolutions</p>
        </div>
        <a href="tindakan/tindakan_print.php" target="_blank"
           class="px-3.5 py-2 bg-white border border-slate-300 text-slate-700 text-xs font-semibold rounded-lg">Print View</a>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>

    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-200 text-sm">
            <thead class="bg-slate-50 text-left text-xs font-semibold uppercase text-slate-500">
                <tr>
                    <th class="px-4 py-3">Date &amp; Report</th>
                    <th class="px-4 py-3">Type &amp; Priority</th>
                    <th class="px-4 py-3">Description</th>
                    <th class="px-4 py-3">Officer</th>
                    <th class="px-4 py-3 text-right">Manage</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
                <?php if (empty($actions)): ?>
                    <tr><td colspan="5" class="px-4 py-8 text-center text-slate-500">No actions recorded yet.</td></tr>
                <?php else: ?>
                    <?php foreach ($actions as $a): ?>
                        <tr class="hover:bg-slate-50/70">
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <a href="index.php?mnu=detail_laporan&id=<?= (int) $a['id_laporan'] ?>"
                                   class="font-semibold text-indigo-700 hover:underline">Report #<?= (int) $a['id_laporan'] ?></a>
                                <div class="text-xs text-slate-600"><?= e(formatDateReadable($a['tanggal_tindakan'])) ?> <?= e($a['jam_tindakan']) ?></div>
                            </td>
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <div class="font-semibold text-slate-900"><?= e($a['jenis_tindakan']) ?></div>
                                <span class="text-xs text-slate-500">Priority: <?= e($a['priority']) ?></span>
                            </td>
                            <td class="px-4 py-3 align-top max-w-md">
                                <div class="text-slate-800"><?= e($a['deskripsi_tindakan']) ?></div>
                                <?php if (!empty($a['pesan_tindakan'])): ?>
                                    <div class="text-xs text-slate-500 mt-1">Note: <?= e($a['pesan_tindakan']) ?></div>
                                <?php endif; ?>
                            </td>
                            <td class="px-4 py-3 align-top text-xs text-slate-600"><?= e($a['nama_user'] ?: ($a['id_user'] ?: '-')) ?></td>
                            <td class="px-4 py-3 align-top text-right whitespace-nowrap">
                                <?php if ($isAdmin): ?>
                                    <form method="POST" action="index.php?mnu=tindakan" class="inline"
                                          data-confirm="Delete action #<?= (int) $a['id_tindakan'] ?>?">
                                        <?= csrfField() ?>
                                        <input type="hidden" name="action" value="delete">
                                        <input type="hidden" name="id_tindakan" value="<?= (int) $a['id_tindakan'] ?>">
                                        <button type="submit" class="px-2.5 py-1 text-xs font-semibold bg-rose-50 text-rose-700 border border-rose-200 rounded-lg">Delete</button>
                                    </form>
                                <?php else: ?>
                                    <span class="text-xs text-slate-600">Read-only</span>
                                <?php endif; ?>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
