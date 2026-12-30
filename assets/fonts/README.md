# Panduan Font Lokal Arthania's Store (Offline-Safe Flutter Web)

Aplikasi saat ini **aman dijalankan tanpa file font lokal** karena:
- `GoogleFonts.config.allowRuntimeFetching = false;` (mencegah `TypeError: Failed to fetch` ke `fonts.gstatic.com` saat offline atau jaringan terblokir).
- `ArthaniaTypography` memakai nama keluarga `Fredoka` / `Nunito` / `Pacifico` dengan **rounded system fallback**.

## Rekomendasi Font (Mirip `image_bf3b96.webp`)
1. **Display / Judul Toko (rounded, playful, sedikit chubby):**
   - **Fredoka** (OFL — https://fonts.google.com/specimen/Fredoka)
   - Alternatif serupa: *Baloo 2* atau *DynaPuff*.
2. **Body / Label / Form / Angka (rounded bersih & empuk):**
   - **Nunito** (OFL — https://fonts.google.com/specimen/Nunito)
   - Alternatif serupa: *Quicksand* atau *Varela Round*.
3. **Script Accent (opsional, untuk aksen brand/tagline manis):**
   - **Pacifico** (OFL — https://fonts.google.com/specimen/Pacifico)
   - Alternatif serupa: *Sacramento* atau *Mali*.

## Cara Memasang (2 Pilihan)

### Opsi A — Otomatis (PowerShell)
Jalankan dari root folder proyek:
```powershell
powershell -ExecutionPolicy Bypass -File scripts/download_fonts.ps1
```

### Opsi B — Unduh Manual
Letakkan file `.ttf` dengan nama berikut langsung di folder `assets/fonts/`:
- `Fredoka-Regular.ttf`, `Fredoka-Medium.ttf`, `Fredoka-SemiBold.ttf`, `Fredoka-Bold.ttf`
- `Nunito-Regular.ttf`, `Nunito-Medium.ttf`, `Nunito-SemiBold.ttf`, `Nunito-Bold.ttf`, `Nunito-ExtraBold.ttf`
- `Pacifico-Regular.ttf`

## Setelah File Ada di `assets/fonts/`
1. Buka `pubspec.yaml`, lalu hapus tanda komentar `#` pada blok `fonts:`.
2. Jalankan `flutter pub get`.
3. Restart / rebuild aplikasi (`flutter run -d chrome` atau `flutter build web --release --no-web-resources-cdn`).
