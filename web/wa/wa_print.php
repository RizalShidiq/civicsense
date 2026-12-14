<?php
require_once dirname(__DIR__) . '/config/app.php';
requireRoles(['Admin', 'Staf', 'Pimpinan']);

// Fixes missing WHERE id_laporan filter & SQL injection in legacy wa_print.php
$pk = (int) ($_GET['pk'] ?? 0);
$rows = $pk > 0
    ? executeQuery(
        'SELECT id_wa, tanggal, nama_wa, pesan, status
         FROM tb_wa WHERE id_laporan = ? ORDER BY id_wa DESC',
        [$pk]
    )->fetchAll()
    : executeQuery(
        'SELECT id_wa, tanggal, nama_wa, pesan, status
         FROM tb_wa ORDER BY id_wa DESC LIMIT 200'
    )->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>CivicSense &mdash; WhatsApp Ingestion Log</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="../assets/app.js" defer></script>
</head>
<body class="p-8 bg-white text-slate-900" data-autoprint="true">
    <h1 class="text-xl font-bold mb-1">CivicSense &mdash; WhatsApp Logs <?= $pk > 0 ? "(Report #$pk)" : '' ?></h1>
    <p class="text-xs text-slate-500 mb-6">Generated <?= e(date('Y-m-d H:i')) ?> by <?= e(currentUserName()) ?></p>
    <table class="w-full border-collapse border border-slate-300 text-xs">
        <thead class="bg-slate-100">
            <tr>
                <th class="border border-slate-300 p-2 text-left">ID</th>
                <th class="border border-slate-300 p-2 text-left">Date</th>
                <th class="border border-slate-300 p-2 text-left">Sender</th>
                <th class="border border-slate-300 p-2 text-left">Message</th>
                <th class="border border-slate-300 p-2 text-left">Status</th>
            </tr>
        </thead>
        <tbody>
            <?php foreach ($rows as $r): ?>
                <tr>
                    <td class="border border-slate-300 p-2"><?= (int) $r['id_wa'] ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['tanggal']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['nama_wa']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['pesan']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['status']) ?></td>
                </tr>
            <?php endforeach; ?>
        </tbody>
    </table>
</body>
</html>
