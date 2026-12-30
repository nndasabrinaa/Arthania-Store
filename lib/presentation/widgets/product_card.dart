import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/product.dart';

class ProductCard extends StatefulWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onAddVariant,
  });

  final Product product;
  final void Function(Product product, ProductVariant variant) onAddVariant;

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final activeVariants = p.variants.where((v) => v.isActive).toList();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _expanded ? ArthaniaColors.rose : ArthaniaColors.pastelPink,
          width: _expanded ? 1.4 : 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: ArthaniaColors.berry.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [ArthaniaColors.blush, Color(0xFFFFF1F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ArthaniaColors.pastelPink),
                    ),
                    child: Icon(
                      p.iconData,
                      color: ArthaniaColors.berry,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: ArthaniaColors.cocoa,
                                ),
                              ),
                            ),
                            if (p.badge != null && p.badge!.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ArthaniaColors.blush,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  p.badge!,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.berry,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: ArthaniaColors.cocoaMuted,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _InfoChip(
                              icon: Icons.inventory_2_outlined,
                              text: 'Stok: ${p.stock}',
                            ),
                            _InfoChip(
                              icon: Icons.schedule_rounded,
                              text: p.estimation,
                            ),
                            _InfoChip(
                              icon: Icons.verified_user_outlined,
                              text: p.warranty,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Mulai ${formatRupiah(p.minPrice)}',
                              style: ArthaniaTypography.tabular(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: ArthaniaColors.berry,
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  _expanded
                                      ? 'Tutup varian'
                                      : '${activeVariants.length} varian',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.rose,
                                  ),
                                ),
                                Icon(
                                  _expanded
                                      ? Icons.keyboard_arrow_up_rounded
                                      : Icons.keyboard_arrow_down_rounded,
                                  color: ArthaniaColors.rose,
                                  size: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: ArthaniaColors.blush),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: activeVariants.map((variant) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: ArthaniaColors.cream,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ArthaniaColors.pastelPink.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                variant.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ArthaniaColors.cocoa,
                                ),
                              ),
                              Text(
                                '${formatRupiah(variant.price)} • Stok ${variant.stock}',
                                style: ArthaniaTypography.tabular(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: ArthaniaColors.berry,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: variant.stock > 0
                              ? () => widget.onAddVariant(p, variant)
                              : null,
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            backgroundColor: ArthaniaColors.rose,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text(
                            'Tambah',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: ArthaniaColors.cream,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: ArthaniaColors.pastelPink.withValues(alpha: 0.6),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: ArthaniaColors.berry),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: ArthaniaColors.cocoaMuted,
            ),
          ),
        ],
      ),
    );
  }
}
