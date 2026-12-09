<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once __DIR__ . '/config/app.php';
    requireLogin();
}

$role = currentUserRole();
$isVolunteer = ($role === 'Relawan');

if ($isVolunteer) {
    $totalReports = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE id_relawan = ?', [currentUserId()])->fetchColumn();
    $resolvedReports = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE id_relawan = ? AND status = "Selesai"', [currentUserId()])->fetchColumn();
    $visualAiCount = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE id_relawan = ? AND source = "mobile_visual_ai"', [currentUserId()])->fetchColumn();
    $recentReports = executeQuery(
        'SELECT id_laporan, tanggal, jam, kategori, `what`, `where`, source, status, urgency_level, media_path, processed_media_path, visual_analysis_json
         FROM tb_laporan WHERE id_relawan = ? ORDER BY id_laporan DESC LIMIT 10',
        [currentUserId()]
    )->fetchAll();
} else {
    $totalReports = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan')->fetchColumn();
    $resolvedReports = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE status = "Selesai"')->fetchColumn();
    $visualAiCount = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE source = "mobile_visual_ai"')->fetchColumn();
    $waCount = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE source = "whatsapp_webhook"')->fetchColumn();
    $volCount = (int) executeQuery('SELECT COUNT(*) FROM tb_relawan WHERE is_active = 1')->fetchColumn();
    $blurredCount = (int) executeQuery('SELECT COUNT(*) FROM tb_laporan WHERE face_detection_status = "faces_blurred"')->fetchColumn();
    $recentReports = executeQuery(
        'SELECT id_laporan, tanggal, jam, kategori, `what`, `where`, source, status, urgency_level, media_path, processed_media_path, visual_analysis_json
         FROM tb_laporan ORDER BY id_laporan DESC LIMIT 12'
    )->fetchAll();
}
?>

<div class="space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">Command Center Overview</h1>
            <p class="text-sm text-slate-500">
                Welcome back, <span class="font-semibold text-slate-700"><?= e(currentUserName()) ?></span>
                (<?= e($role) ?>) &mdash; Unified Visual AI, WhatsApp NLP &amp; Web Incident Feed
            </p>
        </div>
        <div class="flex gap-2">
            <?php if ($isVolunteer): ?>
                <a href="index.php?mnu=buat_laporan" class="px-4 py-2 bg-[#33609c] hover:bg-[#234370] text-white text-sm font-semibold rounded-xl shadow-sm">
                    + New Report
                </a>
            <?php else: ?>
                <a href="index.php?mnu=chatbot" class="px-4 py-2 bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold rounded-xl shadow-sm">
                    AI Analytics Assistant
                </a>
                <a href="index.php?mnu=laporan" class="px-4 py-2 bg-white border border-slate-300 hover:bg-slate-50 text-slate-700 text-sm font-semibold rounded-xl">
                    Manage Reports
                </a>
            <?php endif; ?>
        </div>
    </div>

    <!-- KPI Grid -->
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
            <p class="text-xs font-medium uppercase tracking-wider text-slate-500">Total Reports</p>
            <p class="text-3xl font-bold text-slate-900 mt-1"><?= e($totalReports) ?></p>
            <p class="text-xs text-slate-500 mt-1"><?= e($resolvedReports) ?> resolved</p>
        </div>
        <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
            <p class="text-xs font-medium uppercase tracking-wider text-indigo-600">Mobile Visual AI</p>
            <p class="text-3xl font-bold text-indigo-700 mt-1"><?= e($visualAiCount) ?></p>
            <p class="text-xs text-slate-500 mt-1">Gemini 2.5 Vision scans</p>
        </div>
        <?php if (!$isVolunteer): ?>
            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
                <p class="text-xs font-medium uppercase tracking-wider text-emerald-600">WhatsApp AI Reports</p>
                <p class="text-3xl font-bold text-emerald-700 mt-1"><?= e($waCount) ?></p>
                <p class="text-xs text-slate-500 mt-1">Auto 5W+1H NLP triage</p>
            </div>
            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
                <p class="text-xs font-medium uppercase tracking-wider text-slate-500">Volunteers / Privacy</p>
                <p class="text-3xl font-bold text-slate-900 mt-1"><?= e($volCount) ?></p>
                <p class="text-xs text-slate-500 mt-1"><?= e($blurredCount) ?> face-blurred photos</p>
            </div>
        <?php else: ?>
            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
                <p class="text-xs font-medium uppercase tracking-wider text-emerald-600">Resolved</p>
                <p class="text-3xl font-bold text-emerald-700 mt-1"><?= e($resolvedReports) ?></p>
                <p class="text-xs text-slate-500 mt-1">Completed incidents</p>
            </div>
            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm">
                <p class="text-xs font-medium uppercase tracking-wider text-amber-600">In Progress</p>
                <p class="text-3xl font-bold text-amber-600 mt-1"><?= e(max(0, $totalReports - $resolvedReports)) ?></p>
                <p class="text-xs text-slate-500 mt-1">Awaiting resolution</p>
            </div>
        <?php endif; ?>
    </div>

    <!-- Recent Unified Feed -->
    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-hidden">
        <div class="px-6 py-4 border-b border-slate-200 flex items-center justify-between">
            <h2 class="font-bold text-slate-900">Recent Multi-Channel Incident Feed</h2>
            <span class="text-xs text-slate-500">Latest <?= count($recentReports) ?> records</span>
        </div>

        <?php if (empty($recentReports)): ?>
            <div class="p-8 text-center text-sm text-slate-500">No reports recorded yet.</div>
        <?php else: ?>
            <div class="divide-y divide-slate-100">
                <?php foreach ($recentReports as $r): ?>
                    <?php
                    $vis = $r['visual_analysis_json'] ? json_decode($r['visual_analysis_json'], true) : null;
                    $objCount = is_array($vis['objects'] ?? null) ? count($vis['objects']) : 0;
                    ?>
                    <div class="p-5 hover:bg-slate-50/70 transition flex flex-col md:flex-row md:items-center justify-between gap-4">
                        <div class="space-y-1.5 flex-1">
                            <div class="flex flex-wrap items-center gap-2">
                                <span class="text-xs font-mono text-slate-400">#<?= e($r['id_laporan']) ?></span>
                                <?= sourceBadgeHtml((string) $r['source']) ?>
                                <?= statusBadgeHtml((string) $r['status']) ?>
                                <?= urgencyBadgeHtml((string) $r['urgency_level']) ?>
                                <span class="text-xs font-semibold text-slate-600"><?= e($r['kategori']) ?></span>
                                <?php if ($objCount > 0): ?>
                                    <span class="text-xs px-2 py-0.5 rounded bg-violet-50 text-violet-700 border border-violet-200">
                                        <?= $objCount ?> Visual AI Objects
                                    </span>
                                <?php endif; ?>
                            </div>
                            <p class="text-sm font-semibold text-slate-900"><?= e($r['what']) ?></p>
                            <p class="text-xs text-slate-500">
                                <?= e($r['where']) ?> &middot; <?= e(formatDateReadable($r['tanggal'])) ?> <?= e($r['jam']) ?>
                            </p>
                        </div>
                        <div class="flex items-center gap-2">
                            <a href="index.php?mnu=detail_laporan&id=<?= (int) $r['id_laporan'] ?>"
                               class="px-3.5 py-2 text-xs font-semibold bg-slate-900 hover:bg-slate-700 text-white rounded-lg">
                                Inspect Intelligence
                            </a>
                        </div>
                    </div>
                <?php endforeach; ?>
            </div>
        <?php endif; ?>
    </div>
</div>
