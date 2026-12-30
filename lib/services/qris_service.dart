import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

/// Mode QRIS yang digunakan pada halaman Pembayaran.
enum QrisMode {
  /// QRIS dinamis dari backend / Edge Function / payment gateway.
  /// Nominal sudah terkunci otomatis di dalam payload EMVCo (`qrString`)
  /// atau gambar QR (`qrImageUrl`).
  dynamic,

  /// Mode preview lokal menggunakan gambar QR statis / dekoratif.
  /// Pembeli tetap perlu memeriksa/memasukkan nominal secara manual.
  staticFallback,
}

/// Hasil pembuatan QRIS untuk satu pesanan.
class QrisPayload {
  const QrisPayload({
    required this.mode,
    required this.orderCode,
    required this.amount,
    this.qrString,
    this.qrImageUrl,
    this.expiresAt,
    this.notice,
  });

  final QrisMode mode;
  final String orderCode;
  final int amount;

  /// Payload EMVCo QRIS (jika tersedia, dirender menggunakan `qr_flutter`).
  final String? qrString;

  /// URL gambar QRIS dari backend/payment gateway (alternatif `qrString`).
  final String? qrImageUrl;

  final DateTime? expiresAt;
  final String? notice;

  bool get isDynamic => mode == QrisMode.dynamic;

  bool get hasQrString => qrString != null && qrString!.trim().isNotEmpty;

  bool get hasQrImageUrl => qrImageUrl != null && qrImageUrl!.trim().isNotEmpty;

  factory QrisPayload.fromJson(
    Map<String, dynamic> json, {
    required String fallbackOrderCode,
    required int fallbackAmount,
  }) {
    final rawMode = (json['mode'] ?? '').toString().trim().toLowerCase();
    final qrString = _pickNonEmptyString(json['qr_string']);
    final qrImageUrl = _pickNonEmptyString(json['qr_image_url']);
    final isDynamic =
        rawMode == 'dynamic' && (qrString != null || qrImageUrl != null);

    return QrisPayload(
      mode: isDynamic ? QrisMode.dynamic : QrisMode.staticFallback,
      orderCode: _pickNonEmptyString(json['order_code']) ?? fallbackOrderCode,
      amount: (json['amount'] as num?)?.toInt() ?? fallbackAmount,
      qrString: qrString,
      qrImageUrl: qrImageUrl,
      expiresAt: DateTime.tryParse((json['expires_at'] ?? '').toString()),
      notice: _pickNonEmptyString(json['notice']),
    );
  }

  static String? _pickNonEmptyString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

/// Kontrak adapter backend untuk menghasilkan QRIS dinamis.
///
/// Kontrak request ke Supabase Edge Function (`supabase/functions/create-qris`):
///   `POST { "order_code": "ART-...", "amount": 25000, "customer_email": "a@b.com" }`
/// Kontrak response:
///   `{ "mode": "dynamic" | "static_fallback", "qr_string"?: "...", "qr_image_url"?: "...", "expires_at"?: "ISO-8601", "amount": 25000, "order_code": "ART-..." }`
abstract class QrisDynamicGateway {
  Future<QrisPayload> createDynamicQris({
    required String orderCode,
    required int amount,
    String? customerEmail,
  });
}

/// Implementasi HTTP yang memanggil endpoint backend dari
/// `--dart-define=QRIS_ENDPOINT_URL=...` (tanpa secret/server key di klien).
class HttpQrisDynamicGateway implements QrisDynamicGateway {
  HttpQrisDynamicGateway({
    required this.endpointUrl,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final String endpointUrl;
  final http.Client _httpClient;

  @override
  Future<QrisPayload> createDynamicQris({
    required String orderCode,
    required int amount,
    String? customerEmail,
  }) async {
    final uri = Uri.parse(endpointUrl.trim());
    final headers = <String, String>{
      'Content-Type': 'application/json',
      // Jika Supabase anon/publishable key tersedia, teruskan sebagai apikey
      // standar Supabase Edge Function (JANGAN pernah pakai service_role!).
      if (AppConfig.supabaseAnonKey.trim().isNotEmpty) ...{
        'apikey': AppConfig.supabaseAnonKey.trim(),
        'Authorization': 'Bearer ${AppConfig.supabaseAnonKey.trim()}',
      },
    };

    final response = await _httpClient
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'order_code': orderCode,
            'amount': amount,
            if (customerEmail != null && customerEmail.trim().isNotEmpty)
              'customer_email': customerEmail.trim(),
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Endpoint QRIS mengembalikan HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map) {
      throw const FormatException('Respons JSON endpoint QRIS tidak valid.');
    }

    return QrisPayload.fromJson(
      Map<String, dynamic>.from(decoded),
      fallbackOrderCode: orderCode,
      fallbackAmount: amount,
    );
  }
}

/// Layanan QRIS terpisah untuk Arthania's Store.
///
/// Mendukung dua mode:
/// - `QrisMode.dynamic`: saat `--dart-define=QRIS_ENDPOINT_URL` diset (atau
///   adapter `dynamicGateway` diinjeksi) dan backend mengembalikan QR dinamis.
/// - `QrisMode.staticFallback`: default lokal saat belum ada gateway aktif.
///
/// KEAMANAN: Jangan pernah menaruh secret key / server key payment gateway
/// di kode klien Flutter Web.
class QrisService {
  QrisService({this.dynamicGateway});

  /// Factory standar aplikasi: otomatis memakai `HttpQrisDynamicGateway`
  /// hanya jika `QRIS_ENDPOINT_URL` sudah diset via `--dart-define`.
  factory QrisService.fromConfig() {
    final resolved = AppConfig.resolvedQrisEndpointUrl;
    if (resolved.startsWith('http')) {
      return QrisService(
        dynamicGateway: HttpQrisDynamicGateway(
          endpointUrl: resolved,
        ),
      );
    }
    return QrisService();
  }

  final QrisDynamicGateway? dynamicGateway;

  Future<QrisPayload> createPaymentQris({
    required String orderCode,
    required int amount,
    String? customerEmail,
  }) async {
    final gateway = dynamicGateway;
    if (gateway != null) {
      try {
        final payload = await gateway.createDynamicQris(
          orderCode: orderCode,
          amount: amount,
          customerEmail: customerEmail,
        );
        if (payload.isDynamic) {
          return payload;
        }
        return QrisPayload(
          mode: QrisMode.staticFallback,
          orderCode: payload.orderCode,
          amount: payload.amount,
          notice: payload.notice ??
              'Mode Statis (Preview): nominal belum terkunci otomatis. '
                  'Mohon cek/masukkan nominal sesuai total pesanan.',
        );
      } catch (_) {
        // Fallback aman ke mode statis jika endpoint dinamis gagal dihubungi.
        return QrisPayload(
          mode: QrisMode.staticFallback,
          orderCode: orderCode,
          amount: amount,
          notice:
              'QRIS dinamis belum dapat dijangkau. Gunakan QR statis sementara '
              'dan pastikan nominal transfer sesuai total pesanan.',
        );
      }
    }

    return QrisPayload(
      mode: QrisMode.staticFallback,
      orderCode: orderCode,
      amount: amount,
      notice:
          'Mode Statis (Preview): nominal belum terkunci otomatis. '
          'Mohon cek/masukkan nominal sesuai total pesanan di e-wallet atau bank.',
    );
  }
}
