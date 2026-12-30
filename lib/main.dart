import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/config/app_config.dart';
import 'core/theme/arthania_theme.dart';
import 'data/datasources/auth_remote_datasource.dart';
import 'data/datasources/catalog_remote_datasource.dart';
import 'data/datasources/order_remote_datasource.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/catalog_repository.dart';
import 'data/repositories/order_repository.dart';
import 'presentation/pages/landing_page.dart';
import 'presentation/pages/login_page.dart';
import 'state/store_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    if (AppConfig.isSupabaseConfigured) {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
    }

    final controller = StoreController(
      authRepository: AuthRepository(AuthRemoteDatasource()),
      catalogRepository: CatalogRepository(CatalogRemoteDatasource()),
      orderRepository: OrderRepository(OrderRemoteDatasource()),
    );
    await controller.bootstrap();

    runApp(ArthaniaStoreApp(controller: controller));
  } catch (e) {
    runApp(_StartupErrorApp(message: e.toString()));
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.storeName,
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: ArthaniaColors.blush,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: ArthaniaColors.softWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: ArthaniaColors.pastelPink, width: 1.5),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: ArthaniaColors.berry,
                  size: 40,
                ),
                const SizedBox(height: 10),
                const Text(
                  'Gagal Memulai Aplikasi',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ArthaniaColors.berry,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: ArthaniaColors.cocoaMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ArthaniaStoreApp extends StatefulWidget {
  const ArthaniaStoreApp({super.key, required this.controller});

  final StoreController controller;

  @override
  State<ArthaniaStoreApp> createState() => _ArthaniaStoreAppState();
}

class _ArthaniaStoreAppState extends State<ArthaniaStoreApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  void _navigateToLogin() {
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginPage(
          controller: widget.controller,
          onAuthenticated: _navigateToLanding,
        ),
      ),
      (route) => false,
    );
  }

  void _navigateToLanding() {
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LandingPage(
          controller: widget.controller,
          onSignedOut: _navigateToLogin,
        ),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: "${AppConfig.storeName} — ${AppConfig.storeDomain}",
      debugShowCheckedModeBanner: false,
      theme: ArthaniaTheme.build(),
      home: widget.controller.currentUser == null
          ? LoginPage(
              controller: widget.controller,
              onAuthenticated: _navigateToLanding,
            )
          : LandingPage(
              controller: widget.controller,
              onSignedOut: _navigateToLogin,
            ),
    );
  }
}
