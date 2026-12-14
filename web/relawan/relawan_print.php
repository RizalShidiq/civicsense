<?php
require_once dirname(__DIR__) . '/config/app.php';
requireRoles(['Admin', 'Staf', 'Pimpinan']);

$rows = executeQuery('SELECT id_relawan, nik, nama_relawan, no_telepon, email, is_active FROM tb_relawan ORDER BY id_relawan ASC')->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>CivicSense &mdash; Volunteer Directory</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="../assets/app.js" defer></script>
</head>
<body class="p-8 bg-white text-slate-900" data-autoprint="true">
    <h1 class="text-xl font-bold mb-1">CivicSense &mdash; Volunteer Directory (PII Masked)</h1>
    <p class="text-xs text-slate-500 mb-6">Generated <?= e(date('Y-m-d H:i')) ?> by <?= e(currentUserName()) ?></p>
    <table class="w-full border-collapse border border-slate-300 text-xs">
        <thead class="bg-slate-100">
            <tr>
                <th class="border border-slate-300 p-2 text-left">ID</th>
                <th class="border border-slate-300 p-2 text-left">Name</th>
                <th class="border border-slate-300 p-2 text-left">NIK (Masked)</th>
                <th class="border border-slate-300 p-2 text-left">Phone</th>
                <th class="border border-slate-300 p-2 text-left">Status</th>
            </tr>
        </thead>
        <tbody>
            <?php foreach ($rows as $r): ?>
                <tr>
                    <td class="border border-slate-300 p-2"><?= e($r['id_relawan']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['nama_relawan']) ?></td>
                    <td class="border border-slate-300 p-2 font-mono"><?= e(maskNik($r['nik'])) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['no_telepon'] ?: '-') ?></td>
                    <td class="border border-slate-300 p-2"><?= (int) $r['is_active'] === 1 ? 'Active' : 'Inactive' ?></td>
                </tr>
            <?php endforeach; ?>
        </tbody>
    </table>
</body>
</html>
