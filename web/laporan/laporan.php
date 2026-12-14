<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$isAdmin = (currentUserRole() === 'Admin');
$flash = '';

// Handle CSRF-protected POST actions (delete or quick status update)
if (($_SERVER['REQUEST_METHOD'] ?? '') === 'POST') {
    requireValidCsrf();
    $action = (string) ($_POST['action'] ?? '');

    if ($action === 'delete' && $isAdmin) {
        $id = (int) ($_POST['id_laporan'] ?? 0);
        if ($id > 0) {
            executeQuery('DELETE FROM tb_laporan WHERE id_laporan = ?', [$id]);
            logActivity(currentUserId(), 'delete_report', "Deleted report #$id");
            $flash = "Report #$id deleted.";
        }
    } elseif ($action === 'update_status' && in_array(currentUserRole(), ['Admin', 'Staf'], true)) {
        $id = (int) ($_POST['id_laporan'] ?? 0);
        $newStatus = (string) ($_POST['status'] ?? '');
        if ($id > 0 && in_array($newStatus, ['Proses', 'Ditindaklanjuti', 'Selesai', 'Ditolak'], true)) {
            executeQuery('UPDATE tb_laporan SET status = ? WHERE id_laporan = ?', [$newStatus, $id]);
            logActivity(currentUserId(), 'update_report_status', "Updated report #$id status to $newStatus");
            $flash = "Report #$id status updated to $newStatus.";
        }
    }
}

$filterSource = (string) ($_GET['source'] ?? '');
$filterStatus = (string) ($_GET['status'] ?? '');
$search = trim((string) ($_GET['q'] ?? ''));

$where = ['1=1'];
$params = [];

if (in_array($filterSource, ['mobile_visual_ai', 'mobile_app', 'whatsapp_webhook', 'web_portal'], true)) {
    $where[] = 'l.source = ?';
    $params[] = $filterSource;
}
if (in_array($filterStatus, ['Proses', 'Ditindaklanjuti', 'Selesai', 'Ditolak'], true)) {
    $where[] = 'l.status = ?';
    $params[] = $filterStatus;
}
if ($search !== '') {
    $like = '%' . $search . '%';
    $where[] = '(l.`what` LIKE ? OR l.`where` LIKE ? OR l.kategori LIKE ?)';
    $params[] = $like;
    $params[] = $like;
    $params[] = $like;
}

// Explicit projection avoids loading LONGTEXT visual_analysis_json for 100 list rows
$reports = executeQuery(
    'SELECT l.id_laporan, l.group_id, l.tanggal, l.jam, l.kategori, l.`what`, l.`where`,
            l.media_path, l.processed_media_path, l.urgency_level, l.source, l.status,
            g.group_name, g.status AS group_status
     FROM tb_laporan l
     LEFT JOIN tb_report_groups g ON g.id_group = l.group_id
     WHERE ' . implode(' AND ', $where) . '
     ORDER BY l.id_laporan DESC
     LIMIT 100',
    $params
)->fetchAll();

// Group similar reports by same date + first 3 words of `what`
$clusters = [];
foreach ($reports as $rep) {
    $words = preg_split('/\s+/', trim(strtolower((string) $rep['what'])));
    $prefix = implode(' ', array_slice($words ?: [], 0, 3));
    $key = $rep['tanggal'] . '|' . $prefix;
    $clusters[$key][] = $rep['id_laporan'];
}
?>

<div class="space-y-5">
    <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">Unified Incident Reports</h1>
            <p class="text-sm text-slate-500">All reports aggregated from Mobile Visual AI, WhatsApp AI Bot, and Web Portal</p>
        </div>
        <div class="flex gap-2">
            <a href="index.php?mnu=buat_laporan" class="px-3.5 py-2 bg-[#33609c] hover:bg-[#234370] text-white text-xs font-semibold rounded-lg">+ New Report</a>
            <a href="laporan/laporan_print.php" target="_blank" class="px-3.5 py-2 bg-white border border-slate-300 hover:bg-slate-50 text-slate-700 text-xs font-semibold rounded-lg">Print View</a>
        </div>
    </div>

    <?php if ($flash !== ''): ?>
        <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-800 text-sm"><?= e($flash) ?></div>
    <?php endif; ?>

    <!-- Filters -->
    <form method="GET" action="index.php" class="bg-white border border-slate-200 rounded-2xl p-4 flex flex-wrap gap-3 items-end">
        <input type="hidden" name="mnu" value="laporan">
        <div class="flex-1 min-w-[200px]">
            <label class="block text-xs font-semibold text-slate-600 mb-1">Search</label>
            <input type="text" name="q" value="<?= e($search) ?>" placeholder="Keyword, location, or category..."
                   class="w-full px-3 py-2 text-sm border border-slate-300 rounded-lg">
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-600 mb-1">Channel Source</label>
            <select name="source" class="px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                <option value="">All Sources</option>
                <option value="mobile_visual_ai" <?= $filterSource === 'mobile_visual_ai' ? 'selected' : '' ?>>Mobile Visual AI</option>
                <option value="whatsapp_webhook" <?= $filterSource === 'whatsapp_webhook' ? 'selected' : '' ?>>WhatsApp AI</option>
                <option value="mobile_app" <?= $filterSource === 'mobile_app' ? 'selected' : '' ?>>Mobile App</option>
                <option value="web_portal" <?= $filterSource === 'web_portal' ? 'selected' : '' ?>>Web Portal</option>
            </select>
        </div>
        <div>
            <label class="block text-xs font-semibold text-slate-600 mb-1">Status</label>
            <select name="status" class="px-3 py-2 text-sm border border-slate-300 rounded-lg bg-white">
                <option value="">All Statuses</option>
                <?php foreach (['Proses', 'Ditindaklanjuti', 'Selesai', 'Ditolak'] as $st): ?>
                    <option value="<?= e($st) ?>" <?= $filterStatus === $st ? 'selected' : '' ?>><?= e($st) ?></option>
                <?php endforeach; ?>
            </select>
        </div>
        <button type="submit" class="px-4 py-2 bg-slate-900 text-white text-sm font-semibold rounded-lg">Filter</button>
    </form>

    <!-- Table -->
    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-200 text-sm">
            <thead class="bg-slate-50 text-left text-xs font-semibold uppercase tracking-wider text-slate-500">
                <tr>
                    <th class="px-4 py-3">ID &amp; Channel</th>
                    <th class="px-4 py-3">Incident (5W+1H)</th>
                    <th class="px-4 py-3">Media / Privacy</th>
                    <th class="px-4 py-3">Status &amp; Urgency</th>
                    <th class="px-4 py-3 text-right">Actions</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
                <?php if (empty($reports)): ?>
                    <tr><td colspan="5" class="px-4 py-8 text-center text-slate-500">No reports match your filter.</td></tr>
                <?php else: ?>
                    <?php foreach ($reports as $r): ?>
                        <?php
                        $words = preg_split('/\s+/', trim(strtolower((string) $r['what'])));
                        $prefix = implode(' ', array_slice($words ?: [], 0, 3));
                        $clusterSize = count($clusters[$r['tanggal'] . '|' . $prefix] ?? []);
                        ?>
                        <tr class="hover:bg-slate-50/70">
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <div class="font-mono text-xs text-slate-500 mb-1">#<?= (int) $r['id_laporan'] ?></div>
                                <?= sourceBadgeHtml((string) $r['source']) ?>
                                <div class="text-xs text-slate-600 mt-1"><?= e(formatDateReadable($r['tanggal'])) ?> <?= e($r['jam']) ?></div>
                            </td>
                            <td class="px-4 py-3 align-top max-w-md">
                                <div class="text-xs font-semibold text-indigo-700"><?= e($r['kategori']) ?></div>
                                <div class="font-semibold text-slate-900 mt-0.5"><?= e($r['what']) ?></div>
                                <div class="text-xs text-slate-500 mt-1">Where: <?= e($r['where']) ?></div>
                                <div class="flex flex-wrap gap-1.5 mt-1.5">
                                    <?php if (!empty($r['group_name'])): ?>
                                        <a href="index.php?mnu=laporan_serupa&id=<?= (int) $r['id_laporan'] ?>"
                                           class="inline-block px-2 py-0.5 text-[11px] font-semibold bg-indigo-50 text-indigo-800 border border-indigo-200 rounded">
                                            Group: <?= e($r['group_name']) ?> (<?= e($r['group_status']) ?>)
                                        </a>
                                    <?php endif; ?>
                                    <?php if ($clusterSize > 1): ?>
                                        <a href="index.php?mnu=laporan_serupa&id=<?= (int) $r['id_laporan'] ?>"
                                           class="inline-block px-2 py-0.5 text-[11px] font-semibold bg-amber-50 text-amber-800 border border-amber-200 rounded">
                                            Similar Cluster (<?= $clusterSize ?>)
                                        </a>
                                    <?php endif; ?>
                                </div>
                            </td>
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <?php if (!empty($r['processed_media_path'])): ?>
                                    <span class="inline-block px-2 py-0.5 text-[11px] font-semibold bg-emerald-50 text-emerald-700 border border-emerald-200 rounded">Face-Blurred Ready</span>
                                <?php elseif (!empty($r['media_path'])): ?>
                                    <span class="inline-block px-2 py-0.5 text-[11px] bg-slate-100 text-slate-700 rounded">Original Media</span>
                                <?php else: ?>
                                    <span class="text-xs text-slate-600">Text only</span>
                                <?php endif; ?>
                            </td>
                            <td class="px-4 py-3 align-top whitespace-nowrap space-y-1">
                                <div><?= statusBadgeHtml((string) $r['status']) ?></div>
                                <div><?= urgencyBadgeHtml((string) $r['urgency_level']) ?></div>
                            </td>
                            <td class="px-4 py-3 align-top text-right whitespace-nowrap space-x-1">
                                <a href="index.php?mnu=detail_laporan&id=<?= (int) $r['id_laporan'] ?>"
                                   class="inline-block px-2.5 py-1.5 text-xs font-semibold bg-slate-900 text-white rounded-lg">Detail</a>
                                <a href="index.php?mnu=tindak_lanjut&id=<?= (int) $r['id_laporan'] ?>"
                                   class="inline-block px-2.5 py-1.5 text-xs font-semibold bg-indigo-50 text-indigo-700 border border-indigo-200 rounded-lg">Action</a>
                                <?php if ($isAdmin): ?>
                                    <form method="POST" action="index.php?mnu=laporan" class="inline"
                                          data-confirm="Delete Report #<?= (int) $r['id_laporan'] ?> permanently?">
                                        <?= csrfField() ?>
                                        <input type="hidden" name="action" value="delete">
                                        <input type="hidden" name="id_laporan" value="<?= (int) $r['id_laporan'] ?>">
                                        <button type="submit" class="px-2.5 py-1.5 text-xs font-semibold bg-rose-50 text-rose-700 border border-rose-200 rounded-lg">Delete</button>
                                    </form>
                                <?php endif; ?>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
