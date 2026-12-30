import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/app_user.dart';
import 'local_mock_store.dart';

/// Datasource autentikasi.
/// - Saat `SUPABASE_URL` & `SUPABASE_ANON_KEY` diisi: memakai Supabase Auth + `profiles`.
/// - Saat `API_BASE_URL` diisi (Laragon lokal): memanggil `POST /api/auth/login` dan
///   `POST /api/auth/register` yang diverifikasi terhadap tabel MySQL `users`
///   (`password_hash` / `password_verify` — tanpa bypass login).
/// - Fallback `LocalMockStore` hanya aktif saat offline tanpa API / unit test.
class AuthRemoteDatasource {
  AuthRemoteDatasource({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  AppUser? _localApiSessionUser;

  SupabaseClient? get _client =>
      AppConfig.isSupabaseConfigured ? Supabase.instance.client : null;

  bool get _useLocalApi => AppConfig.isLocalApiConfigured;

  Future<AppUser?> getCurrentUser() async {
    final client = _client;
    if (client == null && _useLocalApi) {
      return _localApiSessionUser;
    }
    if (client == null) {
      return LocalMockStore.instance.currentUser;
    }

    final authUser = client.auth.currentUser;
    if (authUser == null) return null;

    final profile = await client
        .from('profiles')
        .select('id, full_name, email, role')
        .eq('id', authUser.id)
        .maybeSingle();

    if (profile != null) {
      return AppUser.fromProfileMap(profile);
    }

    return AppUser(
      id: authUser.id,
      fullName: (authUser.userMetadata?['full_name'] ?? '').toString(),
      email: authUser.email ?? '',
      role: 'customer',
    );
  }

  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse('${AppConfig.normalizedApiBaseUrl}/api/auth/login');
      final resp = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(
          decoded?['error']?.toString() ??
              'Email atau password salah. Pastikan akun sudah terdaftar.',
        );
      }

      final data = decoded?['data'];
      if (data is! Map) {
        throw Exception('Respons login dari server lokal tidak valid.');
      }

      _localApiSessionUser =
          AppUser.fromProfileMap(Map<String, dynamic>.from(data));
      return _localApiSessionUser!;
    }

    if (client == null) {
      return LocalMockStore.instance.signIn(email: email, password: password);
    }

    final res = await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final authUser = res.user;
    if (authUser == null) {
      throw Exception('Login gagal. Periksa email dan password kamu.');
    }

    final profile = await client
        .from('profiles')
        .select('id, full_name, email, role')
        .eq('id', authUser.id)
        .maybeSingle();

    if (profile != null) {
      return AppUser.fromProfileMap(profile);
    }

    return AppUser(
      id: authUser.id,
      fullName: (authUser.userMetadata?['full_name'] ?? '').toString(),
      email: authUser.email ?? email.trim(),
    );
  }

  Future<AppUser> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri =
          Uri.parse('${AppConfig.normalizedApiBaseUrl}/api/auth/register');
      final resp = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'full_name': fullName.trim(),
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(
          decoded?['error']?.toString() ??
              'Pendaftaran akun gagal. Silakan coba lagi.',
        );
      }

      final data = decoded?['data'];
      if (data is! Map) {
        throw Exception('Respons register dari server lokal tidak valid.');
      }

      _localApiSessionUser =
          AppUser.fromProfileMap(Map<String, dynamic>.from(data));
      return _localApiSessionUser!;
    }

    if (client == null) {
      return LocalMockStore.instance.register(
        fullName: fullName,
        email: email,
        password: password,
      );
    }

    final res = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );

    final authUser = res.user;
    if (authUser == null) {
      throw Exception('Pendaftaran gagal. Silakan coba lagi.');
    }

    return AppUser(
      id: authUser.id,
      fullName: fullName.trim(),
      email: authUser.email ?? email.trim(),
      role: 'customer',
    );
  }

  Future<void> resetPassword(String email) async {
    final client = _client;
    if (client == null) {
      return;
    }

    await client.auth.resetPasswordForEmail(email.trim());
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null && _useLocalApi) {
      _localApiSessionUser = null;
      return;
    }
    if (client == null) {
      LocalMockStore.instance.signOut();
      return;
    }
    await client.auth.signOut();
  }

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }
}
