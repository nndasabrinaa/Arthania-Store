import 'package:flutter/material.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../data/models/product.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import '../widgets/dashed_border_box.dart';
import '../widgets/product_card.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.controller,
    required this.onOpenCart,
  });

  final StoreController controller;
  final VoidCallback onOpenCart;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: widget.controller.searchQuery);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _handleAdd(Product product, ProductVariant variant) {
    widget.controller.addToCart(product, variant);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${variant.name} ditambahkan ke keranjang ♡'),
          action: SnackBarAction(
            label: 'Lihat',
            textColor: ArthaniaColors.blush,
            onPressed: widget.onOpenCart,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return CoquetteShell(
      maxWidth: 680,
      expandToFullHeight: true,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (_, _) {
          final items = widget.controller.filteredProducts;
          final activeCategory = widget.controller.selectedCategory;
          final title = activeCategory == null
              ? 'Pricelist Game & Apps'
              : activeCategory.label;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Bar
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: const BoxDecoration(
                  color: ArthaniaColors.softWhite,
                  border: Border(
                    bottom: BorderSide(color: ArthaniaColors.blush, width: 1.2),
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: ArthaniaColors.berry,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: ArthaniaTypography.display(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: ArthaniaColors.berry,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => widget.controller.loadProducts(),
                      tooltip: 'Muat ulang katalog',
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: ArthaniaColors.rose,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  children: [
                    TextField(
                      controller: _searchCtrl,
                      onChanged: widget.controller.setSearchQuery,
                      decoration: InputDecoration(
                        hintText: 'Cari produk atau varian (mis. WDP, Netflix)...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: ArthaniaColors.rose,
                        ),
                        suffixIcon: _searchCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchCtrl.clear();
                                  widget.controller.setSearchQuery('');
                                },
                                icon: const Icon(Icons.close_rounded, size: 18),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _PemesananGifBanner(),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChipPill(
                            label: 'Semua',
                            selected: activeCategory == null,
                            onTap: () => widget.controller.setCategory(null),
                          ),
                          ...StoreCategory.values.map(
                            (cat) => Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: _FilterChipPill(
                                label: cat.shortLabel,
                                selected: activeCategory == cat,
                                onTap: () => widget.controller.setCategory(cat),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (widget.controller.isCatalogLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: ArthaniaColors.rose,
                          ),
                        ),
                      )
                    else if (items.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: ArthaniaColors.pastelPink),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 40,
                              color: ArthaniaColors.rose,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Produk tidak ditemukan.',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: ArthaniaColors.berry,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Coba kata kunci lain atau pilih kategori "Semua".',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: ArthaniaColors.cocoaMuted,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      ...items.map(
                        (product) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ProductCard(
                            product: product,
                            onAddVariant: _handleAdd,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PemesananGifBanner extends StatelessWidget {
  const _PemesananGifBanner();

  @override
  Widget build(BuildContext context) {
    return DashedBorderBox(
      color: ArthaniaColors.dustyRose,
      backgroundColor: ArthaniaColors.cream,
      borderRadius: 20,
      strokeWidth: 1.4,
      dashWidth: 6,
      dashGap: 4,
      padding: const EdgeInsets.all(6),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.asset(
            AppConfig.pemesananGifAsset,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (_, _, _) => Container(
              color: ArthaniaColors.blush,
              alignment: Alignment.center,
              child: Text(
                "Arthania's Store — Pemesanan Cepat ♡",
                style: ArthaniaTypography.display(
                  fontSize: 15,
                  color: ArthaniaColors.berry,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? ArthaniaColors.berry : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? ArthaniaColors.berry : ArthaniaColors.pastelPink,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : ArthaniaColors.berry,
          ),
        ),
      ),
    );
  }
}
