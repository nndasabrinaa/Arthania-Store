# Script opsional untuk mengunduh font OFL Google Fonts (Fredoka, Nunito, Pacifico)
# ke folder assets/fonts/ agar aplikasi Flutter Web berjalan 100% offline-safe.
#
# Cara pakai (dari root folder arthania_store):
#   powershell -ExecutionPolicy Bypass -File scripts/download_fonts.ps1
#
# Setelah selesai, hapus tanda komentar pada blok `fonts:` di pubspec.yaml lalu
# jalankan `flutter pub get`.

$ErrorActionPreference = "Stop"
$targetDir = Join-Path $PSScriptRoot "..\assets\fonts"
New-Item -ItemType Directory -Force -Path $targetDir | Out-Null

$fonts = @(
    @{ Name = "Fredoka-Regular.ttf";    Url = "https://github.com/google/fonts/raw/main/ofl/fredoka/Fredoka%5Bwdth%2Cwght%5D.ttf" },
    @{ Name = "Nunito-Regular.ttf";     Url = "https://github.com/google/fonts/raw/main/ofl/nunito/Nunito%5Bwght%5D.ttf" },
    @{ Name = "Pacifico-Regular.ttf";   Url = "https://github.com/google/fonts/raw/main/ofl/pacifico/Pacifico-Regular.ttf" }
)

Write-Host "Catatan: Fredoka dan Nunito di repo google/fonts berupa Variable Font." -ForegroundColor Yellow
Write-Host "Untuk weight terpisah (Medium/SemiBold/Bold/ExtraBold), unduh static TTF" -ForegroundColor Yellow
Write-Host "dari Google Fonts (klik Download family -> folder static/)." -ForegroundColor Yellow
Write-Host ""

foreach ($f in $fonts) {
    $outFile = Join-Path $targetDir $f.Name
    Write-Host "Mengunduh $($f.Name)..."
    Invoke-WebRequest -Uri $f.Url -OutFile $outFile
}

Write-Host "Selesai! Cek folder: $targetDir" -ForegroundColor Green
