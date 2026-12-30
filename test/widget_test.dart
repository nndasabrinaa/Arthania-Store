import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:arthania_store/data/datasources/auth_remote_datasource.dart';
import 'package:arthania_store/data/datasources/catalog_remote_datasource.dart';
import 'package:arthania_store/data/datasources/order_remote_datasource.dart';
import 'package:arthania_store/data/repositories/auth_repository.dart';
import 'package:arthania_store/data/repositories/catalog_repository.dart';
import 'package:arthania_store/data/repositories/order_repository.dart';
import 'package:arthania_store/main.dart';
import 'package:arthania_store/state/store_controller.dart';

void main() {
  testWidgets('Arthania Store renders login page smoke test', (tester) async {
    final controller = StoreController(
      authRepository: AuthRepository(AuthRemoteDatasource()),
      catalogRepository: CatalogRepository(CatalogRemoteDatasource()),
      orderRepository: OrderRepository(OrderRemoteDatasource()),
    );
    await controller.loadProducts();

    await tester.pumpWidget(ArthaniaStoreApp(controller: controller));
    await tester.pump();

    expect(find.text('Selamat Datang! ♡'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
