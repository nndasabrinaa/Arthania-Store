<?php

declare(strict_types=1);

/**
 * Skrip bantu verifikasi koneksi PDO MySQL Laragon & isi tabel `arthania_store_local`.
 * Jalankan dari root repo:
 *   C:\laragon\bin\php\php-8.3.30-Win32-vs16-x64\php.exe backend_laragon/scripts/check_db.php
 */

require_once __DIR__ . '/../config/env.php';
require_once __DIR__ . '/../config/database.php';

$envPath = __DIR__ . '/../.env';
$env = load_env($envPath);

$host = env_value($env, 'DB_HOST', '127.0.0.1');
$port = env_value($env, 'DB_PORT', '3306');
$db = env_value($env, 'DB_DATABASE', env_value($env, 'DB_NAME', 'arthania_store_local'));
$user = env_value($env, 'DB_USERNAME', env_value($env, 'DB_USER', 'root'));

echo "=== Arthania's Store — Cek Koneksi MySQL Laragon ===\n";
echo "Env file : " . (is_file($envPath) ? "DITEMUKAN (.env)" : "BELUM ADA (memakai fallback default)") . "\n";
echo "Target   : mysql://{$user}@{$host}:{$port}/{$db}\n\n";

try {
    $pdo = create_pdo($env);
    echo "[OK] Koneksi PDO MySQL berhasil!\n";

    $tables = ['users', 'products', 'product_variants', 'orders', 'order_items'];
    foreach ($tables as $table) {
        try {
            $count = (int) $pdo->query("SELECT COUNT(*) FROM `{$table}`")->fetchColumn();
            echo sprintf("  - %-18s : %d baris\n", $table, $count);
        } catch (Throwable $e) {
            echo sprintf("  - %-18s : [BELUM ADA] Jalankan backend_laragon/sql/schema.sql\n", $table);
        }
    }
    exit(0);
} catch (Throwable $e) {
    echo "[GAGAL] Tidak bisa terhubung ke MySQL Laragon.\n";
    echo "Detail  : " . $e->getMessage() . "\n\n";
    echo "Pastikan:\n";
    echo "  1. Laragon sudah dibuka dan MySQL aktif (Start All).\n";
    echo "  2. Database `{$db}` sudah dibuat / diimpor dari backend_laragon/sql/schema.sql.\n";
    echo "  3. Nilai DB_HOST, DB_PORT, DB_DATABASE, DB_USERNAME, DB_PASSWORD di backend_laragon/.env sesuai.\n";
    exit(1);
}
