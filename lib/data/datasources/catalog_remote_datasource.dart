import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../models/product.dart';
import 'local_mock_store.dart';

class CatalogRemoteDatasource {
  CatalogRemoteDatasource({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  SupabaseClient? get _client =>
      AppConfig.isSupabaseConfigured ? Supabase.instance.client : null;

  bool get _useLocalApi => AppConfig.isLocalApiConfigured;

  Future<List<Product>> fetchProducts({bool includeInactive = false}) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/products'
        '${includeInactive ? '?include_inactive=1' : ''}',
      );
      final resp =
          await _httpClient.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal memuat katalog lokal (HTTP ${resp.statusCode}).'));
      }
      final decoded = jsonDecode(resp.body);
      final rawList = decoded is Map ? (decoded['data'] as List?) : null;
      if (rawList == null) return const [];
      return rawList
          .map((e) => Product.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    if (client == null) {
      return LocalMockStore.instance.fetchProducts(
        includeInactive: includeInactive,
      );
    }

    var query = client.from('products').select('*, product_variants(*)');

    if (!includeInactive) {
      query = query.eq('is_active', true);
    }

    final rows = await query.order('sort_order', ascending: true);
    return (rows as List)
        .map((e) => Product.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> toggleProductActive(String productId, bool isActive) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/products/$productId',
      );
      final resp = await _httpClient
          .patch(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'is_active': isActive}),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal memperbarui status produk (HTTP ${resp.statusCode}).'));
      }
      return;
    }

    if (client == null) {
      LocalMockStore.instance.toggleProductActive(productId, isActive);
      return;
    }

    await client
        .from('products')
        .update({'is_active': isActive})
        .eq('id', productId);
  }

  Future<void> updateProductStock(String productId, int stock) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/products/$productId',
      );
      final resp = await _httpClient
          .patch(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'stock': stock}),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal memperbarui stok produk (HTTP ${resp.statusCode}).'));
      }
      return;
    }

    if (client == null) {
      LocalMockStore.instance.updateProductStock(productId, stock);
      return;
    }

    await client.from('products').update({'stock': stock}).eq('id', productId);
  }

  Future<void> updateVariantPrice({
    required String productId,
    required String variantId,
    required int newPrice,
  }) async {
    await updateVariant(
      productId: productId,
      variantId: variantId,
      price: newPrice,
    );
  }

  Future<void> updateVariant({
    required String productId,
    required String variantId,
    String? name,
    int? price,
    int? stock,
    bool? isActive,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name.trim();
    if (price != null) payload['price'] = price;
    if (stock != null) payload['stock'] = stock;
    if (isActive != null) payload['is_active'] = isActive;
    if (payload.isEmpty) return;

    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/variants/$variantId',
      );
      final resp = await _httpClient
          .patch(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal memperbarui varian (HTTP ${resp.statusCode}).'));
      }
      return;
    }

    if (client == null) {
      LocalMockStore.instance.updateVariant(
        productId: productId,
        variantId: variantId,
        name: name,
        price: price,
        stock: stock,
        isActive: isActive,
      );
      return;
    }

    await client.from('product_variants').update(payload).eq('id', variantId);
  }

  Future<void> addVariant({
    required String productId,
    required String name,
    required int price,
    required int stock,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/products/$productId/variants',
      );
      final resp = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': name.trim(),
              'price': price,
              'stock': stock,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal menambah varian (HTTP ${resp.statusCode}).'));
      }
      return;
    }

    if (client == null) {
      LocalMockStore.instance.addVariant(
        productId: productId,
        name: name,
        price: price,
        stock: stock,
      );
      return;
    }

    await client.from('product_variants').insert({
      'product_id': productId,
      'name': name.trim(),
      'price': price,
      'stock': stock,
      'is_active': true,
    });
  }

  Future<void> addProduct({
    required StoreCategory category,
    required String name,
    required String description,
    required String estimation,
    required String warranty,
    String? badge,
    required String iconKey,
    required int stock,
    required String initialVariantName,
    required int initialVariantPrice,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/products',
      );
      final resp = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'category': category.dbKey,
              'name': name.trim(),
              'description': description.trim(),
              'badge': (badge?.trim().isEmpty ?? true) ? '' : badge!.trim(),
              'icon_key': iconKey,
              'stock': stock,
              'estimation':
                  estimation.trim().isEmpty ? '5-30 menit' : estimation.trim(),
              'warranty':
                  warranty.trim().isEmpty ? 'Garansi penuh' : warranty.trim(),
              'initial_variant_name': initialVariantName.trim(),
              'initial_variant_price': initialVariantPrice,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(_extractError(resp.body, 'Gagal menambah produk (HTTP ${resp.statusCode}).'));
      }
      return;
    }

    if (client == null) {
      LocalMockStore.instance.addProduct(
        category: category,
        name: name,
        description: description,
        estimation: estimation,
        warranty: warranty,
        badge: badge,
        iconKey: iconKey,
        stock: stock,
        initialVariantName: initialVariantName,
        initialVariantPrice: initialVariantPrice,
      );
      return;
    }

    final slugBase = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final slug = '$slugBase-${DateTime.now().millisecondsSinceEpoch % 100000}';

    final inserted = await client
        .from('products')
        .insert({
          'category': category.dbKey,
          'name': name.trim(),
          'slug': slug,
          'description': description.trim(),
          'badge': (badge?.trim().isEmpty ?? true) ? null : badge!.trim(),
          'icon_key': iconKey,
          'stock': stock,
          'estimation':
              estimation.trim().isEmpty ? '5-30 menit' : estimation.trim(),
          'warranty':
              warranty.trim().isEmpty ? 'Garansi penuh' : warranty.trim(),
          'is_active': true,
        })
        .select('id')
        .single();

    final productId = inserted['id'].toString();
    await client.from('product_variants').insert({
      'product_id': productId,
      'name': initialVariantName.trim(),
      'price': initialVariantPrice,
      'stock': stock,
      'is_active': true,
      'sort_order': 1,
    });
  }

  String _extractError(String rawBody, String fallback) {
    try {
      final decoded = jsonDecode(rawBody);
      if (decoded is Map && decoded['error'] != null) {
        return decoded['error'].toString();
      }
    } catch (_) {}
    return fallback;
  }
}
