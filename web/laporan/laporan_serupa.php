<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$id = (int) ($_GET['id'] ?? $_POST['anchor_id'] ?? 0);
$anchor = $id > 0
    ? executeQuery(
        'SELECT id_laporan, group_id, tanggal, kategori, `what`, `where`
         FROM tb_laporan WHERE id_laporan = ? LIMIT 1',
        [$id]
    )->fetch()
    : null;

if (!$anchor) {
    echo '<div class="p-6 bg-rose-50 border border-rose-200 rounded-xl text-rose-800 text-sm">Anchor report not found.</div>';
    return;
}

$words = preg_split('/\s+/', trim((string) $anchor['what']));
$prefix = implode(' ', array_slice($words ?: [], 0, 3));
$likePrefix = '%' . $prefix . '%';

$canMutate = in_array(currentUserRole(), ['Admin', 'Staf'], true);
$flash = '';
$error = '';
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    if (!$canMutate) {
        http_response_code(403);
        $error = 'Read-only access: only Admin and Staf can resolve incident clusters.';
    } else {
        $note = sanitizeText($_POST['keterangan'] ?? 'Resolved as grouped incident cluster', 1000);
        $ids = array_values(array_filter(array_map('intval', $_POST['report_ids'] ?? []), static fn($v) => $v > 0));

        if (!empty($ids)) {
            $placeholders = implode(',', array_fill(0, count($ids), '?'));
            $groupId = !empty($anchor['group_id']) ? (int) $anchor['group_id'] : null;
            $groupName = mb_substr($anchor['kategori'] . ': ' . $prefix, 0, 150, 'UTF-8');

            runInTransaction(static function () use ($placeholders, $note, $ids, &$groupId, $groupName, $anchor): void {
                if ($groupId === null) {
                    executeQuery(
                        'INSERT INTO tb_report_groups (group_name, kategori, description, status)
                         VALUES (?, ?, ?, "Resolved")',
                        [$groupName, $anchor['kategori'], $note]
                    );
                    $groupId = (int) getLastInsertId();
                } else {
                    executeQuery(
                        'UPDATE tb_report_groups SET status = "Resolved", description = ? WHERE id_group = ?',
                        [$note, $groupId]
                    );
                }

                executeQuery(
                    "UPDATE tb_laporan
                     SET status = 'Selesai', group_id = ?, keterangan = ?
                     WHERE id_laporan IN ($placeholders)",
                    array_merge([$groupId, $note], $ids)
                );
            });
            logActivity(currentUserId(), 'bulk_resolve_cluster', 'Resolved ' . count($ids) . " similar reports in Group #$groupId");
            $flash = 'Marked ' . count($ids) . " clustered reports as Selesai (Group #$groupId).";
        }
    }
}

if (!empty($anchor['group_id'])) {
    $similar = executeQuery(
        'SELECT id_laporan, source, status, `what`, `where`
         FROM tb_laporan
         WHERE group_id = ? OR (tanggal = ? AND `what` LIKE ?)
         ORDER BY id_laporan DESC LIMIT 100',
        [(int) $anchor['group_id'], $anchor['tanggal'], $likePrefix]
    )->fetchAll();
} else {
    $similar = executeQuery(
        'SELECT id_laporan, source, status, `what`, `where`
         FROM tb_laporan
         WHERE tanggal = ? AND `what` LIKE ?
         ORDER BY id_laporan DESC LIMIT 100',
        [$anchor['tanggal'], $likePrefix]
    )->fetchAll();
}
?>

<div class="space-y-5">
    <div class="flex items-center justify-between">
        <div>
            <a href="index.php?mnu=laporan" class="text-xs text-slate-500 hover:text-slate-800">&larr; Back to Reports</a>
            <h1 class="text-2xl font-bold text-slate-900 mt-1">Similar Incident Cluster</h1>
            <p class="text-sm text-slate-500">Reports on <?= e(formatDateReadable($anchor['tanggal'])) ?> matching prefix "<?= e($prefix) ?>"</p>
        </div>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>
    <?php if ($error !== ''): ?>
        <div class="p-3.5 rounded-xl bg-rose-50 border border-rose-200 text-rose-800 text-sm"><?= e($error) ?></div>
    <?php endif; ?>

    <form method="POST" action="index.php?mnu=laporan_serupa&id=<?= (int) $anchor['id_laporan'] ?>" class="space-y-4">
        <?= csrfField() ?>
        <input type="hidden" name="anchor_id" value="<?= (int) $anchor['id_laporan'] ?>">

        <div class="bg-white border border-slate-200 rounded-2xl shadow-sm divide-y divide-slate-100">
            <?php foreach ($similar as $row): ?>
                <label class="p-4 flex items-start gap-3 hover:bg-slate-50 cursor-pointer">
                    <input type="checkbox" name="report_ids[]" value="<?= (int) $row['id_laporan'] ?>" checked class="mt-1 rounded">
                    <div class="flex-1 text-sm">
                        <div class="flex flex-wrap items-center gap-2">
                            <span class="font-mono text-xs text-slate-600">#<?= (int) $row['id_laporan'] ?></span>
                            <?= sourceBadgeHtml((string) $row['source']) ?>
                            <?= statusBadgeHtml((string) $row['status']) ?>
                        </div>
                        <div class="font-semibold text-slate-900 mt-1"><?= e($row['what']) ?></div>
                        <div class="text-xs text-slate-500"><?= e($row['where']) ?></div>
                    </div>
                </label>
            <?php endforeach; ?>
        </div>

        <?php if ($canMutate): ?>
        <div class="bg-white border border-slate-200 rounded-2xl p-5 flex flex-col sm:flex-row gap-3 items-end">
            <div class="flex-1 w-full">
                <label class="block text-xs font-semibold text-slate-600 mb-1">Cluster Resolution Note</label>
                <input type="text" name="keterangan" required
                       placeholder="e.g., Dispatched team cleared the drainage blockage across all 3 reports."
                       class="w-full px-3.5 py-2 text-sm border border-slate-300 rounded-lg">
            </div>
            <button type="submit" class="px-5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white text-sm font-semibold rounded-lg">
                Resolve Selected Cluster
            </button>
        </div>
        <?php endif; ?>
    </form>
</div>
