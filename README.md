# Arthania's Store (`arthania.com`)

Aplikasi Web & Mobile berbasis **Flutter** + **Supabase** untuk toko produk digital **Arthania's Store**.

## Aset Lokal (`assets/images/`)
- `header.png` — banner atas (Login, Register, Landing, Kategori, Info & Guidelines)
- `ava_chibi_1.png` — avatar bulat Login/Register & halaman Kategori
- `ava_chibi.png` — ilustrasi karakter chibi Landing & Info Toko
- `qr_deco.png` — gambar QRIS pada halaman Pembayaran *(ganti dengan QRIS merchant aktif yang valid di-scan saat live jualan)*

## Alur Aplikasi (8 Step)
1. **Login** (email, password, lupa password, ke Daftar)
2. **Register** (nama lengkap, email, password, konfirmasi password)
3. **Landing Card** (top bar `arthania.com` + ikon X & WhatsApp, status & jam operasional, menu `Guidelines & Info Toko`, `Pricelist`, `Proofs`, serta tombol cepat WhatsApp)
4. **Pilih Kategori** (Top Up MLBB & Game, Top Up Robux, Aplikasi Premium, Joki MLBB, Other Games)
5. **Katalog / Pricelist** (pencarian, animasi Putar CD interaktif, kartu produk stok/estimasi/garansi, expandable varian & harga)
6. **Keranjang** (kontrol qty `-/+/Hapus`, subtotal & total otomatis, catatan ID & Server/email tujuan)
7. **Pembayaran QRIS** (QRIS, total bayar, unggah bukti transfer ke Supabase Storage, konfirmasi pesanan + tombol konfirmasi cepat WhatsApp)
8. **Info Toko & Guidelines** (profil, jam operasional, Order Guidelines & S&K, kontak admin, status pesanan realtime, dan akses terproteksi ke **Mode Admin / Kasir**)

## Menjalankan Lokal (Mode Preview sebelum Supabase diisi)
Saat `SUPABASE_URL` dan `SUPABASE_ANON_KEY` belum diisi, aplikasi otomatis berjalan menggunakan data lokal sementara sehingga seluruh alur dapat langsung diuji di Chrome:

```bash
flutter run -d chrome
```

> Untuk pratinjau **Mode Admin / Kasir** di mode lokal, login menggunakan email `admin@arthania.com`.

## Tahap 1 — Menghubungkan Supabase
1. Buat project baru di Supabase Dashboard.
2. Buka **SQL Editor** → salin & jalankan seluruh isi file [`supabase/schema.sql`](supabase/schema.sql).
   - Membuat tabel `profiles`, `products`, `product_variants`, `orders`, `order_items`
   - Mengaktifkan **RLS** di semua tabel
   - Membuat storage bucket private `payment-proofs` beserta policy owner/admin
   - Mengaktifkan **Realtime** untuk tabel `orders`
   - Mengisi seed data katalog produk & varian
3. Setelah mendaftar akun admin melalui aplikasi, jalankan SQL berikut di SQL Editor:
   ```sql
   update public.profiles
   set role = 'admin'
   where email = 'email_admin_kamu@gmail.com';
   ```
4. Jalankan Flutter Web dengan **Project URL** dan **`anon` (publishable) key** *(jangan pernah gunakan `service_role` key di klien!)*:
   ```bash
   flutter run -d chrome \
     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=eyJ...
   ```

## Tahap 2 — Build & Deploy Custom Domain (`arthania.com`)
1. Build web release:
   ```bash
   flutter build web --release \
     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=eyJ...
   ```
2. Deploy folder `build/web` ke **Vercel**, **Netlify**, atau **Cloudflare Pages**, lalu arahkan custom domain `arthania.com`.
3. Di **Supabase Dashboard → Authentication → URL Configuration**, daftarkan:
   - **Site URL**: `https://arthania.com`
   - **Redirect URLs**: `https://arthania.com/**` dan `http://localhost:*/**`
4. Opsional: ganti `assets/images/qr_deco.png` dengan QRIS aktif merchant, kompres `header.png` & `qr_deco.png` ke WebP agar loading web lebih cepat, dan aktifkan webhook/Edge Function untuk notifikasi pesanan masuk ke Telegram/email.
