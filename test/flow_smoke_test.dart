import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arthania_store/core/config/app_config.dart';
import 'package:arthania_store/core/theme/arthania_theme.dart';
import 'package:arthania_store/data/datasources/auth_remote_datasource.dart';
import 'package:arthania_store/data/datasources/catalog_remote_datasource.dart';
import 'package:arthania_store/data/datasources/order_remote_datasource.dart';
import 'package:arthania_store/data/repositories/auth_repository.dart';
import 'package:arthania_store/data/repositories/catalog_repository.dart';
import 'package:arthania_store/data/repositories/order_repository.dart';
import 'package:arthania_store/main.dart';
import 'package:arthania_store/presentation/pages/admin_dashboard_page.dart';
import 'package:arthania_store/presentation/pages/catalog_page.dart';
import 'package:arthania_store/presentation/pages/info_guidelines_page.dart';
import 'package:arthania_store/presentation/pages/store_shell_page.dart';
import 'package:arthania_store/state/store_controller.dart';

StoreController _makeController() {
  return StoreController(
    authRepository: AuthRepository(AuthRemoteDatasource()),
    catalogRepository: CatalogRepository(CatalogRemoteDatasource()),
    orderRepository: OrderRepository(OrderRemoteDatasource()),
  );
}

void main() {
  testWidgets('Login page renders cleanly at desktop size', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _makeController();
    await controller.bootstrap();

    await tester.pumpWidget(ArthaniaStoreApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang! ♡'), findsOneWidget);
    expect(find.textContaining('Mode Preview Lokal'), findsNothing);
    expect(find.textContaining(AppConfig.demoAdminEmail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Catalog page shows pemesanan.gif instead of Putar CD', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _makeController();
    await controller.bootstrap();

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: Scaffold(
          body: CatalogPage(controller: controller, onOpenCart: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Putar CD'), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName == AppConfig.pemesananGifAsset,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin dashboard renders KPI strip and filters on desktop', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _makeController();
    await controller.signIn(email: AppConfig.demoAdminEmail, password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: AdminDashboardPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin / Kasir Dashboard'), findsOneWidget);
    expect(find.text('TOTAL ORDER'), findsOneWidget);
    expect(find.text('PENDING / DIPROSES'), findsOneWidget);
    expect(find.text('SELESAI'), findsOneWidget);
    expect(find.text('OMZET'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin dashboard renders cleanly on narrow 360px mobile width', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _makeController();
    await controller.signIn(email: AppConfig.demoAdminEmail, password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: AdminDashboardPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Admin / Kasir Dashboard'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Editing variant and toggling product works without unmodifiable list error', () async {
    final controller = _makeController();
    await controller.signIn(email: AppConfig.demoAdminEmail, password: 'password');
    final product = controller.adminProducts.first;
    final variant = product.variants.first;

    await controller.updateVariant(
      productId: product.id,
      variantId: variant.id,
      name: '${variant.name} Updated',
      price: variant.price + 1000,
      stock: variant.stock + 5,
      isActive: true,
    );
    await controller.toggleProductActive(product.id, false);
    await controller.toggleProductActive(product.id, true);

    final updated = controller.adminProducts.firstWhere((p) => p.id == product.id);
    final updatedVariant = updated.variants.firstWhere((v) => v.id == variant.id);
    expect(updatedVariant.price, variant.price + 1000);
    expect(updatedVariant.stock, variant.stock + 5);
  });

  testWidgets('Admin StoreShell replaces Keranjang tab with Edit Stok', (tester) async {
    final controller = _makeController();
    await controller.signIn(email: AppConfig.demoAdminEmail, password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: StoreShellPage(controller: controller, onSignedOut: () {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Stok'), findsOneWidget);
    expect(find.text('Keranjang'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Info page hides Admin card for regular customer', (tester) async {
    final controller = _makeController();
    await controller.signIn(email: 'buyer@example.com', password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: Scaffold(
          body: InfoGuidelinesPage(controller: controller, onSignedOut: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mode Admin / Kasir'), findsNothing);
    expect(find.textContaining(AppConfig.demoAdminEmail), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin route blocks non-admin users', (tester) async {
    final controller = _makeController();
    await controller.signIn(email: 'buyer@example.com', password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: AdminDashboardPage(controller: controller),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.text('Total Order'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Info page shows Admin card for admin user', (tester) async {
    final controller = _makeController();
    await controller.signIn(email: AppConfig.demoAdminEmail, password: 'password');

    await tester.pumpWidget(
      MaterialApp(
        theme: ArthaniaTheme.build(),
        home: Scaffold(
          body: InfoGuidelinesPage(controller: controller, onSignedOut: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Mode Admin / Kasir'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Mode Admin / Kasir'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sign out from Info clears session and resets stack to Login', (tester) async {
    final controller = _makeController();
    await controller.signIn(email: 'buyer@example.com', password: 'password');

    await tester.pumpWidget(ArthaniaStoreApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guidelines &\nInfo Toko'));
    await tester.pumpAndSettle();

    final logoutBtn = find.text('Keluar dari Akun');
    await tester.ensureVisible(logoutBtn);
    await tester.pumpAndSettle();
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();

    expect(controller.currentUser, isNull);
    expect(find.text('Selamat Datang! ♡'), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.text('Selamat Datang! ♡'))).canPop(),
      isFalse,
    );
  });
}
