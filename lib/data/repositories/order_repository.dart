import 'dart:typed_data';

import '../datasources/order_remote_datasource.dart';
import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/order.dart';

class OrderRepository {
  OrderRepository(this._remote);

  final OrderRemoteDatasource _remote;

  Future<StoreOrder> createOrder({
    required AppUser user,
    required List<CartItem> items,
    required String note,
    String? preferredOrderCode,
    Uint8List? proofBytes,
    String? proofFileName,
  }) =>
      _remote.createOrder(
        user: user,
        items: items,
        note: note,
        preferredOrderCode: preferredOrderCode,
        proofBytes: proofBytes,
        proofFileName: proofFileName,
      );

  Future<List<StoreOrder>> fetchOrders({
    required AppUser user,
    bool allForAdmin = false,
  }) =>
      _remote.fetchOrders(user: user, allForAdmin: allForAdmin);

  Future<void> updateOrderStatus({
    required String orderId,
    String? orderCode,
    required OrderStatus status,
  }) =>
      _remote.updateOrderStatus(
        orderId: orderId,
        orderCode: orderCode,
        status: status,
      );

  Stream<List<StoreOrder>> watchOrders({
    required AppUser user,
    bool allForAdmin = false,
  }) =>
      _remote.watchOrders(user: user, allForAdmin: allForAdmin);
}
