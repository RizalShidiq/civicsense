<?php
if (!defined('CIVICSENSE_ENTRY')) {
    require_once dirname(__DIR__) . '/config/app.php';
}
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$filterReportId = (int) ($_GET['id'] ?? 0);
$logs = $filterReportId > 0
    ? executeQuery(
        'SELECT id_wa, id_laporan, tanggal, jam, nama_wa, pesan, status
         FROM tb_wa WHERE id_laporan = ? ORDER BY id_wa DESC LIMIT 100',
        [$filterReportId]
    )->fetchAll()
    : executeQuery(
        'SELECT id_wa, id_laporan, tanggal, jam, nama_wa, pesan, status
         FROM tb_wa ORDER BY id_wa DESC LIMIT 100'
    )->fetchAll();
?>

<div class="space-y-5">
    <div class="flex items-center justify-between">
        <div>
            <h1 class="text-2xl font-bold text-slate-900">WhatsApp AI Ingestion Logs</h1>
            <p class="text-sm text-slate-500">Incoming citizen WhatsApp messages triaged by Gemini 5W+1H NLP</p>
        </div>
        <a href="wa/wa_print.php<?= $filterReportId > 0 ? '?pk=' . $filterReportId : '' ?>" target="_blank"
           class="px-3.5 py-2 bg-white border border-slate-300 text-slate-700 text-xs font-semibold rounded-lg">Print View</a>
    </div>

    <div class="bg-white border border-slate-200 rounded-2xl shadow-sm overflow-x-auto">
        <table class="min-w-full divide-y divide-slate-200 text-sm">
            <thead class="bg-slate-50 text-left text-xs font-semibold uppercase text-slate-500">
                <tr>
                    <th class="px-4 py-3">Date &amp; Sender</th>
                    <th class="px-4 py-3">Message</th>
                    <th class="px-4 py-3">AI Triage Status</th>
                    <th class="px-4 py-3">Linked Report</th>
                </tr>
            </thead>
            <tbody class="divide-y divide-slate-100">
                <?php if (empty($logs)): ?>
                    <tr><td colspan="4" class="px-4 py-8 text-center text-slate-500">No WhatsApp messages logged yet.</td></tr>
                <?php else: ?>
                    <?php foreach ($logs as $w): ?>
                        <tr>
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <div class="font-semibold text-slate-900"><?= e($w['nama_wa'] ?: 'Unknown') ?></div>
                                <div class="text-xs text-slate-600"><?= e(formatDateReadable($w['tanggal'])) ?> <?= e($w['jam']) ?></div>
                            </td>
                            <td class="px-4 py-3 align-top max-w-lg text-slate-700"><?= e($w['pesan']) ?></td>
                            <td class="px-4 py-3 align-top">
                                <span class="px-2.5 py-0.5 text-xs font-semibold rounded-full bg-slate-100 text-slate-700"><?= e($w['status']) ?></span>
                            </td>
                            <td class="px-4 py-3 align-top whitespace-nowrap">
                                <?php if (!empty($w['id_laporan'])): ?>
                                    <a href="index.php?mnu=detail_laporan&id=<?= (int) $w['id_laporan'] ?>"
                                       class="text-xs font-semibold text-indigo-700 hover:underline">Report #<?= (int) $w['id_laporan'] ?></a>
                                <?php else: ?>
                                    <span class="text-xs text-slate-600">Not linked</span>
                                <?php endif; ?>
                            </td>
                        </tr>
                    <?php endforeach; ?>
                <?php endif; ?>
            </tbody>
        </table>
    </div>
</div>
