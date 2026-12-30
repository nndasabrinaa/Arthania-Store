<?php

declare(strict_types=1);

/**
 * Loader .env sederhana tanpa dependency Composer.
 * Membaca `backend_laragon/.env` (jika ada) ke array konfigurasi.
 */
function load_env(string $envPath): array
{
    $values = [];
    if (!is_file($envPath) || !is_readable($envPath)) {
        return $values;
    }

    $lines = file($envPath, FILE_IGNORE_NEW_LINES | FILE_SKIP_EMPTY_LINES);
    if ($lines === false) {
        return $values;
    }

    foreach ($lines as $line) {
        $trimmed = trim($line);
        if ($trimmed === '' || str_starts_with($trimmed, '#')) {
            continue;
        }
        $pos = strpos($trimmed, '=');
        if ($pos === false) {
            continue;
        }
        $key = trim(substr($trimmed, 0, $pos));
        $val = trim(substr($trimmed, $pos + 1));
        if (
            (str_starts_with($val, '"') && str_ends_with($val, '"')) ||
            (str_starts_with($val, "'") && str_ends_with($val, "'"))
        ) {
            $val = substr($val, 1, -1);
        }
        $values[$key] = $val;
    }

    return $values;
}

function env_value(array $env, string $key, string $default = ''): string
{
    if (array_key_exists($key, $env)) {
        return (string) $env[$key];
    }
    $fromOs = getenv($key);
    return $fromOs === false ? $default : (string) $fromOs;
}
