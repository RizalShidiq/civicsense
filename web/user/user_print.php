<?php
require_once dirname(__DIR__) . '/config/app.php';
requireRoles(['Admin']);

$rows = executeQuery('SELECT id_user, nama_user, level, email, username, status FROM tb_user ORDER BY id_user ASC')->fetchAll();
?>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>CivicSense &mdash; Staff Users</title>
    <script src="https://cdn.tailwindcss.com"></script>
    <script src="../assets/app.js" defer></script>
</head>
<body class="p-8 bg-white text-slate-900" data-autoprint="true">
    <h1 class="text-xl font-bold mb-1">CivicSense &mdash; Staff Users</h1>
    <p class="text-xs text-slate-500 mb-6">Generated <?= e(date('Y-m-d H:i')) ?> by <?= e(currentUserName()) ?></p>
    <table class="w-full border-collapse border border-slate-300 text-xs">
        <thead class="bg-slate-100">
            <tr>
                <th class="border border-slate-300 p-2 text-left">ID</th>
                <th class="border border-slate-300 p-2 text-left">Name</th>
                <th class="border border-slate-300 p-2 text-left">Role</th>
                <th class="border border-slate-300 p-2 text-left">Email</th>
                <th class="border border-slate-300 p-2 text-left">Status</th>
            </tr>
        </thead>
        <tbody>
            <?php foreach ($rows as $r): ?>
                <tr>
                    <td class="border border-slate-300 p-2"><?= e($r['id_user']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['nama_user']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['level']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['email']) ?></td>
                    <td class="border border-slate-300 p-2"><?= e($r['status']) ?></td>
                </tr>
            <?php endforeach; ?>
        </tbody>
    </table>
</body>
</html>
