<?php
/**
 * CivicSense Unified Web Command Center — Front Controller
 * Enforces session authentication and strict role-based access control (RBAC).
 */

define('CIVICSENSE_ENTRY', true);
require_once __DIR__ . '/config/app.php';

requireLogin('login.php');

$mnu = (string) ($_GET['mnu'] ?? 'home');

// Explicit allowlist of routes + permitted roles (eliminates broken access control & LFI)
$routes = [
    'home'            => ['file' => 'home.php',                   'roles' => ['Admin', 'Staf', 'Pimpinan', 'Relawan']],
    'laporan'         => ['file' => 'laporan/laporan.php',        'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'detail_laporan'  => ['file' => 'laporan/detail_laporan.php', 'roles' => ['Admin', 'Staf', 'Pimpinan', 'Relawan']],
    'laporan_serupa'  => ['file' => 'laporan/laporan_serupa.php', 'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'tindak_lanjut'   => ['file' => 'laporan/tindak_lanjut.php',  'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'buat_laporan'    => ['file' => 'laporan/buat_laporan.php',   'roles' => ['Relawan', 'Admin', 'Staf']],
    'dlaporan'        => ['file' => 'laporan/dlaporan.php',       'roles' => ['Relawan']],
    'tindakan'        => ['file' => 'tindakan/tindakan.php',      'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'relawan'         => ['file' => 'relawan/relawan.php',        'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'profil_relawan'  => ['file' => 'relawan/profil_relawan.php', 'roles' => ['Relawan']],
    'user'            => ['file' => 'user/user.php',              'roles' => ['Admin']],
    'profil'          => ['file' => 'user/profil.php',            'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'wa'              => ['file' => 'wa/wa.php',                  'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'chatbot'         => ['file' => 'chatbot/chatbot.php',        'roles' => ['Admin', 'Staf', 'Pimpinan']],
    'logout'          => ['file' => 'logout.php',                 'roles' => ['Admin', 'Staf', 'Pimpinan', 'Relawan']],
];

if (!isset($routes[$mnu])) {
    $mnu = 'home';
}

if ($mnu === 'logout') {
    require __DIR__ . '/logout.php';
    exit;
}

$target = $routes[$mnu];
?>
<!DOCTYPE html>
<html lang="en">
<?php require __DIR__ . '/partials/header.php'; ?>
<body class="bg-slate-50 text-slate-900 min-h-screen flex flex-col">
    <?php require __DIR__ . '/partials/menu.php'; ?>

    <main class="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-6">
        <?php
        if (!in_array(currentUserRole(), $target['roles'], true)) {
            requireRoles($target['roles']);
        } else {
            require __DIR__ . '/' . $target['file'];
        }
        ?>
    </main>

    <footer class="border-t border-slate-200 bg-white py-4 text-center text-xs text-slate-500">
        CivicSense &mdash; Multi-Channel Civic Intelligence Platform &middot; ISTN Unity Lab (APICTA 2025)
    </footer>
</body>
</html>
