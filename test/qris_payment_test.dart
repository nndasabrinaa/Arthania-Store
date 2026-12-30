import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:arthania_store/core/config/app_config.dart';
import 'package:arthania_store/core/theme/arthania_theme.dart';
import 'package:arthania_store/data/datasources/auth_remote_datasource.dart';
import 'package:arthania_store/data/datasources/catalog_remote_datasource.dart';
import 'package:arthania_store/data/datasources/order_remote_datasource.dart';
import 'package:arthania_store/data/repositories/auth_repository.dart';
import 'package:arthania_store/data/repositories/catalog_repository.dart';
import 'package:arthania_store/data/repositories/order_repository.dart';
import 'package:arthania_store/presentation/pages/payment_qris_page.dart';
import 'package:arthania_store/services/qris_service.dart';
import 'package:arthania_store/state/store_controller.dart';

class _FakeDynamicGateway implements QrisDynamicGateway {
  @override
  Future<QrisPayload> createDynamicQris({
    required String orderCode,
    required int amount,
    String? customerEmail,
  }) async {
    return QrisPayload(
      mode: QrisMode.dynamic,
      orderCode: orderCode,
      amount: amount,
      qrString:
          '00020101021226590014ID.CO.QRIS.WWW01189360099900000000010215$orderCode'
          '520458125303360540${amount.toString().length}$amount'
          '5802ID5915ARTHANIA STORE6007JAKARTA6304ABCD',
      expiresAt: DateTime.now().add(const Duration(minutes: 15)),
      notice: 'Scan QRIS dinamis ini, nominal terisi otomatis.',
    );
  }
}

Future<StoreController> _makeControllerWithCartItem() async {
  final controller = StoreController(
    authRepository: AuthRepository(AuthRemoteDatasource()),
    catalogRepository: CatalogRepository(CatalogRemoteDatasource()),
    orderRepository: OrderRepository(OrderRemoteDatasource()),
  );
  await controller.signIn(email: 'buyer@example.com', password: 'password');
  final product = controller.products.first;
  controller.addToCart(product, product.variants.first);
  controller.setOrderNote('ID: 12345678 (2345)');
  return controller;
}

void main() {
  testWidgets('Payment page falls back to static QRIS with warning badge',
      (tester) async {
    final controller = await _makeControllerWithCartItem();

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: PaymentQrisPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('QRIS Statis (Preview)'), findsOneWidget);
    expect(find.text('Kode Pesanan'), findsOneWidget);
    expect(find.text('Salin'), findsOneWidget);
    expect(find.textContaining('Salin Nominal'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == AppConfig.qrisAsset,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Payment page renders QrImageView when dynamic qrString returned',
      (tester) async {
    final controller = await _makeControllerWithCartItem();

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: PaymentQrisPage(
          controller: controller,
          qrisService: QrisService(dynamicGateway: _FakeDynamicGateway()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('QRIS Dinamis • Nominal Terkunci'), findsOneWidget);
    expect(find.textContaining('Mode Statis (Preview)'), findsNothing);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('QrisPayload.fromJson handles dynamic and static_fallback modes', () {
    final dynamicQr = QrisPayload.fromJson(
      {
        'mode': 'dynamic',
        'qr_string': '000201010212TEST',
        'amount': 25000,
        'order_code': 'ART-001',
      },
      fallbackOrderCode: 'FALLBACK',
      fallbackAmount: 10000,
    );
    expect(dynamicQr.isDynamic, isTrue);
    expect(dynamicQr.hasQrString, isTrue);
    expect(dynamicQr.amount, 25000);

    final fallbackQr = QrisPayload.fromJson(
      {
        'mode': 'static_fallback',
        'amount': 25000,
        'order_code': 'ART-002',
        'notice': 'Fallback lokal',
      },
      fallbackOrderCode: 'FALLBACK',
      fallbackAmount: 10000,
    );
    expect(fallbackQr.isDynamic, isFalse);
    expect(fallbackQr.notice, 'Fallback lokal');
  });
}
