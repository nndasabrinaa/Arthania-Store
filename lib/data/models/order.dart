import 'dart:typed_data';

enum OrderStatus {
  pending(dbKey: 'pending', label: 'Menunggu'),
  processing(dbKey: 'processing', label: 'Diproses'),
  completed(dbKey: 'completed', label: 'Selesai'),
  cancelled(dbKey: 'cancelled', label: 'Dibatalkan');

  const OrderStatus({required this.dbKey, required this.label});

  final String dbKey;
  final String label;

  static OrderStatus fromDbKey(String key) {
    return OrderStatus.values.firstWhere(
      (s) => s.dbKey == key,
      orElse: () => OrderStatus.pending,
    );
  }
}

class OrderItem {
  const OrderItem({
    required this.id,
    required this.orderId,
    this.productId,
    this.variantId,
    required this.productNameSnapshot,
    required this.variantNameSnapshot,
    required this.unitPriceSnapshot,
    required this.quantity,
    required this.subtotal,
  });

  final String id;
  final String orderId;
  final String? productId;
  final String? variantId;
  final String productNameSnapshot;
  final String variantNameSnapshot;
  final int unitPriceSnapshot;
  final int quantity;
  final int subtotal;

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      id: (map['id'] ?? '').toString(),
      orderId: (map['order_id'] ?? '').toString(),
      productId: map['product_id']?.toString(),
      variantId: map['variant_id']?.toString(),
      productNameSnapshot: (map['product_name_snapshot'] ?? '').toString(),
      variantNameSnapshot: (map['variant_name_snapshot'] ?? '').toString(),
      unitPriceSnapshot: (map['unit_price_snapshot'] as num?)?.toInt() ?? 0,
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      subtotal: (map['subtotal'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toInsertMap(String targetOrderId) {
    return {
      'order_id': targetOrderId,
      'product_id': productId,
      'variant_id': variantId,
      'product_name_snapshot': productNameSnapshot,
      'variant_name_snapshot': variantNameSnapshot,
      'unit_price_snapshot': unitPriceSnapshot,
      'quantity': quantity,
      'subtotal': subtotal,
    };
  }
}

class StoreOrder {
  const StoreOrder({
    required this.id,
    required this.orderCode,
    required this.userId,
    required this.customerName,
    required this.customerEmail,
    required this.note,
    required this.totalAmount,
    required this.status,
    required this.createdAt,
    this.paymentProofPath,
    this.paymentProofUrl,
    this.localProofBytes,
    this.items = const [],
  });

  final String id;
  final String orderCode;
  final String userId;
  final String customerName;
  final String customerEmail;
  final String note;
  final int totalAmount;
  final OrderStatus status;
  final DateTime createdAt;
  final String? paymentProofPath;
  final String? paymentProofUrl;
  final Uint8List? localProofBytes;
  final List<OrderItem> items;

  factory StoreOrder.fromMap(Map<String, dynamic> map) {
    final rawItems = map['order_items'];
    final parsedItems = <OrderItem>[];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          parsedItems.add(OrderItem.fromMap(item));
        } else if (item is Map) {
          parsedItems.add(OrderItem.fromMap(Map<String, dynamic>.from(item)));
        }
      }
    }

    return StoreOrder(
      id: (map['id'] ?? '').toString(),
      orderCode: (map['order_code'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      customerName: (map['customer_name'] ?? '').toString(),
      customerEmail: (map['customer_email'] ?? '').toString(),
      note: (map['customer_note'] ?? map['note'] ?? '').toString(),
      totalAmount: (map['total_amount'] as num?)?.toInt() ?? 0,
      status: OrderStatus.fromDbKey((map['status'] ?? 'pending').toString()),
      createdAt: DateTime.tryParse((map['created_at'] ?? '').toString()) ??
          DateTime.now(),
      paymentProofPath:
          (map['proof_path'] ?? map['payment_proof_path'])?.toString(),
      paymentProofUrl:
          (map['proof_url'] ?? map['payment_proof_url'])?.toString(),
      items: parsedItems,
    );
  }

  StoreOrder copyWith({
    OrderStatus? status,
    String? paymentProofPath,
    String? paymentProofUrl,
    Uint8List? localProofBytes,
    List<OrderItem>? items,
  }) {
    return StoreOrder(
      id: id,
      orderCode: orderCode,
      userId: userId,
      customerName: customerName,
      customerEmail: customerEmail,
      note: note,
      totalAmount: totalAmount,
      status: status ?? this.status,
      createdAt: createdAt,
      paymentProofPath: paymentProofPath ?? this.paymentProofPath,
      paymentProofUrl: paymentProofUrl ?? this.paymentProofUrl,
      localProofBytes: localProofBytes ?? this.localProofBytes,
      items: items ?? this.items,
    );
  }
}
