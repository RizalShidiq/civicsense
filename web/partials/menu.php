<?php
if (!defined('CIVICSENSE_ENTRY')) {
    http_response_code(403);
    exit('Forbidden');
}
$role = currentUserRole();
$currentMnu = (string) ($_GET['mnu'] ?? 'home');
$profileRoute = ($role === 'Relawan') ? 'profil_relawan' : 'profil';

$navItem = static function (string $route, string $label, bool $mobile = false) use ($currentMnu): string {
    $active = ($currentMnu === $route)
        ? 'bg-white/15 text-white'
        : 'text-blue-100 hover:bg-white/10 hover:text-white';
    $layout = $mobile ? 'block w-full px-3.5 py-2.5 text-base' : 'px-3 py-2 text-sm';
    return '<a href="index.php?mnu=' . e($route) . '" class="' . $layout . ' rounded-lg font-medium transition focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white ' . $active . '">' . e($label) . '</a>';
};

$menuItems = [['home', 'Dashboard']];
if (in_array($role, ['Admin', 'Staf', 'Pimpinan'], true)) {
    $menuItems[] = ['laporan', 'Reports'];
    $menuItems[] = ['tindakan', 'Actions'];
    $menuItems[] = ['relawan', 'Volunteers'];
    $menuItems[] = ['wa', 'WhatsApp Logs'];
    $menuItems[] = ['chatbot', 'AI Analyst'];
}
if ($role === 'Admin') {
    $menuItems[] = ['user', 'Staff Users'];
}
if ($role === 'Relawan') {
    $menuItems[] = ['buat_laporan', 'New Report'];
    $menuItems[] = ['dlaporan', 'My Reports'];
}
?>
<nav class="bg-[#1e3a5f] text-white shadow-sm" aria-label="Primary Navigation">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="flex items-center justify-between h-16">
            <div class="flex items-center gap-6">
                <a href="index.php?mnu=home" class="flex items-center gap-2.5 font-bold tracking-tight text-lg focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white rounded-lg px-1">
                    <span class="w-8 h-8 rounded-lg bg-white/15 border border-white/20 flex items-center justify-center text-xs font-extrabold">CS</span>
                    <span>CivicSense</span>
                </a>

                <div class="hidden md:flex items-center gap-1">
                    <?php foreach ($menuItems as [$route, $label]): ?>
                        <?= $navItem($route, $label, false) ?>
                    <?php endforeach; ?>
                </div>
            </div>

            <div class="flex items-center gap-2 sm:gap-3">
                <a href="index.php?mnu=<?= e($profileRoute) ?>" class="text-right hidden sm:block hover:opacity-90 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white rounded-lg px-1.5 py-1">
                    <div class="text-xs font-semibold leading-tight"><?= e(currentUserName()) ?></div>
                    <div class="text-[11px] text-blue-200"><?= e($role) ?></div>
                </a>
                <a href="index.php?mnu=logout"
                   class="px-3 py-2 rounded-lg bg-white/10 hover:bg-rose-600 text-xs font-semibold transition focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white">
                    Logout
                </a>
                <button
                    type="button"
                    id="mobileMenuToggle"
                    aria-controls="mobileNav"
                    aria-expanded="false"
                    class="md:hidden inline-flex items-center gap-1.5 px-3 py-2 min-h-[44px] min-w-[44px] rounded-lg bg-white/10 hover:bg-white/20 text-xs font-semibold text-white transition focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-white"
                >
                    <svg class="w-5 h-5" fill="none" stroke="currentColor" stroke-width="2" viewBox="0 0 24 24" aria-hidden="true">
                        <path stroke-linecap="round" stroke-linejoin="round" d="M4 6h16M4 12h16M4 18h16"></path>
                    </svg>
                    <span>Menu</span>
                </button>
            </div>
        </div>
    </div>

    <div id="mobileNav" class="hidden md:hidden border-t border-white/15 bg-[#172f4d] px-4 py-3 space-y-1">
        <?php foreach ($menuItems as [$route, $label]): ?>
            <?= $navItem($route, $label, true) ?>
        <?php endforeach; ?>
        <div class="pt-2 mt-2 border-t border-white/15">
            <a href="index.php?mnu=<?= e($profileRoute) ?>"
               class="block w-full px-3.5 py-2.5 rounded-lg text-sm text-blue-100 hover:bg-white/10 hover:text-white">
                Profile: <?= e(currentUserName()) ?> (<?= e($role) ?>)
            </a>
        </div>
    </div>
</nav>
