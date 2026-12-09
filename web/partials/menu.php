<?php
$role = currentUserRole();
$currentMnu = (string) ($_GET['mnu'] ?? 'home');
$profileRoute = ($role === 'Relawan') ? 'profil_relawan' : 'profil';

$navItem = static function (string $route, string $label) use ($currentMnu): string {
    $active = ($currentMnu === $route)
        ? 'bg-white/15 text-white'
        : 'text-blue-100 hover:bg-white/10 hover:text-white';
    return '<a href="index.php?mnu=' . e($route) . '" class="px-3 py-2 rounded-lg text-sm font-medium transition ' . $active . '">' . e($label) . '</a>';
};
?>
<nav class="bg-[#1e3a5f] text-white shadow-sm">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="flex items-center justify-between h-16">
            <div class="flex items-center gap-6">
                <a href="index.php?mnu=home" class="flex items-center gap-2.5 font-bold tracking-tight text-lg">
                    <span class="w-8 h-8 rounded-lg bg-white/15 border border-white/20 flex items-center justify-center text-xs font-extrabold">CS</span>
                    <span>CivicSense</span>
                </a>

                <div class="hidden md:flex items-center gap-1">
                    <?= $navItem('home', 'Dashboard') ?>
                    <?php if (in_array($role, ['Admin', 'Staf', 'Pimpinan'], true)): ?>
                        <?= $navItem('laporan', 'Reports') ?>
                        <?= $navItem('tindakan', 'Actions') ?>
                        <?= $navItem('relawan', 'Volunteers') ?>
                        <?= $navItem('wa', 'WhatsApp Logs') ?>
                        <?= $navItem('chatbot', 'AI Analyst') ?>
                    <?php endif; ?>
                    <?php if ($role === 'Admin'): ?>
                        <?= $navItem('user', 'Staff Users') ?>
                    <?php endif; ?>
                    <?php if ($role === 'Relawan'): ?>
                        <?= $navItem('buat_laporan', 'New Report') ?>
                        <?= $navItem('dlaporan', 'My Reports') ?>
                    <?php endif; ?>
                </div>
            </div>

            <div class="flex items-center gap-3">
                <a href="index.php?mnu=<?= e($profileRoute) ?>" class="text-right hidden sm:block hover:opacity-90">
                    <div class="text-xs font-semibold leading-tight"><?= e(currentUserName()) ?></div>
                    <div class="text-[11px] text-blue-200"><?= e($role) ?></div>
                </a>
                <a href="index.php?mnu=logout"
                   class="px-3 py-1.5 rounded-lg bg-white/10 hover:bg-rose-600 text-xs font-semibold transition">
                    Logout
                </a>
            </div>
        </div>
    </div>
</nav>
