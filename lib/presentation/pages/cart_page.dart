import 'package:flutter/material.dart';

import '../../core/theme/arthania_theme.dart';
import '../../core/utils/formatters.dart';
import '../../state/store_controller.dart';
import '../widgets/coquette_shell.dart';
import 'payment_qris_page.dart';

class CartPage extends StatefulWidget {
  const CartPage({
    super.key,
    required this.controller,
    required this.onOrderCompleted,
    required this.onBrowseProducts,
  });

  final StoreController controller;
  final VoidCallback onOrderCompleted;
  final VoidCallback onBrowseProducts;

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController(text: widget.controller.orderNote);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _goToPayment() async {
    final note = _noteCtrl.text.trim();
    if (note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Isi catatan order dulu ya (ID & Server game / email tujuan).',
          ),
        ),
      );
      return;
    }

    widget.controller.setOrderNote(note);
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PaymentQrisPage(controller: widget.controller),
      ),
    );

    if (completed == true && mounted) {
      _noteCtrl.clear();
      widget.onOrderCompleted();
    }
  }

  @override
  Widget build(BuildContext context) {
    return CoquetteShell(
      maxWidth: 600,
      expandToFullHeight: true,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (_, _) {
          final items = widget.controller.cartItems;
          final total = widget.controller.cartTotal;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: const BoxDecoration(
                  color: ArthaniaColors.softWhite,
                  border: Border(
                    bottom: BorderSide(color: ArthaniaColors.blush, width: 1.2),
                  ),
                ),
                child: const Text(
                  'Keranjang Belanja',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ArthaniaColors.berry,
                  ),
                ),
              ),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  color: ArthaniaColors.blush,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: const Icon(
                                  Icons.shopping_bag_outlined,
                                  size: 38,
                                  color: ArthaniaColors.berry,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Keranjang kamu masih kosong ♡',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: ArthaniaColors.berry,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Yuk pilih produk favoritmu dari halaman Produk.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: ArthaniaColors.cocoaMuted,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: widget.onBrowseProducts,
                                icon: const Icon(Icons.storefront_rounded, size: 18),
                                label: const Text('Lihat Pricelist'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          ...items.map((item) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: ArthaniaColors.pastelPink,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    width: 46,
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: ArthaniaColors.blush,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      item.product.iconData,
                                      color: ArthaniaColors.berry,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.product.name,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: ArthaniaColors.cocoa,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${item.variant.name} • ${formatRupiah(item.variant.price)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: ArthaniaColors.cocoaMuted,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            _QtyButton(
                                              icon: Icons.remove_rounded,
                                              onTap: () => widget.controller
                                                  .updateCartQuantity(
                                                item.key,
                                                -1,
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                              ),
                                              child: Text(
                                                '${item.quantity}',
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w800,
                                                  color: ArthaniaColors.berry,
                                                ),
                                              ),
                                            ),
                                            _QtyButton(
                                              icon: Icons.add_rounded,
                                              onTap: () => widget.controller
                                                  .updateCartQuantity(
                                                item.key,
                                                1,
                                              ),
                                            ),
                                            const Spacer(),
                                            Text(
                                              formatRupiah(item.subtotal),
                                              style: ArthaniaTypography.tabular(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: ArthaniaColors.berry,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () => widget.controller
                                        .removeFromCart(item.key),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      minimumSize: Size.zero,
                                    ),
                                    child: const Text(
                                      'Hapus',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: ArthaniaColors.dangerRose,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: ArthaniaColors.pastelPink,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SummaryRow(
                                  label: 'Subtotal',
                                  value: formatRupiah(total),
                                ),
                                const Divider(
                                  height: 18,
                                  color: ArthaniaColors.blush,
                                ),
                                _SummaryRow(
                                  label: 'Total',
                                  value: formatRupiah(total),
                                  bold: true,
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Catatan Order (ID & Server Game / Email):',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: ArthaniaColors.cocoa,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: _noteCtrl,
                                  maxLines: 2,
                                  onChanged: widget.controller.setOrderNote,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Contoh: ID 12345678 (2345) atau email@gmail.com',
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: _goToPayment,
                            icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                            label: const Text('Checkout ♡'),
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

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: ArthaniaColors.blush.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ArthaniaColors.pastelPink),
        ),
        child: Icon(icon, size: 16, color: ArthaniaColors.berry),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: bold ? 15 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: ArthaniaColors.cocoa,
          ),
        ),
        Text(
          value,
          style: ArthaniaTypography.tabular(
            fontSize: bold ? 16 : 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: bold ? ArthaniaColors.berry : ArthaniaColors.cocoa,
          ),
        ),
      ],
    );
  }
}
