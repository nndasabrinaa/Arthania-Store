<?php

declare(strict_types=1);

require_once __DIR__ . '/../config/env.php';
require_once __DIR__ . '/../config/database.php';

$env = load_env(__DIR__ . '/../.env');
$method = strtoupper($_SERVER['REQUEST_METHOD'] ?? 'GET');
$rawUri = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH) ?: '/';

// Normalisasi path jika dijalankan di subfolder Apache Laragon (mis. /arthania-api/public/api/...)
$apiPos = strpos($rawUri, '/api/');
$path = $apiPos !== false ? substr($rawUri, $apiPos) : $rawUri;
$path = rtrim($path, '/') ?: '/';

// ============================================================================
// CORS (localhost Flutter Web + domain arthania.com)
// ============================================================================
$origin = $_SERVER['HTTP_ORIGIN'] ?? '';
$allowedOrigins = array_values(
    array_filter(array_map('trim', explode(',', env_value($env, 'ALLOWED_ORIGINS', 'https://arthania.com,https://www.arthania.com'))))
);

$isLocalOrigin = (bool) preg_match('/^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/i', $origin);
if ($origin !== '' && ($isLocalOrigin || in_array('*', $allowedOrigins, true) || in_array($origin, $allowedOrigins, true))) {
    header("Access-Control-Allow-Origin: {$origin}");
    header('Vary: Origin');
} elseif ($origin === '') {
    header('Access-Control-Allow-Origin: *');
}
header('Access-Control-Allow-Methods: GET, POST, PATCH, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization, X-Admin-Token');

if ($method === 'OPTIONS') {
    http_response_code(204);
    exit;
}

// ============================================================================
// Helpers
// ============================================================================
function send_json(array $data, int $status = 200): never
{
    http_response_code($status);
    header('Content-Type: application/json; charset=utf-8');
    echo json_encode($data, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

function read_json_body(): array
{
    $raw = file_get_contents('php://input');
    if ($raw === false || trim($raw) === '') {
        return [];
    }
    $decoded = json_decode($raw, true);
    if (!is_array($decoded)) {
        send_json(['error' => 'Body JSON tidak valid.'], 400);
    }
    return $decoded;
}

function generate_uuid_v4(): string
{
    $bytes = random_bytes(16);
    $bytes[6] = chr((ord($bytes[6]) & 0x0f) | 0x40);
    $bytes[8] = chr((ord($bytes[8]) & 0x3f) | 0x80);
    return vsprintf('%s%s-%s-%s-%s-%s%s%s', str_split(bin2hex($bytes), 4));
}

function generate_order_code(): string
{
    $chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    $suffix = '';
    for ($i = 0; $i < 4; $i++) {
        $suffix .= $chars[random_int(0, strlen($chars) - 1)];
    }
    return 'ART-' . date('Ymd') . '-' . $suffix;
}

function base_url(array $env): string
{
    $configured = rtrim(env_value($env, 'APP_URL', ''), '/');
    if ($configured !== '') {
        return $configured;
    }
    $scheme = (!empty($_SERVER['HTTPS']) && $_SERVER['HTTPS'] !== 'off') ? 'https' : 'http';
    $host = $_SERVER['HTTP_HOST'] ?? '127.0.0.1:8080';
    return "{$scheme}://{$host}";
}

function format_order_row(array $order, array $items): array
{
    return [
        'id' => $order['id'],
        'order_code' => $order['order_code'],
        'user_id' => $order['user_id'],
        'customer_name' => $order['customer_name'],
        'customer_email' => $order['customer_email'],
        'customer_note' => $order['customer_note'],
        'total_amount' => (int) $order['total_amount'],
        'qris_mode' => $order['qris_mode'],
        'status' => $order['status'],
        'proof_path' => $order['proof_path'],
        'proof_url' => $order['proof_url'],
        'created_at' => $order['created_at'],
        'updated_at' => $order['updated_at'],
        'order_items' => array_map(static fn (array $it): array => [
            'id' => $it['id'],
            'order_id' => $it['order_id'],
            'product_id' => $it['product_id'],
            'variant_id' => $it['variant_id'],
            'product_name_snapshot' => $it['product_name_snapshot'],
            'variant_name_snapshot' => $it['variant_name_snapshot'],
            'unit_price_snapshot' => (int) $it['unit_price_snapshot'],
            'quantity' => (int) $it['quantity'],
            'subtotal' => (int) $it['subtotal'],
        ], $items),
    ];
}

function verify_admin_token(array $env): void
{
    $expectedToken = trim(env_value($env, 'ADMIN_API_TOKEN', ''));
    if ($expectedToken !== '') {
        $provided = trim((string) ($_SERVER['HTTP_X_ADMIN_TOKEN'] ?? ''));
        if (!hash_equals($expectedToken, $provided)) {
            send_json(['error' => 'Unauthorized: X-Admin-Token tidak valid.'], 401);
        }
    }
}

function format_variant_row(array $v): array
{
    return [
        'id' => $v['id'],
        'product_id' => $v['product_id'],
        'name' => $v['name'],
        'price' => (int) $v['price'],
        'stock' => (int) $v['stock'],
        'is_active' => (bool) $v['is_active'],
        'sort_order' => (int) $v['sort_order'],
    ];
}

function format_product_row(array $p, array $variants = []): array
{
    return [
        'id' => $p['id'],
        'category' => $p['category'],
        'name' => $p['name'],
        'slug' => $p['slug'],
        'description' => $p['description'],
        'badge' => $p['badge'],
        'icon_key' => $p['icon_key'],
        'stock' => (int) $p['stock'],
        'estimation' => $p['estimation'],
        'warranty' => $p['warranty'],
        'is_active' => (bool) $p['is_active'],
        'sort_order' => (int) $p['sort_order'],
        'product_variants' => array_map('format_variant_row', $variants),
    ];
}

// ============================================================================
// Health Check
// ============================================================================
if ($method === 'GET' && ($path === '/' || $path === '/api' || $path === '/api/health')) {
    send_json([
        'ok' => true,
        'service' => "Arthania's Store Local API (Laragon)",
        'qris_mode_default' => 'static_fallback',
    ]);
}

// ============================================================================
// POST /api/qris/create  (tanpa butuh DB atau secret payment gateway)
// ============================================================================
if ($method === 'POST' && $path === '/api/qris/create') {
    $body = read_json_body();
    $orderCode = trim((string) ($body['order_code'] ?? ''));
    $amount = (int) round((float) ($body['amount'] ?? 0));

    if ($orderCode === '') {
        send_json(['error' => 'Field order_code wajib diisi.'], 400);
    }
    if ($amount <= 0) {
        send_json(['error' => 'Field amount harus lebih dari 0.'], 400);
    }

    send_json([
        'mode' => 'static_fallback',
        'order_code' => $orderCode,
        'amount' => $amount,
        'notice' => 'Mode lokal Laragon (static_fallback): nominal belum terkunci otomatis. Cek/masukkan nominal sesuai total pesanan di e-wallet atau bank.',
    ]);
}

// ============================================================================
// GET /api/proofs/{filename}  (serve file bukti transfer aman)
// ============================================================================
if ($method === 'GET' && preg_match('#^/api/proofs/([A-Za-z0-9._-]+)$#', $path, $matches)) {
    $filename = basename($matches[1]);
    $proofsDir = realpath(__DIR__ . '/../storage/proofs');
    $fullPath = $proofsDir !== false ? realpath($proofsDir . DIRECTORY_SEPARATOR . $filename) : false;

    if (
        $proofsDir === false ||
        $fullPath === false ||
        !str_starts_with($fullPath, $proofsDir . DIRECTORY_SEPARATOR) ||
        !is_file($fullPath)
    ) {
        send_json(['error' => 'File bukti transfer tidak ditemukan.'], 404);
    }

    $finfo = new finfo(FILEINFO_MIME_TYPE);
    $mime = $finfo->file($fullPath) ?: 'application/octet-stream';
    header("Content-Type: {$mime}");
    header('Cache-Control: private, max-age=300');
    readfile($fullPath);
    exit;
}

// Endpoint di bawah ini memerlukan koneksi MySQL Laragon
try {
    $pdo = create_pdo($env);
} catch (Throwable $e) {
    send_json([
        'error' => 'Gagal terhubung ke MySQL Laragon. Pastikan MySQL aktif dan sql/schema.sql sudah diimpor.',
    ], 500);
}

// ============================================================================
// POST /api/auth/register  (daftar akun baru -> role selalu customer)
// ============================================================================
if ($method === 'POST' && $path === '/api/auth/register') {
    $body = read_json_body();
    $fullName = trim((string) ($body['full_name'] ?? ''));
    $email = strtolower(trim((string) ($body['email'] ?? '')));
    $password = (string) ($body['password'] ?? '');

    if ($fullName === '') {
        send_json(['error' => 'Nama lengkap wajib diisi.'], 400);
    }
    if ($email === '' || filter_var($email, FILTER_VALIDATE_EMAIL) === false) {
        send_json(['error' => 'Format email tidak valid.'], 400);
    }
    if (strlen($password) < 6) {
        send_json(['error' => 'Password minimal 6 karakter.'], 400);
    }

    $checkStmt = $pdo->prepare('SELECT id FROM users WHERE email = :email LIMIT 1');
    $checkStmt->execute([':email' => $email]);
    if ($checkStmt->fetch()) {
        send_json(['error' => 'Email sudah terdaftar. Silakan masuk.'], 409);
    }

    $userId = generate_uuid_v4();
    $passwordHash = password_hash($password, PASSWORD_BCRYPT);

    $insert = $pdo->prepare(
        'INSERT INTO users (id, email, full_name, password_hash, role)
         VALUES (:id, :email, :full_name, :password_hash, :role)'
    );
    $insert->execute([
        ':id' => $userId,
        ':email' => $email,
        ':full_name' => $fullName,
        ':password_hash' => $passwordHash,
        ':role' => 'customer',
    ]);

    send_json([
        'data' => [
            'id' => $userId,
            'full_name' => $fullName,
            'email' => $email,
            'role' => 'customer',
        ],
    ], 201);
}

// ============================================================================
// POST /api/auth/login  (verifikasi password_verify terhadap tabel users)
// ============================================================================
if ($method === 'POST' && $path === '/api/auth/login') {
    $body = read_json_body();
    $email = strtolower(trim((string) ($body['email'] ?? '')));
    $password = (string) ($body['password'] ?? '');

    if ($email === '' || $password === '') {
        send_json(['error' => 'Email dan password wajib diisi.'], 400);
    }

    $stmt = $pdo->prepare('SELECT id, email, full_name, password_hash, role FROM users WHERE email = :email LIMIT 1');
    $stmt->execute([':email' => $email]);
    $user = $stmt->fetch();

    if (!$user || !password_verify($password, (string) $user['password_hash'])) {
        send_json(['error' => 'Email atau password salah. Pastikan akun sudah terdaftar.'], 401);
    }

    send_json([
        'data' => [
            'id' => $user['id'],
            'full_name' => $user['full_name'],
            'email' => $user['email'],
            'role' => $user['role'],
        ],
    ]);
}

// ============================================================================
// GET /api/products  (produk & varian aktif)
// ============================================================================
if ($method === 'GET' && $path === '/api/products') {
    $category = trim((string) ($_GET['category'] ?? ''));
    $includeInactive = ($_GET['include_inactive'] ?? '') === '1';

    $where = [];
    $params = [];
    if (!$includeInactive) {
        $where[] = 'is_active = 1';
    }
    if ($category !== '') {
        $where[] = 'category = :category';
        $params[':category'] = $category;
    }

    $sql = 'SELECT * FROM products'
        . (count($where) > 0 ? ' WHERE ' . implode(' AND ', $where) : '')
        . ' ORDER BY sort_order ASC, created_at ASC';
    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $products = $stmt->fetchAll();

    $variantSql = 'SELECT * FROM product_variants'
        . ($includeInactive ? '' : ' WHERE is_active = 1')
        . ' ORDER BY sort_order ASC, price ASC';
    $variants = $pdo->query($variantSql)->fetchAll();

    $variantsByProduct = [];
    foreach ($variants as $v) {
        $variantsByProduct[$v['product_id']][] = [
            'id' => $v['id'],
            'product_id' => $v['product_id'],
            'name' => $v['name'],
            'price' => (int) $v['price'],
            'stock' => (int) $v['stock'],
            'is_active' => (bool) $v['is_active'],
            'sort_order' => (int) $v['sort_order'],
        ];
    }

    $result = array_map(static fn (array $p): array => [
        'id' => $p['id'],
        'category' => $p['category'],
        'name' => $p['name'],
        'slug' => $p['slug'],
        'description' => $p['description'],
        'badge' => $p['badge'],
        'icon_key' => $p['icon_key'],
        'stock' => (int) $p['stock'],
        'estimation' => $p['estimation'],
        'warranty' => $p['warranty'],
        'is_active' => (bool) $p['is_active'],
        'sort_order' => (int) $p['sort_order'],
        'product_variants' => $variantsByProduct[$p['id']] ?? [],
    ], $products);

    send_json(['data' => $result]);
}

// ============================================================================
// POST /api/admin/products  (tambah produk + varian awal)
// ============================================================================
if ($method === 'POST' && $path === '/api/admin/products') {
    verify_admin_token($env);
    $body = read_json_body();

    $category = trim((string) ($body['category'] ?? 'mlbb_game'));
    $allowedCategories = ['mlbb_game', 'robux', 'apps_premium', 'joki_mlbb', 'other_games'];
    if (!in_array($category, $allowedCategories, true)) {
        send_json(['error' => 'Kategori produk tidak valid.'], 400);
    }

    $name = trim((string) ($body['name'] ?? ''));
    $description = trim((string) ($body['description'] ?? ''));
    $badge = trim((string) ($body['badge'] ?? ''));
    $iconKey = trim((string) ($body['icon_key'] ?? 'diamond')) ?: 'diamond';
    $stock = max(0, (int) ($body['stock'] ?? 50));
    $estimation = trim((string) ($body['estimation'] ?? '5-30 menit')) ?: '5-30 menit';
    $warranty = trim((string) ($body['warranty'] ?? 'Garansi penuh')) ?: 'Garansi penuh';
    $variantName = trim((string) ($body['initial_variant_name'] ?? ''));
    $variantPrice = max(0, (int) ($body['initial_variant_price'] ?? 0));

    if ($name === '' || $variantName === '') {
        send_json(['error' => 'Nama produk dan nama varian awal wajib diisi.'], 400);
    }

    $slugBase = strtolower(trim((string) preg_replace('/[^a-z0-9]+/i', '-', $name), '-')) ?: 'product';
    $slug = $slugBase . '-' . (time() % 100000);
    $productId = 'p-' . substr(bin2hex(random_bytes(4)), 0, 8);
    $variantId = 'v-' . substr(bin2hex(random_bytes(4)), 0, 8);

    $maxSort = (int) $pdo->query('SELECT COALESCE(MAX(sort_order), 0) FROM products')->fetchColumn();

    try {
        $pdo->beginTransaction();

        $insProduct = $pdo->prepare(
            'INSERT INTO products (id, category, name, slug, description, badge, icon_key, stock, estimation, warranty, is_active, sort_order)
             VALUES (:id, :category, :name, :slug, :description, :badge, :icon_key, :stock, :estimation, :warranty, 1, :sort_order)'
        );
        $insProduct->execute([
            ':id' => $productId,
            ':category' => $category,
            ':name' => $name,
            ':slug' => $slug,
            ':description' => $description,
            ':badge' => $badge !== '' ? $badge : null,
            ':icon_key' => $iconKey,
            ':stock' => $stock,
            ':estimation' => $estimation,
            ':warranty' => $warranty,
            ':sort_order' => $maxSort + 1,
        ]);

        $insVariant = $pdo->prepare(
            'INSERT INTO product_variants (id, product_id, name, price, stock, is_active, sort_order)
             VALUES (:id, :product_id, :name, :price, :stock, 1, 1)'
        );
        $insVariant->execute([
            ':id' => $variantId,
            ':product_id' => $productId,
            ':name' => $variantName,
            ':price' => $variantPrice,
            ':stock' => $stock,
        ]);

        $pdo->commit();
    } catch (Throwable $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        send_json(['error' => 'Gagal menambah produk baru ke database.'], 500);
    }

    $pStmt = $pdo->prepare('SELECT * FROM products WHERE id = :id LIMIT 1');
    $pStmt->execute([':id' => $productId]);
    $vStmt = $pdo->prepare('SELECT * FROM product_variants WHERE product_id = :pid ORDER BY sort_order ASC');
    $vStmt->execute([':pid' => $productId]);

    send_json(['data' => format_product_row($pStmt->fetch(), $vStmt->fetchAll())], 201);
}

// ============================================================================
// PATCH /api/admin/products/{product_id}  (update status aktif / stok / detail)
// ============================================================================
if ($method === 'PATCH' && preg_match('#^/api/admin/products/([A-Za-z0-9_-]+)$#', $path, $matches)) {
    verify_admin_token($env);
    $productId = $matches[1];
    $body = read_json_body();

    $check = $pdo->prepare('SELECT * FROM products WHERE id = :id LIMIT 1');
    $check->execute([':id' => $productId]);
    if (!$check->fetch()) {
        send_json(['error' => "Produk '{$productId}' tidak ditemukan."], 404);
    }

    $fields = [];
    $params = [':id' => $productId];

    if (array_key_exists('name', $body)) {
        $name = trim((string) $body['name']);
        if ($name === '') {
            send_json(['error' => 'Nama produk tidak boleh kosong.'], 400);
        }
        $fields[] = 'name = :name';
        $params[':name'] = $name;
    }
    if (array_key_exists('description', $body)) {
        $fields[] = 'description = :description';
        $params[':description'] = trim((string) $body['description']);
    }
    if (array_key_exists('estimation', $body)) {
        $fields[] = 'estimation = :estimation';
        $params[':estimation'] = trim((string) $body['estimation']);
    }
    if (array_key_exists('warranty', $body)) {
        $fields[] = 'warranty = :warranty';
        $params[':warranty'] = trim((string) $body['warranty']);
    }
    if (array_key_exists('badge', $body)) {
        $badge = trim((string) $body['badge']);
        $fields[] = 'badge = :badge';
        $params[':badge'] = $badge !== '' ? $badge : null;
    }
    if (array_key_exists('stock', $body)) {
        $stock = (int) $body['stock'];
        if ($stock < 0) {
            send_json(['error' => 'Stok tidak boleh negatif.'], 400);
        }
        $fields[] = 'stock = :stock';
        $params[':stock'] = $stock;
    }
    if (array_key_exists('is_active', $body)) {
        $fields[] = 'is_active = :is_active';
        $params[':is_active'] = filter_var($body['is_active'], FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
    }

    if (count($fields) === 0) {
        send_json(['error' => 'Tidak ada field yang diperbarui.'], 400);
    }

    $sql = 'UPDATE products SET ' . implode(', ', $fields) . ' WHERE id = :id';
    $upd = $pdo->prepare($sql);
    $upd->execute($params);

    $pStmt = $pdo->prepare('SELECT * FROM products WHERE id = :id LIMIT 1');
    $pStmt->execute([':id' => $productId]);
    $vStmt = $pdo->prepare('SELECT * FROM product_variants WHERE product_id = :pid ORDER BY sort_order ASC');
    $vStmt->execute([':pid' => $productId]);

    send_json(['data' => format_product_row($pStmt->fetch(), $vStmt->fetchAll())]);
}

// ============================================================================
// POST /api/admin/products/{product_id}/variants  (tambah varian baru)
// ============================================================================
if ($method === 'POST' && preg_match('#^/api/admin/products/([A-Za-z0-9_-]+)/variants$#', $path, $matches)) {
    verify_admin_token($env);
    $productId = $matches[1];
    $body = read_json_body();

    $check = $pdo->prepare('SELECT id FROM products WHERE id = :id LIMIT 1');
    $check->execute([':id' => $productId]);
    if (!$check->fetch()) {
        send_json(['error' => "Produk '{$productId}' tidak ditemukan."], 404);
    }

    $name = trim((string) ($body['name'] ?? ($body['label'] ?? '')));
    $price = (int) ($body['price'] ?? -1);
    $stock = (int) ($body['stock'] ?? -1);

    if ($name === '' || $price < 0 || $stock < 0) {
        send_json(['error' => 'Field name/label wajib diisi, price >= 0, dan stock >= 0.'], 400);
    }

    $sortStmt = $pdo->prepare('SELECT COALESCE(MAX(sort_order), 0) FROM product_variants WHERE product_id = :pid');
    $sortStmt->execute([':pid' => $productId]);
    $nextSort = ((int) $sortStmt->fetchColumn()) + 1;

    $variantId = 'v-' . substr(bin2hex(random_bytes(4)), 0, 8);
    $ins = $pdo->prepare(
        'INSERT INTO product_variants (id, product_id, name, price, stock, is_active, sort_order)
         VALUES (:id, :product_id, :name, :price, :stock, 1, :sort_order)'
    );
    $ins->execute([
        ':id' => $variantId,
        ':product_id' => $productId,
        ':name' => $name,
        ':price' => $price,
        ':stock' => $stock,
        ':sort_order' => $nextSort,
    ]);

    $vStmt = $pdo->prepare('SELECT * FROM product_variants WHERE id = :id LIMIT 1');
    $vStmt->execute([':id' => $variantId]);

    send_json(['data' => format_variant_row($vStmt->fetch())], 201);
}

// ============================================================================
// PATCH /api/admin/variants/{variant_id}  (update label/name, price, stock, is_active)
// ============================================================================
if ($method === 'PATCH' && preg_match('#^/api/admin/variants/([A-Za-z0-9_-]+)$#', $path, $matches)) {
    verify_admin_token($env);
    $variantId = $matches[1];
    $body = read_json_body();

    $check = $pdo->prepare('SELECT * FROM product_variants WHERE id = :id LIMIT 1');
    $check->execute([':id' => $variantId]);
    if (!$check->fetch()) {
        send_json(['error' => "Varian '{$variantId}' tidak ditemukan."], 404);
    }

    $fields = [];
    $params = [':id' => $variantId];

    if (array_key_exists('name', $body) || array_key_exists('label', $body)) {
        $name = trim((string) ($body['name'] ?? $body['label'] ?? ''));
        if ($name === '') {
            send_json(['error' => 'Nama/label varian tidak boleh kosong.'], 400);
        }
        $fields[] = 'name = :name';
        $params[':name'] = $name;
    }
    if (array_key_exists('price', $body)) {
        $price = (int) $body['price'];
        if ($price < 0) {
            send_json(['error' => 'Harga tidak boleh negatif.'], 400);
        }
        $fields[] = 'price = :price';
        $params[':price'] = $price;
    }
    if (array_key_exists('stock', $body)) {
        $stock = (int) $body['stock'];
        if ($stock < 0) {
            send_json(['error' => 'Stok tidak boleh negatif.'], 400);
        }
        $fields[] = 'stock = :stock';
        $params[':stock'] = $stock;
    }
    if (array_key_exists('is_active', $body)) {
        $fields[] = 'is_active = :is_active';
        $params[':is_active'] = filter_var($body['is_active'], FILTER_VALIDATE_BOOLEAN) ? 1 : 0;
    }

    if (count($fields) === 0) {
        send_json(['error' => 'Tidak ada field varian yang diperbarui.'], 400);
    }

    $sql = 'UPDATE product_variants SET ' . implode(', ', $fields) . ' WHERE id = :id';
    $upd = $pdo->prepare($sql);
    $upd->execute($params);

    $vStmt = $pdo->prepare('SELECT * FROM product_variants WHERE id = :id LIMIT 1');
    $vStmt->execute([':id' => $variantId]);

    send_json(['data' => format_variant_row($vStmt->fetch())]);
}

// ============================================================================
// GET /api/orders?customer_email=...  (daftar pesanan pembeli)
// ============================================================================
if ($method === 'GET' && $path === '/api/orders') {
    $customerEmail = trim((string) ($_GET['customer_email'] ?? ''));
    if ($customerEmail === '') {
        send_json(['error' => 'Query parameter customer_email wajib diisi.'], 400);
    }

    $stmt = $pdo->prepare('SELECT * FROM orders WHERE customer_email = :email ORDER BY created_at DESC');
    $stmt->execute([':email' => $customerEmail]);
    $orders = $stmt->fetchAll();

    $itemsByOrder = [];
    if (count($orders) > 0) {
        $ids = array_column($orders, 'id');
        $placeholders = implode(',', array_fill(0, count($ids), '?'));
        $itemStmt = $pdo->prepare("SELECT * FROM order_items WHERE order_id IN ({$placeholders})");
        $itemStmt->execute($ids);
        foreach ($itemStmt->fetchAll() as $it) {
            $itemsByOrder[$it['order_id']][] = $it;
        }
    }

    $data = array_map(
        static fn (array $o): array => format_order_row($o, $itemsByOrder[$o['id']] ?? []),
        $orders
    );

    send_json(['data' => $data]);
}

// ============================================================================
// POST /api/orders  (buat order + item snapshot, status awal `pending`)
// ============================================================================
if ($method === 'POST' && $path === '/api/orders') {
    $body = read_json_body();
    $orderCode = trim((string) ($body['order_code'] ?? '')) ?: generate_order_code();
    $userId = isset($body['user_id']) ? trim((string) $body['user_id']) : null;
    $customerName = trim((string) ($body['customer_name'] ?? ''));
    $customerEmail = trim((string) ($body['customer_email'] ?? ''));
    $customerNote = trim((string) ($body['customer_note'] ?? ($body['note'] ?? '')));
    $qrisMode = ($body['qris_mode'] ?? 'static_fallback') === 'dynamic'
        ? 'dynamic'
        : 'static_fallback';
    $rawItems = $body['items'] ?? ($body['order_items'] ?? []);

    if ($customerEmail === '') {
        send_json(['error' => 'Field customer_email wajib diisi.'], 400);
    }
    if (!is_array($rawItems) || count($rawItems) === 0) {
        send_json(['error' => 'Minimal harus ada 1 item pada field items.'], 400);
    }

    $computedTotal = 0;
    $normalizedItems = [];
    foreach ($rawItems as $item) {
        if (!is_array($item)) {
            continue;
        }
        $qty = max(1, (int) ($item['quantity'] ?? 1));
        $unitPrice = (int) ($item['unit_price_snapshot'] ?? ($item['unit_price'] ?? 0));
        $productName = trim((string) ($item['product_name_snapshot'] ?? ($item['product_name'] ?? '')));
        $variantName = trim((string) ($item['variant_name_snapshot'] ?? ($item['variant_name'] ?? '')));

        if ($productName === '' || $variantName === '' || $unitPrice < 0) {
            send_json(['error' => 'Setiap item wajib memiliki product_name_snapshot, variant_name_snapshot, dan unit_price_snapshot >= 0.'], 400);
        }

        $subtotal = $unitPrice * $qty;
        $computedTotal += $subtotal;
        $normalizedItems[] = [
            'id' => generate_uuid_v4(),
            'product_id' => $item['product_id'] ?? null,
            'variant_id' => $item['variant_id'] ?? null,
            'product_name_snapshot' => $productName,
            'variant_name_snapshot' => $variantName,
            'unit_price_snapshot' => $unitPrice,
            'quantity' => $qty,
            'subtotal' => $subtotal,
        ];
    }

    if (count($normalizedItems) === 0) {
        send_json(['error' => 'Daftar items tidak valid.'], 400);
    }

    $orderId = generate_uuid_v4();

    try {
        $pdo->beginTransaction();

        $insertOrder = $pdo->prepare(
            'INSERT INTO orders (id, order_code, user_id, customer_name, customer_email, customer_note, total_amount, qris_mode, status)
             VALUES (:id, :order_code, :user_id, :customer_name, :customer_email, :customer_note, :total_amount, :qris_mode, :status)'
        );
        $insertOrder->execute([
            ':id' => $orderId,
            ':order_code' => $orderCode,
            ':user_id' => $userId !== '' ? $userId : null,
            ':customer_name' => $customerName,
            ':customer_email' => $customerEmail,
            ':customer_note' => $customerNote,
            ':total_amount' => $computedTotal,
            ':qris_mode' => $qrisMode,
            ':status' => 'pending', // selalu mulai dari pending
        ]);

        $insertItem = $pdo->prepare(
            'INSERT INTO order_items (id, order_id, product_id, variant_id, product_name_snapshot, variant_name_snapshot, unit_price_snapshot, quantity, subtotal)
             VALUES (:id, :order_id, :product_id, :variant_id, :product_name_snapshot, :variant_name_snapshot, :unit_price_snapshot, :quantity, :subtotal)'
        );
        foreach ($normalizedItems as $ni) {
            $insertItem->execute([
                ':id' => $ni['id'],
                ':order_id' => $orderId,
                ':product_id' => $ni['product_id'],
                ':variant_id' => $ni['variant_id'],
                ':product_name_snapshot' => $ni['product_name_snapshot'],
                ':variant_name_snapshot' => $ni['variant_name_snapshot'],
                ':unit_price_snapshot' => $ni['unit_price_snapshot'],
                ':quantity' => $ni['quantity'],
                ':subtotal' => $ni['subtotal'],
            ]);
        }

        $pdo->commit();
    } catch (PDOException $e) {
        if ($pdo->inTransaction()) {
            $pdo->rollBack();
        }
        if ((int) ($e->errorInfo[1] ?? 0) === 1062) {
            send_json(['error' => "order_code '{$orderCode}' sudah digunakan."], 409);
        }
        send_json(['error' => 'Gagal menyimpan order ke database lokal.'], 500);
    }

    $orderStmt = $pdo->prepare('SELECT * FROM orders WHERE id = :id LIMIT 1');
    $orderStmt->execute([':id' => $orderId]);
    $savedOrder = $orderStmt->fetch();

    $itemsStmt = $pdo->prepare('SELECT * FROM order_items WHERE order_id = :order_id');
    $itemsStmt->execute([':order_id' => $orderId]);
    $savedItems = $itemsStmt->fetchAll();

    send_json(['data' => format_order_row($savedOrder, $savedItems)], 201);
}

// ============================================================================
// POST /api/orders/{order_code}/proof  (upload bukti transfer ke folder lokal)
// ============================================================================
if ($method === 'POST' && preg_match('#^/api/orders/([A-Za-z0-9_-]+)/proof$#', $path, $matches)) {
    $orderCode = $matches[1];

    $orderStmt = $pdo->prepare('SELECT * FROM orders WHERE order_code = :code OR id = :id LIMIT 1');
    $orderStmt->execute([':code' => $orderCode, ':id' => $orderCode]);
    $order = $orderStmt->fetch();
    if (!$order) {
        send_json(['error' => "Order '{$orderCode}' tidak ditemukan."], 404);
    }

    $file = $_FILES['proof'] ?? null;
    if (!is_array($file) || ($file['error'] ?? UPLOAD_ERR_NO_FILE) !== UPLOAD_ERR_OK) {
        send_json(['error' => 'Unggah file gambar melalui multipart field bernama "proof".'], 400);
    }

    $maxBytes = (int) env_value($env, 'MAX_PROOF_BYTES', '5242880');
    if (($file['size'] ?? 0) > $maxBytes) {
        send_json(['error' => 'Ukuran file melebihi batas maksimal 5 MB.'], 413);
    }

    $finfo = new finfo(FILEINFO_MIME_TYPE);
    $mime = $finfo->file($file['tmp_name']) ?: '';
    $allowedMime = [
        'image/png' => 'png',
        'image/jpeg' => 'jpg',
        'image/webp' => 'webp',
    ];
    if (!isset($allowedMime[$mime])) {
        send_json(['error' => 'Format file harus PNG, JPG, atau WebP.'], 415);
    }

    $proofsDir = __DIR__ . '/../storage/proofs';
    if (!is_dir($proofsDir)) {
        mkdir($proofsDir, 0775, true);
    }

    $ext = $allowedMime[$mime];
    $safeFilename = sprintf('%s_%d.%s', $orderCode, time(), $ext);
    $destination = $proofsDir . DIRECTORY_SEPARATOR . $safeFilename;

    if (!move_uploaded_file($file['tmp_name'], $destination)) {
        send_json(['error' => 'Gagal menyimpan file bukti transfer.'], 500);
    }

    $proofPath = 'proofs/' . $safeFilename;
    $proofUrl = base_url($env) . '/api/proofs/' . rawurlencode($safeFilename);

    $update = $pdo->prepare(
        'UPDATE orders SET proof_path = :proof_path, proof_url = :proof_url WHERE id = :id'
    );
    $update->execute([
        ':proof_path' => $proofPath,
        ':proof_url' => $proofUrl,
        ':id' => $order['id'],
    ]);

    send_json([
        'data' => [
            'order_code' => $orderCode,
            'proof_path' => $proofPath,
            'proof_url' => $proofUrl,
            'status' => $order['status'],
        ],
    ]);
}

// ============================================================================
// GET /api/admin/orders  (opsional untuk memantau daftar pesanan lokal)
// ============================================================================
if ($method === 'GET' && $path === '/api/admin/orders') {
    $expectedToken = trim(env_value($env, 'ADMIN_API_TOKEN', ''));
    if ($expectedToken !== '') {
        $provided = trim((string) ($_SERVER['HTTP_X_ADMIN_TOKEN'] ?? ''));
        if (!hash_equals($expectedToken, $provided)) {
            send_json(['error' => 'Unauthorized: X-Admin-Token tidak valid.'], 401);
        }
    }

    $statusFilter = trim((string) ($_GET['status'] ?? ''));
    $params = [];
    $sql = 'SELECT * FROM orders';
    if ($statusFilter !== '') {
        $sql .= ' WHERE status = :status';
        $params[':status'] = $statusFilter;
    }
    $sql .= ' ORDER BY created_at DESC';

    $stmt = $pdo->prepare($sql);
    $stmt->execute($params);
    $orders = $stmt->fetchAll();

    $itemsAll = $pdo->query('SELECT * FROM order_items')->fetchAll();
    $itemsByOrder = [];
    foreach ($itemsAll as $it) {
        $itemsByOrder[$it['order_id']][] = $it;
    }

    $data = array_map(
        static fn (array $o): array => format_order_row($o, $itemsByOrder[$o['id']] ?? []),
        $orders
    );

    send_json(['data' => $data]);
}

// ============================================================================
// PATCH /api/admin/orders/{order_code}/status
// ============================================================================
if ($method === 'PATCH' && preg_match('#^/api/admin/orders/([A-Za-z0-9_-]+)/status$#', $path, $matches)) {
    $expectedToken = trim(env_value($env, 'ADMIN_API_TOKEN', ''));
    if ($expectedToken !== '') {
        $provided = trim((string) ($_SERVER['HTTP_X_ADMIN_TOKEN'] ?? ''));
        if (!hash_equals($expectedToken, $provided)) {
            send_json(['error' => 'Unauthorized: X-Admin-Token tidak valid.'], 401);
        }
    }

    $orderCode = $matches[1];
    $body = read_json_body();
    $nextStatus = trim((string) ($body['status'] ?? ''));
    $allowedStatuses = ['pending', 'processing', 'completed', 'cancelled'];

    if (!in_array($nextStatus, $allowedStatuses, true)) {
        send_json([
            'error' => 'Status tidak valid. Gunakan salah satu: pending, processing, completed, cancelled.',
        ], 400);
    }

    $orderStmt = $pdo->prepare('SELECT * FROM orders WHERE order_code = :code OR id = :id LIMIT 1');
    $orderStmt->execute([':code' => $orderCode, ':id' => $orderCode]);
    $order = $orderStmt->fetch();
    if (!$order) {
        send_json(['error' => "Order '{$orderCode}' tidak ditemukan."], 404);
    }

    $update = $pdo->prepare('UPDATE orders SET status = :status WHERE id = :id');
    $update->execute([
        ':status' => $nextStatus,
        ':id' => $order['id'],
    ]);

    $order['status'] = $nextStatus;
    $itemsStmt = $pdo->prepare('SELECT * FROM order_items WHERE order_id = :order_id');
    $itemsStmt->execute([':order_id' => $order['id']]);

    send_json([
        'data' => format_order_row($order, $itemsStmt->fetchAll()),
    ]);
}

send_json(['error' => "Endpoint {$method} {$path} tidak ditemukan."], 404);
