<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Relawan']);

$reports = executeQuery(
    'SELECT id_laporan, tanggal, kategori, `what`, `where`, source, status
     FROM tb_laporan WHERE id_relawan = ? ORDER BY id_laporan DESC LIMIT 100',
    [currentUserId()]
)->fetchAll();
?>

<div class="space-y-5">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">My Submitted Reports</h1>
            <p class="text-sm text-slate-500">Track status and face-blur privacy processing of your submissions</p>
        </div>
        <a href="index.php?mnu=buat_laporan" class="px-4 py-2 bg-[#33609c] text-white text-sm font-semibold rounded-xl">+ New Report</a>
    </div>

    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm divide-y divide-slate-100">
        <?php if (empty($reports)): ?>
            <div class="p-8 text-center text-sm text-slate-500">You have not submitted any reports yet.</div>
        <?php else: ?>
            <?php foreach ($reports as $r): ?>
                <div class="p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                    <div class="space-y-1">
                        <div class="flex flex-wrap items-center gap-2">
                            <span class="font-mono text-xs text-slate-600">#<?= (int) $r['id_laporan'] ?></span>
                            <?= sourceBadgeHtml((string) $r['source']) ?>
                            <?= statusBadgeHtml((string) $r['status']) ?>
                            <span class="text-xs font-semibold text-indigo-700"><?= e($r['kategori']) ?></span>
                        </div>
                        <p class="text-sm font-semibold text-slate-900"><?= e($r['what']) ?></p>
                        <p class="text-xs text-slate-500"><?= e($r['where']) ?> &middot; <?= e(formatDateReadable($r['tanggal'])) ?></p>
                    </div>
                    <a href="index.php?mnu=detail_laporan&id=<?= (int) $r['id_laporan'] ?>"
                       class="px-3.5 py-2 text-xs font-semibold bg-slate-900 text-white rounded-lg">View Detail</a>
                </div>
            <?php endforeach; ?>
        <?php endif; ?>
    </div>
</div>
