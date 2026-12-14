<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan', 'Relawan']);

$id = (int) ($_GET['id'] ?? 0);
if ($id <= 0) {
    echo '<div class="p-6 bg-amber-50 border border-amber-200 rounded-xl text-amber-800 text-sm">Invalid report ID.</div>';
    return;
}

$report = executeQuery('SELECT * FROM tb_laporan WHERE id_laporan = ? LIMIT 1', [$id])->fetch();
if (!$report) {
    echo '<div class="p-6 bg-rose-50 border border-rose-200 rounded-xl text-rose-800 text-sm">Report not found.</div>';
    return;
}

// Enforce ownership for Volunteers (prevents IDOR)
if (currentUserRole() === 'Relawan' && (string) $report['id_relawan'] !== currentUserId()) {
    http_response_code(403);
    echo '<div class="p-6 bg-rose-50 border border-rose-200 rounded-xl text-rose-800 text-sm">You are not authorized to inspect this report.</div>';
    return;
}

$visual = !empty($report['visual_analysis_json']) ? json_decode((string) $report['visual_analysis_json'], true) : null;
$actions = executeQuery(
    'SELECT * FROM tb_tindakan WHERE id_laporan = ? ORDER BY id_tindakan DESC',
    [$id]
)->fetchAll();
$waLogs = executeQuery(
    'SELECT * FROM tb_wa WHERE id_laporan = ? ORDER BY id_wa DESC',
    [$id]
)->fetchAll();
?>

<div class="space-y-6">
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div>
            <div class="flex flex-wrap items-center gap-2 mb-1">
                <a href="index.php?mnu=<?= currentUserRole() === 'Relawan' ? 'dlaporan' : 'laporan' ?>"
                   class="text-xs text-slate-500 hover:text-slate-800">&larr; Back to Reports</a>
                <span class="text-slate-300">/</span>
                <span class="text-xs font-mono text-slate-600">Report #<?= (int) $report['id_laporan'] ?></span>
                <?= sourceBadgeHtml((string) $report['source']) ?>
                <?= statusBadgeHtml((string) $report['status']) ?>
                <?= urgencyBadgeHtml((string) $report['urgency_level']) ?>
            </div>
            <h1 class="text-2xl font-bold text-slate-900"><?= e($report['kategori']) ?></h1>
        </div>
        <?php if (in_array(currentUserRole(), ['Admin', 'Staf', 'Pimpinan'], true)): ?>
            <div class="flex gap-2">
                <a href="index.php?mnu=tindak_lanjut&id=<?= (int) $report['id_laporan'] ?>"
                   class="px-4 py-2 bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold rounded-xl">
                    + Record Follow-up Action
                </a>
                <a href="index.php?mnu=laporan_serupa&id=<?= (int) $report['id_laporan'] ?>"
                   class="px-4 py-2 bg-white border border-slate-300 text-slate-700 text-sm font-semibold rounded-xl">
                    Find Similar Incidents
                </a>
            </div>
        <?php endif; ?>
    </div>

    <div class="grid grid-cols-1 lg:grid-cols-3 gap-6">
        <!-- Left Column: 5W+1H & Visual AI Intelligence -->
        <div class="lg:col-span-2 space-y-6">
            <!-- 5W+1H Card -->
            <div class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm space-y-4">
                <h2 class="text-base font-bold text-slate-900">Structured 5W+1H Incident Intelligence</h2>
                <dl class="grid grid-cols-1 sm:grid-cols-2 gap-4 text-sm">
                    <div class="sm:col-span-2">
                        <dt class="text-xs font-semibold uppercase text-slate-600">What</dt>
                        <dd class="text-slate-900 font-medium mt-0.5"><?= e($report['what']) ?></dd>
                    </div>
                    <div>
                        <dt class="text-xs font-semibold uppercase text-slate-600">Where</dt>
                        <dd class="text-slate-800 mt-0.5"><?= e($report['where']) ?></dd>
                    </div>
                    <div>
                        <dt class="text-xs font-semibold uppercase text-slate-600">When</dt>
                        <dd class="text-slate-800 mt-0.5"><?= e($report['when'] ?: ($report['tanggal'] . ' ' . $report['jam'])) ?></dd>
                    </div>
                    <div>
                        <dt class="text-xs font-semibold uppercase text-slate-600">Who</dt>
                        <dd class="text-slate-800 mt-0.5"><?= e($report['who'] ?: '-') ?></dd>
                    </div>
                    <div>
                        <dt class="text-xs font-semibold uppercase text-slate-600">Why</dt>
                        <dd class="text-slate-800 mt-0.5"><?= e($report['why'] ?: '-') ?></dd>
                    </div>
                    <div class="sm:col-span-2">
                        <dt class="text-xs font-semibold uppercase text-slate-600">How</dt>
                        <dd class="text-slate-800 mt-0.5"><?= e($report['how'] ?: '-') ?></dd>
                    </div>
                </dl>
                <?php if (!empty($report['user_notes'])): ?>
                    <div class="p-4 rounded-xl bg-amber-50 border border-amber-200 text-sm">
                        <div class="text-xs font-bold uppercase text-amber-800 mb-1">Field Investigator Notes</div>
                        <p class="text-amber-950 whitespace-pre-line"><?= e($report['user_notes']) ?></p>
                    </div>
                <?php endif; ?>
            </div>

            <!-- Visual AI Deep Intelligence (from CivicSense Mobile App) -->
            <?php if (is_array($visual)): ?>
                <div class="bg-white border border-indigo-200 rounded-2xl p-6 shadow-sm space-y-5">
                    <div class="flex items-center justify-between">
                        <h2 class="text-base font-bold text-indigo-950">Visual AI Deep Context (Gemini 2.5 Flash)</h2>
                        <span class="text-xs px-2.5 py-1 rounded-full bg-indigo-50 text-indigo-700 font-semibold">Mobile Visual AI</span>
                    </div>

                    <?php if (!empty($visual['contextual_description'])): ?>
                        <p class="text-sm text-slate-700 leading-relaxed"><?= e($visual['contextual_description']) ?></p>
                    <?php endif; ?>

                    <?php if (!empty($visual['objects'])): ?>
                        <div>
                            <h3 class="text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Detected Objects &amp; Symbols</h3>
                            <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                                <?php foreach ($visual['objects'] as $obj): ?>
                                    <?php $conf = (int) round(((float) ($obj['confidence'] ?? 0)) * 100); ?>
                                    <div class="p-3 rounded-xl bg-slate-50 border border-slate-200">
                                        <div class="flex items-center justify-between">
                                            <span class="font-semibold text-sm text-slate-900"><?= e($obj['name'] ?? 'Object') ?></span>
                                            <span class="text-xs font-mono px-2 py-0.5 rounded bg-indigo-100 text-indigo-800"><?= $conf ?>%</span>
                                        </div>
                                        <p class="text-xs text-slate-600 mt-1"><?= e($obj['description'] ?? '') ?></p>
                                        <?php if (!empty($obj['category'])): ?>
                                            <span class="inline-block mt-1.5 text-[11px] text-slate-500">Category: <?= e($obj['category']) ?></span>
                                        <?php endif; ?>
                                    </div>
                                <?php endforeach; ?>
                            </div>
                        </div>
                    <?php endif; ?>

                    <?php if (!empty($visual['persons'])): ?>
                        <div>
                            <h3 class="text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Actor / Entity Recognition</h3>
                            <div class="space-y-2">
                                <?php foreach ($visual['persons'] as $p): ?>
                                    <div class="p-3 rounded-xl bg-slate-50 border border-slate-200 text-sm">
                                        <div class="font-semibold text-slate-900"><?= e($p['name'] ?? 'Unknown') ?>
                                            <span class="text-xs font-normal text-slate-500">&mdash; <?= e($p['position'] ?? '') ?> (<?= e($p['affiliation'] ?? '') ?>)</span>
                                        </div>
                                        <p class="text-xs text-slate-600 mt-1"><?= e($p['biography'] ?? '') ?></p>
                                    </div>
                                <?php endforeach; ?>
                            </div>
                        </div>
                    <?php endif; ?>

                    <?php if (!empty($visual['technical']) && is_array($visual['technical'])): ?>
                        <?php
                        $tech = $visual['technical'];
                        $techFields = [
                            'Model' => $tech['model'] ?? '',
                            'Manufacturer' => $tech['manufacturer'] ?? '',
                            'Year of Production' => $tech['year_of_production'] ?? '',
                            'Specifications' => $tech['specifications'] ?? '',
                            'Common Usage' => $tech['common_usage'] ?? '',
                        ];
                        $techFiltered = array_filter($techFields, static fn($v) => trim((string) $v) !== '');
                        ?>
                        <?php if (!empty($techFiltered)): ?>
                            <div>
                                <h3 class="text-xs font-bold uppercase tracking-wider text-slate-600 mb-2">Technical Specifications</h3>
                                <dl class="grid grid-cols-1 sm:grid-cols-2 gap-3 p-3.5 rounded-xl bg-slate-50 border border-slate-200 text-xs">
                                    <?php foreach ($techFiltered as $k => $v): ?>
                                        <div>
                                            <dt class="font-semibold text-slate-600"><?= e($k) ?></dt>
                                            <dd class="text-slate-900 mt-0.5"><?= e($v) ?></dd>
                                        </div>
                                    <?php endforeach; ?>
                                </dl>
                            </div>
                        <?php endif; ?>
                    <?php endif; ?>

                    <?php if (!empty($visual['historical']) && is_array($visual['historical'])): ?>
                        <?php
                        $hist = $visual['historical'];
                        $histFields = [
                            'Era' => $hist['era'] ?? '',
                            'Historical Significance' => $hist['historical_significance'] ?? '',
                            'Related Events' => $hist['related_events'] ?? '',
                            'Cultural Context' => $hist['cultural_context'] ?? '',
                        ];
                        $histFiltered = array_filter($histFields, static fn($v) => trim((string) $v) !== '');
                        ?>
                        <?php if (!empty($histFiltered)): ?>
                            <div>
                                <h3 class="text-xs font-bold uppercase tracking-wider text-slate-600 mb-2">Historical &amp; Civic Context</h3>
                                <dl class="grid grid-cols-1 sm:grid-cols-2 gap-3 p-3.5 rounded-xl bg-slate-50 border border-slate-200 text-xs">
                                    <?php foreach ($histFiltered as $k => $v): ?>
                                        <div>
                                            <dt class="font-semibold text-slate-600"><?= e($k) ?></dt>
                                            <dd class="text-slate-900 mt-0.5"><?= e($v) ?></dd>
                                        </div>
                                    <?php endforeach; ?>
                                </dl>
                            </div>
                        <?php endif; ?>
                    <?php endif; ?>

                    <?php if (!empty($visual['relationships'])): ?>
                        <div>
                            <h3 class="text-xs font-bold uppercase tracking-wider text-slate-500 mb-2">Entity Relationships</h3>
                            <div class="space-y-2">
                                <?php foreach ($visual['relationships'] as $rel): ?>
                                    <div class="p-3 rounded-xl bg-indigo-50/50 border border-indigo-100 text-xs">
                                        <span class="font-bold text-slate-900"><?= e($rel['entity1'] ?? '') ?></span>
                                        <span class="mx-1.5 text-indigo-600">&rarr; [<?= e($rel['relationship_type'] ?? '') ?>] &rarr;</span>
                                        <span class="font-bold text-slate-900"><?= e($rel['entity2'] ?? '') ?></span>
                                        <p class="text-slate-600 mt-1"><?= e($rel['description'] ?? '') ?></p>
                                    </div>
                                <?php endforeach; ?>
                            </div>
                        </div>
                    <?php endif; ?>
                </div>
            <?php endif; ?>

            <!-- Follow-up Actions Timeline -->
            <div class="bg-white border border-slate-200 rounded-2xl p-6 shadow-sm">
                <h2 class="text-base font-bold text-slate-900 mb-3">Follow-up Actions (<?= count($actions) ?>)</h2>
                <?php if (empty($actions)): ?>
                    <p class="text-sm text-slate-500">No follow-up actions recorded yet.</p>
                <?php else: ?>
                    <div class="space-y-3">
                        <?php foreach ($actions as $act): ?>
                            <div class="p-4 rounded-xl bg-slate-50 border border-slate-200 text-sm">
                                <div class="flex items-center justify-between">
                                    <span class="font-semibold text-slate-900"><?= e($act['jenis_tindakan']) ?> &middot; Priority: <?= e($act['priority']) ?></span>
                                    <span class="text-xs text-slate-500"><?= e(formatDateReadable($act['tanggal_tindakan'])) ?> <?= e($act['jam_tindakan']) ?></span>
                                </div>
                                <p class="text-slate-700 mt-1"><?= e($act['deskripsi_tindakan']) ?></p>
                                <?php if (!empty($act['pesan_tindakan'])): ?>
                                    <p class="text-xs text-slate-500 mt-1">Dispatch note: <?= e($act['pesan_tindakan']) ?></p>
                                <?php endif; ?>
                            </div>
                        <?php endforeach; ?>
                    </div>
                <?php endif; ?>
            </div>
        </div>

        <!-- Right Column: Media, Privacy Status & Metadata -->
        <div class="space-y-6">
            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm space-y-3">
                <h2 class="text-sm font-bold text-slate-900">Visual Evidence &amp; Privacy</h2>
                <?php if (!empty($report['processed_media_path'])): ?>
                    <div class="space-y-1">
                        <span class="text-xs font-semibold text-emerald-700">Privacy-Safe (Face-Blurred)</span>
                        <img src="<?= e($report['processed_media_path']) ?>" alt="Face-blurred evidence"
                             class="w-full rounded-xl border border-emerald-200 object-cover max-h-64">
                    </div>
                <?php endif; ?>
                <?php if (!empty($report['media_path']) && $report['media_type'] === 'image'): ?>
                    <div class="space-y-1">
                        <span class="text-xs font-semibold text-slate-500">Original Upload</span>
                        <img src="<?= e($report['media_path']) ?>" alt="Original report media"
                             class="w-full rounded-xl border border-slate-200 object-cover max-h-64">
                    </div>
                <?php elseif (!empty($report['media_path']) && $report['media_type'] === 'video'): ?>
                    <video controls class="w-full rounded-xl border border-slate-200">
                        <source src="<?= e($report['media_path']) ?>">
                    </video>
                <?php else: ?>
                    <div class="p-6 rounded-xl bg-slate-50 text-center text-xs text-slate-600">No media attached</div>
                <?php endif; ?>
                <div class="text-xs text-slate-500">
                    Face-blur status: <span class="font-mono font-semibold"><?= e($report['face_detection_status']) ?></span>
                </div>
            </div>

            <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm space-y-2 text-xs">
                <h2 class="text-sm font-bold text-slate-900 mb-2">Metadata &amp; Provenance</h2>
                <div><span class="text-slate-600">Reporter:</span> <span class="font-semibold text-slate-800"><?= e(getRelawanNameById($report['id_relawan'])) ?></span></div>
                <div><span class="text-slate-600">Device:</span> <span class="text-slate-700"><?= e($report['device_info'] ?: '-') ?></span></div>
                <div><span class="text-slate-600">Language:</span> <span class="text-slate-700"><?= e($report['language']) ?></span></div>
                <?php if ($report['latitude'] !== null && $report['longitude'] !== null): ?>
                    <div>
                        <span class="text-slate-600">Coordinates:</span>
                        <a class="text-indigo-600 hover:underline font-mono"
                           target="_blank" rel="noopener noreferrer"
                           href="https://www.google.com/maps?q=<?= e($report['latitude']) ?>,<?= e($report['longitude']) ?>">
                            <?= e($report['latitude']) ?>, <?= e($report['longitude']) ?>
                        </a>
                    </div>
                <?php endif; ?>
            </div>

            <?php if (!empty($waLogs)): ?>
                <div class="bg-white border border-slate-200 rounded-2xl p-5 shadow-sm space-y-2 text-xs">
                    <h2 class="text-sm font-bold text-slate-900">Linked WhatsApp Logs</h2>
                    <?php foreach ($waLogs as $w): ?>
                        <div class="p-2.5 rounded-lg bg-emerald-50 border border-emerald-100">
                            <div class="font-semibold text-emerald-900"><?= e($w['nama_wa']) ?> (<?= e($w['status']) ?>)</div>
                            <p class="text-emerald-800 mt-1"><?= e($w['pesan']) ?></p>
                        </div>
                    <?php endforeach; ?>
                </div>
            <?php endif; ?>
        </div>
    </div>
</div>
