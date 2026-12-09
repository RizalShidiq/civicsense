<?php
/**
 * CLI Utility: Create or reset demo accounts with custom bcrypt passwords.
 * Usage: php bin/seed_demo.php
 */

if (PHP_SAPI !== 'cli') {
    http_response_code(403);
    exit('CLI only.');
}

require_once dirname(__DIR__) . '/config/database.php';

$demoPassword = $argv[1] ?? 'password';
$hash = password_hash($demoPassword, PASSWORD_BCRYPT);

executeQuery('UPDATE tb_user SET password_hash = ? WHERE id_user IN ("USR001","USR002","USR003")', [$hash]);
executeQuery('UPDATE tb_relawan SET password_hash = ? WHERE id_relawan IN ("RLA001","RLA002")', [$hash]);

echo "Updated demo account password hashes successfully.\n";
