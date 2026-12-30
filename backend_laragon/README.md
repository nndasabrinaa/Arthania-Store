# Arthania's Store — Backend Lokal Sementara (Laragon)

API REST JSON berbasis **PHP 8+ & MySQL (PDO)** dengan **CORS** untuk Flutter Web localhost, dirancang selaras dengan kontrak data **Supabase** (`order_code`, `customer_email`, `customer_note`, `total_amount`, `qris_mode`, `proof_path`, `status`) agar migrasi ke Supabase nanti tidak perlu merombak UI Flutter.

---

## 1. Langkah Menjalankan di Laragon

1. Buka **Laragon** → klik **Start All** (pastikan **MySQL** aktif).
2. Impor skema & seed data [`sql/schema.sql`](sql/schema.sql) lewat **HeidiSQL / phpMyAdmin** atau terminal:
   ```powershell
   C:\laragon\bin\mysql\mysql-*\bin\mysql.exe -u root < backend_laragon\sql\schema.sql
   ```
3. Salin file konfigurasi lokal (tanpa secret payment gateway):
   ```powershell
   Copy-Item backend_laragon\.env.example backend_laragon\.env
   ```
4. **Cara termudah menjalankan API** (PHP built-in server bawaan Laragon):
   ```powershell
   C:\laragon\bin\php\php-8.3.30-Win32-vs16-x64\php.exe `
     -S 127.0.0.1:8080 `
     -t backend_laragon\public `
     backend_laragon\public\index.php
   ```
   *(Atau arahkan Virtual Host / Document Root Laragon ke `backend_laragon\public`, lalu akses `http://arthania-api.test/api/products`.)*
5. Cek kesehatan server:
   - `GET http://127.0.0.1:8080/api/health`
   - `GET http://127.0.0.1:8080/api/products`

---

## 2. Daftar Endpoint & Contoh Payload

### `GET /api/products`
Query opsional: `?category=mlbb_game` atau `?include_inactive=1`

**Response `200`:**
```json
{
  "data": [
    {
      "id": "p-wdp",
      "category": "mlbb_game",
      "name": "Weekly Diamond Pass (WDP)",
      "slug": "mlbb-wdp",
      "stock": 100,
      "estimation": "5-15 menit",
      "warranty": "Garansi aman & legal",
      "is_active": true,
      "product_variants": [
        { "id": "v-wdp-1", "product_id": "p-wdp", "name": "WDP 1x", "price": 25000, "stock": 100, "is_active": true }
      ]
    }
  ]
}
```

### `POST /api/qris/create`
**Request:**
```json
{
  "order_code": "ART-20261230-AB12",
  "amount": 25000,
  "customer_email": "pembeli@example.com"
}
```

**Response `200` (lokal):**
```json
{
  "mode": "static_fallback",
  "order_code": "ART-20261230-AB12",
  "amount": 25000,
  "notice": "Mode lokal Laragon (static_fallback): nominal belum terkunci otomatis. Cek/masukkan nominal sesuai total pesanan di e-wallet atau bank."
}
```

> Untuk menguji langsung di halaman Pembayaran Flutter Web:
> ```bash
> flutter run -d chrome --no-web-resources-cdn \
>   --dart-define=QRIS_ENDPOINT_URL=http://127.0.0.1:8000/api/qris/create
> ```

### `POST /api/orders`
Status awal selalu dipaksa `pending` di server.

**Request:**
```json
{
  "order_code": "ART-20261230-AB12",
  "customer_name": "Nadia Putri",
  "customer_email": "nadia@example.com",
  "customer_note": "ID: 12345678 (2345)",
  "qris_mode": "static_fallback",
  "items": [
    {
      "product_id": "p-wdp",
      "variant_id": "v-wdp-1",
      "product_name_snapshot": "Weekly Diamond Pass (WDP)",
      "variant_name_snapshot": "WDP 1x",
      "unit_price_snapshot": 25000,
      "quantity": 1
    }
  ]
}
```

**Response `201`:**
```json
{
  "data": {
    "id": "uuid-v4",
    "order_code": "ART-20261230-AB12",
    "customer_name": "Nadia Putri",
    "customer_email": "nadia@example.com",
    "customer_note": "ID: 12345678 (2345)",
    "total_amount": 25000,
    "qris_mode": "static_fallback",
    "status": "pending",
    "proof_path": null,
    "proof_url": null,
    "order_items": [
      {
        "product_name_snapshot": "Weekly Diamond Pass (WDP)",
        "variant_name_snapshot": "WDP 1x",
        "unit_price_snapshot": 25000,
        "quantity": 1,
        "subtotal": 25000
      }
    ]
  }
}
```

### `POST /api/orders/{order_code}/proof`
Kirim `multipart/form-data` dengan field **`proof`** (PNG / JPG / WebP, maks. 5 MB).

**Contoh curl:**
```bash
curl -X POST http://127.0.0.1:8000/api/orders/ART-20261230-AB12/proof \
  -F "proof=@bukti.png"
```

**Response `200`:**
```json
{
  "data": {
    "order_code": "ART-20261230-AB12",
    "proof_path": "proofs/ART-20261230-AB12_1798628000.png",
    "proof_url": "http://127.0.0.1:8000/api/proofs/ART-20261230-AB12_1798628000.png",
    "status": "pending"
  }
}
```

### `PATCH /api/admin/orders/{order_code}/status`
Nilai status yang valid: `pending`, `processing`, `completed`, `cancelled`.
Jika `ADMIN_API_TOKEN` diisi di `.env`, sertakan header `X-Admin-Token: <token>`.

**Request:**
```json
{ "status": "processing" }
```

**Response `200`:** mengembalikan object `data` order lengkap dengan status terbaru.

---

## 3. Catatan Keamanan
- Jangan pernah menaruh `PAYMENT_GATEWAY_SERVER_KEY` atau `service_role` key di kode Flutter Web atau repo publik.
- Folder `storage/proofs/*` dan `.env` sudah masuk `backend_laragon/.gitignore` agar bukti bayar pelanggan & konfigurasi lokal tidak ikut ter-commit.
- Validasi upload memeriksa **MIME asli** file dengan `finfo`, bukan hanya ekstensi nama file.

---

## 4. Panduan Singkat Migrasi ke Supabase (Tanpa Rombak UI)

| Komponen Laragon Lokal | Padanan di Supabase |
|---|---|
| `sql/schema.sql` (MySQL) | `supabase/schema.sql` (PostgreSQL) — selaraskan kolom `customer_note`, `qris_mode`, `proof_path` jika belum ada |
| `POST /api/qris/create` | Edge Function **`create-qris`** (`supabase/functions/create-qris/index.ts`) dengan secret `PAYMENT_GATEWAY_URL` & `PAYMENT_GATEWAY_SERVER_KEY` di `supabase secrets set` |
| `PATCH /api/admin/orders/{code}/status` (manual/gateway) | Edge Function **`qris-webhook`** untuk menerima callback payment gateway, memverifikasi signature HMAC/server key di server, lalu mengubah status `pending` → `processing` / `completed` |
| Folder lokal `storage/proofs/` | Supabase **Storage bucket `proofs`** (private) + policy RLS: pembeli hanya upload/baca folder `<auth.uid()>/...`, admin bisa baca semua |
| Header `X-Admin-Token` lokal | **Supabase Auth + RLS** berbasis `public.is_admin()` (`profiles.role = 'admin'`) |
| Flutter `--dart-define` lokal | Ganti ke `SUPABASE_URL`, `SUPABASE_ANON_KEY`, dan `QRIS_ENDPOINT_URL=https://<ref>.supabase.co/functions/v1/create-qris` |
