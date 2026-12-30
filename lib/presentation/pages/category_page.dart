import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../data/models/product.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import '../widgets/header_banner.dart';
import 'store_shell_page.dart';

class CategoryPage extends StatelessWidget {
  const CategoryPage({
    super.key,
    required this.controller,
    required this.onSignedOut,
  });

  final StoreController controller;
  final VoidCallback onSignedOut;

  void _selectCategory(BuildContext context, StoreCategory category) {
    controller.setCategory(category);
    controller.setSearchQuery('');
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoreShellPage(
          controller: controller,
          initialTabIndex: 0,
          onSignedOut: onSignedOut,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CoquetteShell(
        maxWidth: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.bottomCenter,
                children: [
                  const HeaderBanner(height: 142),
                  Positioned(
                    bottom: -32,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(
                          color: ArthaniaColors.pastelPink,
                          width: 2.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(2),
                      child: ClipOval(
                        child: Image.asset(
                          AppConfig.loginAvatarAsset,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Pilih Jenis Pesanan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: ArthaniaColors.berry,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Klik kategori untuk melihat daftar harga lengkap ♡',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: ArthaniaColors.cocoaMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      childAspectRatio: 1.15,
                      children: StoreCategory.values.map((cat) {
                        return _CategoryCard(
                          category: cat,
                          onTap: () => _selectCategory(context, cat),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: () {
                        controller.setCategory(null);
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => StoreShellPage(
                              controller: controller,
                              initialTabIndex: 0,
                              onSignedOut: onSignedOut,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.apps_rounded, size: 18),
                      label: const Text('Lihat Semua Produk'),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ArthaniaColors.blush,
                        foregroundColor: ArthaniaColors.berry,
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text('Kembali ke Home'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.onTap});

  final StoreCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ArthaniaColors.pastelPink, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: ArthaniaColors.berry.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ArthaniaColors.blush.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  category.icon,
                  color: ArthaniaColors.berry,
                  size: 24,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                category.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: ArthaniaColors.cocoa,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                category.subtitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: ArthaniaColors.cocoaMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
