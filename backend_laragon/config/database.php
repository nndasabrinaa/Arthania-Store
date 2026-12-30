<?php

declare(strict_types=1);

/**
 * Koneksi PDO MySQL untuk backend lokal Laragon.
 * Mendukung kunci standar (DB_DATABASE, DB_USERNAME, DB_PASSWORD)
 * maupun alias lama (DB_NAME, DB_USER, DB_PASS) dengan fallback aman.
 */
function create_pdo(array $env): PDO
{
    $host = env_value($env, 'DB_HOST', '127.0.0.1');
    $port = env_value($env, 'DB_PORT', '3306');
    $dbName = env_value($env, 'DB_DATABASE', env_value($env, 'DB_NAME', 'arthania_store_local'));
    $user = env_value($env, 'DB_USERNAME', env_value($env, 'DB_USER', 'root'));
    $pass = env_value($env, 'DB_PASSWORD', env_value($env, 'DB_PASS', ''));

    $dsn = sprintf('mysql:host=%s;port=%s;dbname=%s;charset=utf8mb4', $host, $port, $dbName);

    return new PDO($dsn, $user, $pass, [
        PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
        PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
        PDO::ATTR_EMULATE_PREPARES => false,
    ]);
}
