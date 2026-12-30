import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import 'local_mock_store.dart';

class OrderRemoteDatasource {
  OrderRemoteDatasource({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;
  final StreamController<void> _localRefreshSignal =
      StreamController<void>.broadcast();

  SupabaseClient? get _client =>
      AppConfig.isSupabaseConfigured ? Supabase.instance.client : null;

  bool get _useLocalApi => AppConfig.isLocalApiConfigured;

  Future<String?> uploadPaymentProof({
    required String userId,
    required String orderCode,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final result = await _uploadProofToLocalApi(
        orderCode: orderCode,
        bytes: bytes,
        fileName: fileName,
      );
      return result['proof_path']?.toString();
    }

    if (client == null) {
      return 'local/$userId/$orderCode-$fileName';
    }

    final ext = _extractExtension(fileName);
    final path =
        '$userId/${orderCode}_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await client.storage.from(AppConfig.paymentProofsBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentTypeForExt(ext),
            upsert: true,
          ),
        );
    return path;
  }

  Future<Map<String, dynamic>> _uploadProofToLocalApi({
    required String orderCode,
    required Uint8List bytes,
    required String fileName,
  }) async {
    final uri = Uri.parse(
      '${AppConfig.normalizedApiBaseUrl}/api/orders/$orderCode/proof',
    );
    final ext = _extractExtension(fileName);
    final request = http.MultipartRequest('POST', uri)
      ..files.add(
        http.MultipartFile.fromBytes(
          'proof',
          bytes,
          filename: fileName.isEmpty ? '$orderCode.$ext' : fileName,
          contentType: MediaType.parse(_contentTypeForExt(ext)),
        ),
      );

    final streamed =
        await request.send().timeout(const Duration(seconds: 20));
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
      throw Exception(
        'Gagal upload bukti transfer lokal (HTTP ${streamed.statusCode}).',
      );
    }

    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['data'] is Map) {
      return Map<String, dynamic>.from(decoded['data'] as Map);
    }
    return const {};
  }

  Future<String?> getSignedProofUrl(String? path) async {
    if (path == null || path.isEmpty) return null;
    final client = _client;
    if (client == null) return null;

    return client.storage
        .from(AppConfig.paymentProofsBucket)
        .createSignedUrl(path, 3600);
  }

  Future<StoreOrder> createOrder({
    required AppUser user,
    required List<CartItem> items,
    required String note,
    String? preferredOrderCode,
    Uint8List? proofBytes,
    String? proofFileName,
  }) async {
    final orderCode =
        (preferredOrderCode != null && preferredOrderCode.trim().isNotEmpty)
            ? preferredOrderCode.trim()
            : generateOrderCode();

    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = Uri.parse('${AppConfig.normalizedApiBaseUrl}/api/orders');
      final response = await _httpClient
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'order_code': orderCode,
              'user_id': user.id,
              'customer_name': user.fullName,
              'customer_email': user.email,
              'customer_note': note.trim(),
              'qris_mode': 'static_fallback',
              'items': items
                  .map(
                    (item) => {
                      'product_id': item.product.id,
                      'variant_id': item.variant.id,
                      'product_name_snapshot': item.product.name,
                      'variant_name_snapshot': item.variant.name,
                      'unit_price_snapshot': item.variant.price,
                      'quantity': item.quantity,
                    },
                  )
                  .toList(),
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(
          'Gagal membuat pesanan lokal (HTTP ${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['data'] is! Map) {
        throw const FormatException('Respons order API lokal tidak valid.');
      }
      var order = StoreOrder.fromMap(
        Map<String, dynamic>.from(decoded['data'] as Map),
      );

      if (proofBytes != null && proofFileName != null) {
        final proofData = await _uploadProofToLocalApi(
          orderCode: order.orderCode,
          bytes: proofBytes,
          fileName: proofFileName,
        );
        order = order.copyWith(
          paymentProofPath: proofData['proof_path']?.toString(),
          paymentProofUrl: proofData['proof_url']?.toString(),
          localProofBytes: proofBytes,
        );
      }

      _localRefreshSignal.add(null);
      return order;
    }

    if (client == null) {
      return LocalMockStore.instance.createOrder(
        user: user,
        items: items,
        note: note,
        preferredOrderCode: preferredOrderCode,
        proofBytes: proofBytes,
        proofFileName: proofFileName,
      );
    }

    final total = items.fold<int>(0, (sum, i) => sum + i.subtotal);

    String? proofPath;
    String? proofUrl;
    if (proofBytes != null && proofFileName != null) {
      proofPath = await uploadPaymentProof(
        userId: user.id,
        orderCode: orderCode,
        bytes: proofBytes,
        fileName: proofFileName,
      );
      proofUrl = await getSignedProofUrl(proofPath);
    }

    final insertedOrder = await client
        .from('orders')
        .insert({
          'order_code': orderCode,
          'user_id': user.id,
          'customer_name': user.fullName,
          'customer_email': user.email,
          'note': note.trim(),
          'total_amount': total,
          'status': OrderStatus.pending.dbKey,
          'payment_proof_path': proofPath,
          'payment_proof_url': proofUrl,
        })
        .select()
        .single();

    final orderId = insertedOrder['id'].toString();
    final orderItemsPayload = items.map((item) {
      return {
        'order_id': orderId,
        'product_id': item.product.id,
        'variant_id': item.variant.id,
        'product_name_snapshot': item.product.name,
        'variant_name_snapshot': item.variant.name,
        'unit_price_snapshot': item.variant.price,
        'quantity': item.quantity,
        'subtotal': item.subtotal,
      };
    }).toList();

    await client.from('order_items').insert(orderItemsPayload);

    final fullOrder = await client
        .from('orders')
        .select('*, order_items(*)')
        .eq('id', orderId)
        .single();

    return StoreOrder.fromMap(Map<String, dynamic>.from(fullOrder));
  }

  Future<List<StoreOrder>> fetchOrders({
    required AppUser user,
    bool allForAdmin = false,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final uri = (allForAdmin && user.isAdmin)
          ? Uri.parse('${AppConfig.normalizedApiBaseUrl}/api/admin/orders')
          : Uri.parse(
              '${AppConfig.normalizedApiBaseUrl}/api/orders'
              '?customer_email=${Uri.encodeQueryComponent(user.email)}',
            );
      final resp =
          await _httpClient.get(uri).timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception('Gagal memuat pesanan lokal (HTTP ${resp.statusCode}).');
      }
      final decoded = jsonDecode(resp.body);
      final rawList = decoded is Map ? (decoded['data'] as List?) : null;
      if (rawList == null) return const [];
      return rawList
          .map((e) => StoreOrder.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    }

    if (client == null) {
      return LocalMockStore.instance.fetchOrders(
        user: user,
        allForAdmin: allForAdmin,
      );
    }

    var query = client.from('orders').select('*, order_items(*)');
    if (!(allForAdmin && user.isAdmin)) {
      query = query.eq('user_id', user.id);
    }

    final rows = await query.order('created_at', ascending: false);
    final orders = (rows as List)
        .map((e) => StoreOrder.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    final hydrated = <StoreOrder>[];
    for (final order in orders) {
      if (order.paymentProofPath != null &&
          order.paymentProofPath!.isNotEmpty) {
        try {
          final signed = await getSignedProofUrl(order.paymentProofPath);
          hydrated.add(order.copyWith(paymentProofUrl: signed));
          continue;
        } catch (_) {
          // Abaikan jika URL gagal di-refresh, tetap tampilkan order
        }
      }
      hydrated.add(order);
    }
    return hydrated;
  }

  Future<void> updateOrderStatus({
    required String orderId,
    String? orderCode,
    required OrderStatus status,
  }) async {
    final client = _client;
    if (client == null && _useLocalApi) {
      final ref = (orderCode != null && orderCode.trim().isNotEmpty)
          ? orderCode.trim()
          : orderId;
      final uri = Uri.parse(
        '${AppConfig.normalizedApiBaseUrl}/api/admin/orders/$ref/status',
      );
      final resp = await _httpClient
          .patch(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'status': status.dbKey}),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw Exception(
          'Gagal memperbarui status pesanan lokal (HTTP ${resp.statusCode}).',
        );
      }
      _localRefreshSignal.add(null);
      return;
    }

    if (client == null) {
      LocalMockStore.instance.updateOrderStatus(orderId, status);
      return;
    }

    await client
        .from('orders')
        .update({'status': status.dbKey})
        .eq('id', orderId);
  }

  Stream<List<StoreOrder>> watchOrders({
    required AppUser user,
    bool allForAdmin = false,
  }) {
    final client = _client;
    if (client == null && _useLocalApi) {
      final controller = StreamController<List<StoreOrder>>();

      Future<void> emitLatest() async {
        try {
          final data = await fetchOrders(user: user, allForAdmin: allForAdmin);
          if (!controller.isClosed) controller.add(data);
        } catch (e) {
          if (!controller.isClosed) controller.addError(e);
        }
      }

      final signalSub = _localRefreshSignal.stream.listen((_) => emitLatest());
      emitLatest();

      controller.onCancel = () async {
        await signalSub.cancel();
        await controller.close();
      };

      return controller.stream;
    }

    if (client == null) {
      return LocalMockStore.instance.watchOrders(
        user: user,
        allForAdmin: allForAdmin,
      );
    }

    final controller = StreamController<List<StoreOrder>>();
    final channel = client.channel(
      'orders-changes-${allForAdmin ? 'admin' : user.id}',
    );

    Future<void> emitLatest() async {
      try {
        final data = await fetchOrders(user: user, allForAdmin: allForAdmin);
        if (!controller.isClosed) controller.add(data);
      } catch (e) {
        if (!controller.isClosed) controller.addError(e);
      }
    }

    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'orders',
          callback: (_) => emitLatest(),
        )
        .subscribe();

    emitLatest();

    controller.onCancel = () async {
      await client.removeChannel(channel);
      await controller.close();
    };

    return controller.stream;
  }

  String _extractExtension(String fileName) {
    final parts = fileName.toLowerCase().split('.');
    if (parts.length > 1) {
      final ext = parts.last;
      if (['png', 'jpg', 'jpeg', 'webp'].contains(ext)) {
        return ext == 'jpg' ? 'jpeg' : ext;
      }
    }
    return 'png';
  }

  String _contentTypeForExt(String ext) {
    switch (ext) {
      case 'webp':
        return 'image/webp';
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'image/png';
    }
  }
}
