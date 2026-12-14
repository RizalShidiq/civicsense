<?php
require_once dirname(__DIR__) . '/config/app.php';
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$rows = executeQuery(
    'SELECT id_laporan, tanggal, source, kategori, `what`, `where`, status
     FROM tb_laporan ORDER BY id_laporan DESC LIMIT 200'
)->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>CivicSense &mdash; Printable Incident Report Summary</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="../assets/app.js" defer></script>
</head>
<body class="p-8 bg-white text-slate-900" data-autoprint="true">
    <h1 class="text-xl font-bold mb-1">CivicSense &mdash; Unified Incident Report Log</h1>
    <p class="text-xs text-slate-500 mb-6">Generated <?= e(date('Y-m-d H:i')) ?> by <?= e(currentUserName()) ?></p>
    <table class="w-full border-collapse border border-slate-300 text-xs">
        <thead class="bg-slate-100">
            <tr>
                <th class="border border-slate-300 p-2 text-left">#</th>
                <th class="border border-slate-300 p-2 text-left">Date</th>
                <th class="border border-slate-300 p-2 text-left">Source</th>
                <th class="border border-slate-300 p-2 text-left">Category</th>
                <th class="border border-slate-300 p-2 text-left">What &amp; Where</th>
                <th class="border border-slate-300 p-2 text-left">Status</th>
            </tr>
        </thead>
        <tbody>
            <?php foreach ($rows as $r): ?>
                <tr>
                    <td class="border border-slate-300 p-2"><?= (int) $r['id_laporan'] ?></td>
                    <td class="border border-slate-300 p-2 whitespace-nowrap"><?= e($r['tanggal']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['source']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['kategori']) ?></td>
                    <td class="border border-slate-300 p-2"><strong><?= e($r['what']) ?></strong><br><?= e($r['where']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['status']) ?></td>
                </tr>
            <?php endforeach; ?>
        </tbody>
    </table>
</body>
</html>
