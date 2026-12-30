/// Konfigurasi terpusat Arthania's Store.
///
/// PENTING: Jangan pernah menaruh `service_role` key di sisi klien.
/// Hanya gunakan Project URL dan `anon` (publishable) key.
///
/// Saat siap menghubungkan Supabase, kamu bisa:
/// 1) Mengisi defaultValue di bawah ini, ATAU
/// 2) Menjalankan dengan `--dart-define`:
///    flutter run -d chrome \
///      --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///      --dart-define=SUPABASE_ANON_KEY=eyJ...
class AppConfig {
  AppConfig._();

  // --- Supabase ---
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  /// True jika Supabase sudah diisi dengan URL & anon key valid.
  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().startsWith('http') &&
      supabaseAnonKey.trim().length > 20;

  // --- Backend Lokal Laragon (sebelum migrasi penuh ke Supabase) ---
  /// Contoh:
  ///   flutter run -d chrome --no-web-resources-cdn \
  ///     --dart-define=API_BASE_URL=http://127.0.0.1:8080
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get normalizedApiBaseUrl {
    final trimmed = apiBaseUrl.trim();
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  /// True jika memakai backend REST lokal (Laragon) saat Supabase belum aktif.
  static bool get isLocalApiConfigured =>
      !isSupabaseConfigured && normalizedApiBaseUrl.startsWith('http');

  static const String paymentProofsBucket = 'payment-proofs';

  /// Opsional: endpoint backend / Supabase Edge Function untuk QRIS dinamis.
  /// Kosongkan saat mode lokal (otomatis memakai `API_BASE_URL/api/qris/create`
  /// jika `API_BASE_URL` diset, atau `staticFallback` lokal).
  /// PENTING: Jangan pernah menaruh server key / secret key payment gateway di klien.
  static const String qrisEndpointUrl = String.fromEnvironment(
    'QRIS_ENDPOINT_URL',
    defaultValue: String.fromEnvironment(
      'QRIS_DYNAMIC_ENDPOINT_URL',
      defaultValue: '',
    ),
  );

  static String get resolvedQrisEndpointUrl {
    final explicit = qrisEndpointUrl.trim();
    if (explicit.startsWith('http')) return explicit;
    if (isLocalApiConfigured) return '$normalizedApiBaseUrl/api/qris/create';
    return '';
  }

  static bool get isDynamicQrisConfigured =>
      resolvedQrisEndpointUrl.startsWith('http');

  // --- Identitas & Kontak Toko ---
  static const String storeName = "Arthania's Store";
  static const String storeDomain = 'arthania.com';
  static const String storeTagline =
      'your little corner for gaming & premium needs';
  static const String storeStatus = 'status: open daily';
  static const String storeWorkHours = 'work hours: 06.00-00.00';

  // --- Tautan Eksternal ---
  static const String proofsUrl =
      'https://whatsapp.com/channel/0029VavLRjw5q08TzxdEic2h';
  static const String xUrl = 'https://x.com/columbjna';
  static const String xHandle = '@columbjna';
  static const String whatsappPhoneDisplay = '0819-7370-2673';
  static const String whatsappBaseUrl = 'https://wa.me/6281973702673';

  static String whatsappOrderUrl({
    required String orderCode,
    required String totalFormatted,
    required String note,
  }) {
    final message =
        "Halo Admin Arthania's Store! ♡\n"
        'Saya sudah konfirmasi pesanan:\n'
        'Kode Order: $orderCode\n'
        'Total: $totalFormatted\n'
        'Catatan: $note\n'
        'Mohon segera diproses ya, terima kasih!';
    return '$whatsappBaseUrl?text=${Uri.encodeComponent(message)}';
  }

  // --- Aset Lokal (tanpa spasi/tanda kurung agar aman di web) ---
  static const String headerBannerAsset = 'assets/images/header.png';
  static const String loginAvatarAsset = 'assets/images/ava_chibi_1.png';
  static const String infoChibiAsset = 'assets/images/ava_chibi.png';
  static const String qrisAsset = 'assets/images/qr_deco.png';
  static const String pemesananGifAsset = 'assets/images/pemesanan.gif';

  // --- Akun Demo Admin (hanya aktif saat mode Preview / sebelum Supabase diisi) ---
  static const String demoAdminEmail = 'admin@arthania.com';
}
