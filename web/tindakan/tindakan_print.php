<?php
require_once dirname(__DIR__) . '/config/app.php';
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$rows = executeQuery(
    'SELECT id_tindakan, id_laporan, tanggal_tindakan, jenis_tindakan, priority, deskripsi_tindakan
     FROM tb_tindakan ORDER BY id_tindakan DESC LIMIT 200'
)->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>CivicSense &mdash; Printable Actions Log</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="../assets/app.js" defer></script>
</head>
<body class="p-8 bg-white text-slate-900" data-autoprint="true">
    <h1 class="text-xl font-bold mb-1">CivicSense &mdash; Follow-up Actions Log</h1>
    <p class="text-xs text-slate-500 mb-6">Generated <?= e(date('Y-m-d H:i')) ?> by <?= e(currentUserName()) ?></p>
    <table class="w-full border-collapse border border-slate-300 text-xs">
        <thead class="bg-slate-100">
            <tr>
                <th class="border border-slate-300 p-2 text-left">ID</th>
                <th class="border border-slate-300 p-2 text-left">Report #</th>
                <th class="border border-slate-300 p-2 text-left">Date</th>
                <th class="border border-slate-300 p-2 text-left">Type / Priority</th>
                <th class="border border-slate-300 p-2 text-left">Description</th>
            </tr>
        </thead>
        <tbody>
            <?php foreach ($rows as $r): ?>
                <tr>
                    <td class="border border-slate-300 p-2"><?= (int) $r['id_tindakan'] ?></td>
                    <td class="border border-slate-300 p-2">#<?= (int) $r['id_laporan'] ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['tanggal_tindakan']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['jenis_tindakan']) ?> (<?= e($r['priority']) ?>)</td>
                    <td class="border border-slate-300 p-2"><?= e($r['deskripsi_tindakan']) ?></td>
                </tr>
            <?php endforeach; ?>
        </tbody>
    </table>
</body>
</html>
