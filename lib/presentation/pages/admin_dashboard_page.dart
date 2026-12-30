import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/arthania_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/order.dart';
import '../../data/models/product.dart';
import '../../state/store_controller.dart';
import '../widgets/status_badge.dart';

/// Palet netral profesional untuk Admin / Kasir Console
/// (dibedakan secara visual dari storefront customer).
class _ConsolePalette {
  _ConsolePalette._();

  static const Color bg = Color(0xFFF1F5F9); // slate-100
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFF8FAFC); // slate-50
  static const Color border = Color(0xFFE2E8F0); // slate-200
  static const Color header = Color(0xFF0F172A); // slate-900
  static const Color ink = Color(0xFF0F172A); // slate-900
  static const Color inkMuted = Color(0xFF64748B); // slate-500
  static const Color accent = ArthaniaColors.berry; // aksen brand tipis
  static const Color ok = Color(0xFF15803D);
  static const Color okBg = Color(0xFFDCFCE7);
  static const Color warn = Color(0xFFB45309);
  static const Color info = Color(0xFF1D4ED8);
  static const Color danger = Color(0xFFBE123C);
}

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    required this.controller,
    this.initialTabIndex = 0,
    this.showBackButton = true,
  });

  final StoreController controller;
  final int initialTabIndex;
  final bool showBackButton;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _orderSearchCtrl = TextEditingController();
  final TextEditingController _catalogSearchCtrl = TextEditingController();

  OrderStatus? _statusFilter;
  bool _isRefreshing = false;
  final Set<String> _updatingOrderIds = {};
  final Set<String> _updatingVariantIds = {};
  final Map<String, int> _pendingStockDrafts = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    if (widget.controller.currentUser?.isAdmin ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshAll();
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _orderSearchCtrl.dispose();
    _catalogSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await Future.wait([
        widget.controller.refreshOrders(),
        widget.controller.loadProducts(includeInactiveForAdmin: true),
      ]);
      if (mounted) {
        _pendingStockDrafts.clear();
      }
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal memuat ulang data: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isRefreshing = false);
    }
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: isError ? _ConsolePalette.danger : _ConsolePalette.header,
          content: Text(
            message,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      );
  }

  Future<void> _copyText(String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    _showSnack('$label disalin ke clipboard.');
  }

  Future<void> _updateOrderStatus(StoreOrder order, OrderStatus next) async {
    if (order.status == next) return;
    setState(() => _updatingOrderIds.add(order.id));
    try {
      await widget.controller.updateOrderStatus(
        order.id,
        next,
        orderCode: order.orderCode,
      );
      if (!mounted) return;
      _showSnack(
        'Status ${order.orderCode} diubah ke ${_statusChipLabel(next)}.',
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal memperbarui status: $e', isError: true);
    } finally {
      if (mounted) setState(() => _updatingOrderIds.remove(order.id));
    }
  }

  Future<void> _saveVariantStock(Product product, ProductVariant variant) async {
    final nextStock = _pendingStockDrafts[variant.id] ?? variant.stock;
    if (nextStock < 0) {
      _showSnack('Stok tidak boleh negatif.', isError: true);
      return;
    }

    setState(() => _updatingVariantIds.add(variant.id));
    try {
      await widget.controller.updateVariant(
        productId: product.id,
        variantId: variant.id,
        stock: nextStock,
      );
      if (!mounted) return;
      setState(() => _pendingStockDrafts.remove(variant.id));
      _showSnack('Stok "${variant.name}" diperbarui ke $nextStock.');
    } catch (e) {
      if (!mounted) return;
      _showSnack('Gagal menyimpan stok: $e', isError: true);
    } finally {
      if (mounted) setState(() => _updatingVariantIds.remove(variant.id));
    }
  }

  void _stepDraftStock(ProductVariant variant, int delta) {
    final current = _pendingStockDrafts[variant.id] ?? variant.stock;
    final next = (current + delta).clamp(0, 999999);
    setState(() {
      if (next == variant.stock) {
        _pendingStockDrafts.remove(variant.id);
      } else {
        _pendingStockDrafts[variant.id] = next;
      }
    });
  }

  void _showProofPreviewDialog(StoreOrder order) {
    final hasLocal = order.localProofBytes != null;
    final hasRemote =
        order.paymentProofUrl != null && order.paymentProofUrl!.isNotEmpty;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        insetPadding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Preview Bukti Pembayaran',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _ConsolePalette.ink,
                            ),
                          ),
                          Text(
                            '${order.orderCode} • ${formatRupiah(order.totalAmount)}',
                            style: ArthaniaTypography.tabular(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _ConsolePalette.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const Divider(height: 18, color: _ConsolePalette.border),
                Flexible(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      color: _ConsolePalette.bg,
                      child: (hasLocal || hasRemote)
                          ? InteractiveViewer(
                              minScale: 0.8,
                              maxScale: 4.0,
                              child: hasLocal
                                  ? Image.memory(
                                      order.localProofBytes!,
                                      fit: BoxFit.contain,
                                    )
                                  : Image.network(
                                      order.paymentProofUrl!,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(24),
                                          child: Text(
                                            'Gagal memuat gambar bukti bayar.',
                                            style: TextStyle(
                                              color: _ConsolePalette.danger,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                            )
                          : const Padding(
                              padding: EdgeInsets.all(32),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.image_not_supported_outlined,
                                    size: 40,
                                    color: _ConsolePalette.inkMuted,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Belum ada bukti transfer terlampir.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: _ConsolePalette.inkMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showEditVariantDialog(
    Product product,
    ProductVariant variant,
  ) async {
    final nameCtrl = TextEditingController(text: variant.name);
    final priceCtrl = TextEditingController(text: variant.price.toString());
    final stockCtrl = TextEditingController(text: variant.stock.toString());
    var isActive = variant.isActive;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text(
            'Edit Varian • ${product.name}',
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: _ConsolePalette.ink,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: _consoleInputDecoration(labelText: 'Label / Nama Varian'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    style: ArthaniaTypography.tabular(
                      color: _ConsolePalette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: _consoleInputDecoration(
                      labelText: 'Harga (Rp)',
                      prefixText: 'Rp ',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: stockCtrl,
                    keyboardType: TextInputType.number,
                    style: ArthaniaTypography.tabular(
                      color: _ConsolePalette.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    decoration: _consoleInputDecoration(labelText: 'Stok'),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Status Varian Aktif',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    value: isActive,
                    activeThumbColor: _ConsolePalette.accent,
                    onChanged: (val) => setDialogState(() => isActive = val),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _ConsolePalette.header,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final parsedPrice = int.tryParse(priceCtrl.text.trim());
      final parsedStock = int.tryParse(stockCtrl.text.trim());
      if (nameCtrl.text.trim().isEmpty ||
          parsedPrice == null ||
          parsedPrice < 0 ||
          parsedStock == null ||
          parsedStock < 0) {
        _showSnack('Periksa kembali label, harga, dan stok varian.', isError: true);
      } else {
        try {
          await widget.controller.updateVariant(
            productId: product.id,
            variantId: variant.id,
            name: nameCtrl.text.trim(),
            price: parsedPrice,
            stock: parsedStock,
            isActive: isActive,
          );
          if (!mounted) return;
          setState(() => _pendingStockDrafts.remove(variant.id));
          _showSnack('Varian "${nameCtrl.text.trim()}" berhasil diperbarui.');
        } catch (e) {
          if (!mounted) return;
          _showSnack('Gagal menyimpan varian: $e', isError: true);
        }
      }
    }

    nameCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();
  }

  Future<void> _showAddVariantDialog(Product product) async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '100');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Tambah Varian • ${product.name}',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            color: _ConsolePalette.ink,
          ),
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: _consoleInputDecoration(
                    labelText: 'Label / Nama Varian',
                    hintText: 'Contoh: WDP 7x',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _consoleInputDecoration(
                    labelText: 'Harga (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: stockCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _consoleInputDecoration(labelText: 'Stok Awal'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _ConsolePalette.header,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );

    if (saved == true && mounted) {
      final parsedPrice = int.tryParse(priceCtrl.text.trim());
      final parsedStock = int.tryParse(stockCtrl.text.trim());
      if (nameCtrl.text.trim().isEmpty ||
          parsedPrice == null ||
          parsedPrice < 0 ||
          parsedStock == null ||
          parsedStock < 0) {
        _showSnack('Lengkapi label, harga, dan stok varian yang valid.', isError: true);
      } else {
        try {
          await widget.controller.addVariant(
            productId: product.id,
            name: nameCtrl.text.trim(),
            price: parsedPrice,
            stock: parsedStock,
          );
          if (!mounted) return;
          _showSnack('Varian "${nameCtrl.text.trim()}" berhasil ditambahkan.');
        } catch (e) {
          if (!mounted) return;
          _showSnack('Gagal menambah varian: $e', isError: true);
        }
      }
    }

    nameCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();
  }

  Future<void> _showAddProductDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final estCtrl = TextEditingController(text: '5-30 menit');
    final warrantyCtrl = TextEditingController(text: 'Garansi penuh');
    final badgeCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '50');
    final variantNameCtrl = TextEditingController();
    final variantPriceCtrl = TextEditingController();
    var category = StoreCategory.mlbbGame;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: const Text(
            'Tambah Produk Baru',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _ConsolePalette.ink,
            ),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<StoreCategory>(
                    initialValue: category,
                    decoration: _consoleInputDecoration(labelText: 'Kategori'),
                    items: StoreCategory.values
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.label)))
                        .toList(),
                    onChanged: (next) {
                      if (next != null) setDialogState(() => category = next);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: _consoleInputDecoration(
                      labelText: 'Nama Produk',
                      hintText: 'Contoh: YouTube Premium',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: _consoleInputDecoration(labelText: 'Deskripsi Singkat'),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: estCtrl,
                          decoration: _consoleInputDecoration(labelText: 'Estimasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: badgeCtrl,
                          decoration: _consoleInputDecoration(
                            labelText: 'Badge (opsional)',
                            hintText: 'Promo',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: warrantyCtrl,
                          decoration: _consoleInputDecoration(labelText: 'Garansi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 92,
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: _consoleInputDecoration(labelText: 'Stok'),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20, color: _ConsolePalette.border),
                  TextField(
                    controller: variantNameCtrl,
                    decoration: _consoleInputDecoration(
                      labelText: 'Label Varian Awal',
                      hintText: 'Contoh: 1 Bulan Famplan',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: variantPriceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: _consoleInputDecoration(
                      labelText: 'Harga Varian Awal (Rp)',
                      prefixText: 'Rp ',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _ConsolePalette.header,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Simpan Produk'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final parsedStock = int.tryParse(stockCtrl.text.trim()) ?? 0;
      final parsedPrice = int.tryParse(variantPriceCtrl.text.trim());
      if (nameCtrl.text.trim().isEmpty ||
          variantNameCtrl.text.trim().isEmpty ||
          parsedPrice == null ||
          parsedPrice < 0) {
        _showSnack('Nama produk, varian awal, dan harga wajib valid.', isError: true);
      } else {
        try {
          await widget.controller.addProduct(
            category: category,
            name: nameCtrl.text.trim(),
            description: descCtrl.text.trim(),
            estimation: estCtrl.text.trim(),
            warranty: warrantyCtrl.text.trim(),
            badge: badgeCtrl.text.trim(),
            iconKey: _defaultIconKeyForCategory(category),
            stock: parsedStock < 0 ? 0 : parsedStock,
            initialVariantName: variantNameCtrl.text.trim(),
            initialVariantPrice: parsedPrice,
          );
          if (!mounted) return;
          _showSnack('Produk "${nameCtrl.text.trim()}" berhasil ditambahkan.');
        } catch (e) {
          if (!mounted) return;
          _showSnack('Gagal menambah produk: $e', isError: true);
        }
      }
    }

    nameCtrl.dispose();
    descCtrl.dispose();
    estCtrl.dispose();
    warrantyCtrl.dispose();
    badgeCtrl.dispose();
    stockCtrl.dispose();
    variantNameCtrl.dispose();
    variantPriceCtrl.dispose();
  }

  InputDecoration _consoleInputDecoration({
    String? labelText,
    String? hintText,
    String? prefixText,
    Widget? prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      prefixText: prefixText,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      labelStyle: const TextStyle(
        color: _ConsolePalette.inkMuted,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
      hintStyle: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _ConsolePalette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _ConsolePalette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: _ConsolePalette.header, width: 1.4),
      ),
    );
  }

  String _defaultIconKeyForCategory(StoreCategory category) {
    switch (category) {
      case StoreCategory.mlbbGame:
        return 'diamond';
      case StoreCategory.robux:
        return 'robux';
      case StoreCategory.appsPremium:
        return 'sparkle';
      case StoreCategory.jokiMlbb:
        return 'trophy';
      case StoreCategory.otherGames:
        return 'controller';
    }
  }

  String _statusChipLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.processing:
        return 'Diproses';
      case OrderStatus.completed:
        return 'Selesai';
      case OrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  List<StoreOrder> _filterOrders(List<StoreOrder> allOrders) {
    final q = _orderSearchCtrl.text.trim().toLowerCase();
    return allOrders.where((o) {
      if (_statusFilter != null && o.status != _statusFilter) return false;
      if (q.isEmpty) return true;
      return o.orderCode.toLowerCase().contains(q) ||
          o.customerEmail.toLowerCase().contains(q) ||
          o.customerName.toLowerCase().contains(q) ||
          o.note.toLowerCase().contains(q);
    }).toList();
  }

  List<Product> _filterProducts(List<Product> allProducts) {
    final q = _catalogSearchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return allProducts;
    return allProducts.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.category.label.toLowerCase().contains(q) ||
          p.variants.any((v) => v.name.toLowerCase().contains(q));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _ConsolePalette.bg,
      body: SafeArea(
        child: AnimatedBuilder(
          animation: widget.controller,
          builder: (_, _) {
            final user = widget.controller.currentUser;
            if (user == null || !user.isAdmin) {
              return _buildAccessDenied(context);
            }

            final orders = widget.controller.adminOrders;
            final products = widget.controller.adminProducts;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildTopBar(
                  ordersCount: orders.length,
                  productsCount: products.length,
                  adminEmail: user.email,
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildOrdersTab(orders),
                          _buildCatalogTab(products),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildAccessDenied(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 380),
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.all(26),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _ConsolePalette.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _ConsolePalette.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 26,
                color: _ConsolePalette.header,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Akses Ditolak',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _ConsolePalette.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Halaman Admin / Kasir hanya tersedia untuk akun dengan role admin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: _ConsolePalette.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _ConsolePalette.header,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Kembali'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required int ordersCount,
    required int productsCount,
    required String adminEmail,
  }) {
    final isWide = MediaQuery.sizeOf(context).width >= 680;
    final envLabel = AppConfig.isSupabaseConfigured
        ? 'Supabase Live'
        : AppConfig.isLocalApiConfigured
            ? 'MySQL Laragon'
            : 'Preview Lokal';

    return Column(
      children: [
        Container(
          color: _ConsolePalette.header,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      tooltip: 'Kembali',
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    )
                  else
                    const SizedBox(width: 8),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: _ConsolePalette.accent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.space_dashboard_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin / Kasir Dashboard',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: isWide ? 17 : 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            _DarkStatusBadge(
                              dotColor: const Color(0xFF4ADE80),
                              label: envLabel,
                            ),
                            _DarkStatusBadge(
                              icon: Icons.verified_user_rounded,
                              label: adminEmail,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  isWide
                      ? OutlinedButton.icon(
                          onPressed: _isRefreshing ? null : _refreshAll,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Color(0xFF334155)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                          icon: _isRefreshing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Refresh', style: TextStyle(fontSize: 12.5)),
                        )
                      : IconButton(
                          onPressed: _isRefreshing ? null : _refreshAll,
                          tooltip: 'Refresh',
                          icon: _isRefreshing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.refresh_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                        ),
                ],
              ),
            ),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(
              bottom: BorderSide(color: _ConsolePalette.border),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: TabBar(
                controller: _tabController,
                labelColor: _ConsolePalette.ink,
                unselectedLabelColor: _ConsolePalette.inkMuted,
                indicatorColor: _ConsolePalette.accent,
                indicatorWeight: 2.5,
                labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                unselectedLabelStyle:
                    const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                tabs: [
                  Tab(
                    text: isWide
                        ? 'Pesanan Masuk ($ordersCount)'
                        : 'Pesanan ($ordersCount)',
                  ),
                  Tab(
                    text: isWide
                        ? 'Edit Stok & Katalog ($productsCount)'
                        : 'Edit Stok ($productsCount)',
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrdersTab(List<StoreOrder> allOrders) {
    final totalCount = allOrders.length;
    final activeCount = allOrders
        .where((o) =>
            o.status == OrderStatus.pending ||
            o.status == OrderStatus.processing)
        .length;
    final completedOrders =
        allOrders.where((o) => o.status == OrderStatus.completed).toList();
    final completedCount = completedOrders.length;
    final revenue =
        completedOrders.fold<int>(0, (sum, o) => sum + o.totalAmount);

    final filtered = _filterOrders(allOrders);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // KPI Strip
        LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 740;
            final cards = [
              _ConsoleKpiCard(
                label: 'Total Order',
                value: '$totalCount',
                icon: Icons.receipt_long_rounded,
                accent: _ConsolePalette.header,
              ),
              _ConsoleKpiCard(
                label: 'Pending / Diproses',
                value: '$activeCount',
                icon: Icons.pending_actions_rounded,
                accent: _ConsolePalette.warn,
              ),
              _ConsoleKpiCard(
                label: 'Selesai',
                value: '$completedCount',
                icon: Icons.check_circle_rounded,
                accent: _ConsolePalette.ok,
              ),
              _ConsoleKpiCard(
                label: 'Omzet',
                value: formatRupiah(revenue),
                icon: Icons.payments_rounded,
                accent: _ConsolePalette.info,
              ),
            ];

            if (isDesktop) {
              return Row(
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    Expanded(child: cards[i]),
                    if (i < cards.length - 1) const SizedBox(width: 10),
                  ],
                ],
              );
            }

            final halfWidth = (constraints.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children:
                  cards.map((c) => SizedBox(width: halfWidth, child: c)).toList(),
            );
          },
        ),
        const SizedBox(height: 12),

        // Toolbar Pencarian & Filter Status
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _ConsolePalette.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _orderSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: _consoleInputDecoration(
                  hintText: 'Cari kode order, email, nama, atau ID/Server...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: _ConsolePalette.inkMuted,
                  ),
                  suffixIcon: _orderSearchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _orderSearchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 17),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _ConsoleFilterChip(
                      label: 'Semua (${allOrders.length})',
                      selected: _statusFilter == null,
                      onTap: () => setState(() => _statusFilter = null),
                    ),
                    ...OrderStatus.values.map((s) {
                      final count =
                          allOrders.where((o) => o.status == s).length;
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _ConsoleFilterChip(
                          label: '${_statusChipLabel(s)} ($count)',
                          selected: _statusFilter == s,
                          onTap: () => setState(() => _statusFilter = s),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _ConsolePalette.border),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.inbox_outlined,
                  size: 38,
                  color: _ConsolePalette.inkMuted,
                ),
                const SizedBox(height: 8),
                Text(
                  allOrders.isEmpty
                      ? 'Belum ada pesanan masuk.'
                      : 'Tidak ada pesanan yang cocok dengan filter.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _ConsolePalette.ink,
                  ),
                ),
                if (_statusFilter != null ||
                    _orderSearchCtrl.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () {
                      _orderSearchCtrl.clear();
                      setState(() => _statusFilter = null);
                    },
                    child: const Text('Reset Filter'),
                  ),
                ],
              ],
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 920;
              if (!twoCols) {
                return Column(
                  children: filtered
                      .map(
                        (order) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ConsoleOrderCard(
                            order: order,
                            isUpdating: _updatingOrderIds.contains(order.id),
                            onCopyCode: () =>
                                _copyText('Kode order', order.orderCode),
                            onCopyNote: () =>
                                _copyText('Catatan order', order.note),
                            onPreviewProof: () =>
                                _showProofPreviewDialog(order),
                            onChangeStatus: (next) =>
                                _updateOrderStatus(order, next),
                            statusLabelBuilder: _statusChipLabel,
                          ),
                        ),
                      )
                      .toList(),
                );
              }

              final cardWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: filtered
                    .map(
                      (order) => SizedBox(
                        width: cardWidth,
                        child: _ConsoleOrderCard(
                          order: order,
                          isUpdating: _updatingOrderIds.contains(order.id),
                          onCopyCode: () =>
                              _copyText('Kode order', order.orderCode),
                          onCopyNote: () =>
                              _copyText('Catatan order', order.note),
                          onPreviewProof: () => _showProofPreviewDialog(order),
                          onChangeStatus: (next) =>
                              _updateOrderStatus(order, next),
                          statusLabelBuilder: _statusChipLabel,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _buildCatalogTab(List<Product> allProducts) {
    final filtered = _filterProducts(allProducts);
    final activeCount = allProducts.where((p) => p.isActive).length;
    final totalVariants =
        allProducts.fold<int>(0, (sum, p) => sum + p.variants.length);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // Toolbar Edit Stok & Katalog
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _ConsolePalette.border),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 560;
              final searchField = TextField(
                controller: _catalogSearchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: _consoleInputDecoration(
                  hintText: 'Cari produk atau varian untuk edit stok...',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 19,
                    color: _ConsolePalette.inkMuted,
                  ),
                  suffixIcon: _catalogSearchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _catalogSearchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 17),
                        ),
                ),
              );

              final summaryAndAdd = Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: _ConsolePalette.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: _ConsolePalette.border),
                    ),
                    child: Text(
                      '$activeCount/${allProducts.length} aktif • $totalVariants varian',
                      style: ArthaniaTypography.tabular(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _ConsolePalette.inkMuted,
                      ),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _showAddProductDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _ConsolePalette.header,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text(
                      'Produk Baru',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchField,
                    const SizedBox(height: 10),
                    summaryAndAdd,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 10),
                  summaryAndAdd,
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),

        if (filtered.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _ConsolePalette.border),
            ),
            child: const Center(
              child: Text(
                'Produk tidak ditemukan.',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _ConsolePalette.inkMuted,
                ),
              ),
            ),
          )
        else
          ...filtered.map((product) {
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: product.isActive
                      ? _ConsolePalette.border
                      : const Color(0xFFCBD5E1),
                ),
              ),
              child: ExpansionTile(
                shape: const Border(),
                collapsedShape: const Border(),
                initiallyExpanded: filtered.length <= 3,
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: product.isActive
                        ? _ConsolePalette.bg
                        : const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    product.iconData,
                    size: 19,
                    color: product.isActive
                        ? _ConsolePalette.ink
                        : _ConsolePalette.inkMuted,
                  ),
                ),
                title: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      product.name,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: product.isActive
                            ? _ConsolePalette.ink
                            : _ConsolePalette.inkMuted,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: product.isActive
                            ? _ConsolePalette.okBg
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        product.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: product.isActive
                              ? _ConsolePalette.ok
                              : _ConsolePalette.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  '${product.category.shortLabel} • ${product.variants.length} varian • Mulai ${formatRupiah(product.minPrice)}',
                  style: ArthaniaTypography.tabular(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _ConsolePalette.inkMuted,
                  ),
                ),
                trailing: Switch(
                  value: product.isActive,
                  activeThumbColor: _ConsolePalette.accent,
                  onChanged: (val) async {
                    try {
                      await widget.controller
                          .toggleProductActive(product.id, val);
                      if (!mounted) return;
                      _showSnack(
                        '${product.name} ${val ? 'diaktifkan' : 'dinonaktifkan'}.',
                      );
                    } catch (e) {
                      if (!mounted) return;
                      _showSnack('Gagal ubah status produk: $e', isError: true);
                    }
                  },
                ),
                children: [
                  const Divider(height: 1, color: _ConsolePalette.border),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...product.variants.map((v) {
                          final draftStock =
                              _pendingStockDrafts[v.id] ?? v.stock;
                          final isDirty = draftStock != v.stock;
                          final isSaving = _updatingVariantIds.contains(v.id);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: v.isActive
                                  ? _ConsolePalette.surfaceAlt
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isDirty
                                    ? _ConsolePalette.accent
                                    : _ConsolePalette.border,
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, rowConstraints) {
                                final stackRow = rowConstraints.maxWidth < 500;
                                final infoPart = Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      v.name + (v.isActive ? '' : ' (Nonaktif)'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: v.isActive
                                            ? _ConsolePalette.ink
                                            : _ConsolePalette.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      formatRupiah(v.price),
                                      style: ArthaniaTypography.tabular(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: _ConsolePalette.accent,
                                      ),
                                    ),
                                  ],
                                );

                                final stockControls = Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    // Stepper Edit Stok
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: _ConsolePalette.border,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _StockStepButton(
                                            icon: Icons.remove_rounded,
                                            onTap: isSaving
                                                ? null
                                                : () => _stepDraftStock(v, -1),
                                          ),
                                          Container(
                                            constraints: const BoxConstraints(
                                              minWidth: 44,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              '$draftStock',
                                              style: ArthaniaTypography.tabular(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: draftStock <= 5
                                                    ? _ConsolePalette.danger
                                                    : _ConsolePalette.ink,
                                              ),
                                            ),
                                          ),
                                          _StockStepButton(
                                            icon: Icons.add_rounded,
                                            onTap: isSaving
                                                ? null
                                                : () => _stepDraftStock(v, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (isDirty)
                                      ElevatedButton.icon(
                                        onPressed: isSaving
                                            ? null
                                            : () => _saveVariantStock(product, v),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: _ConsolePalette.ok,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 7,
                                          ),
                                          minimumSize: Size.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        icon: isSaving
                                            ? const SizedBox(
                                                width: 12,
                                                height: 12,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : const Icon(Icons.check_rounded,
                                                size: 14),
                                        label: const Text(
                                          'Simpan',
                                          style: TextStyle(fontSize: 11.5),
                                        ),
                                      ),
                                    OutlinedButton.icon(
                                      onPressed: () =>
                                          _showEditVariantDialog(product, v),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: _ConsolePalette.ink,
                                        side: const BorderSide(
                                          color: _ConsolePalette.border,
                                        ),
                                        backgroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 9,
                                          vertical: 7,
                                        ),
                                        minimumSize: Size.zero,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                      icon: const Icon(Icons.edit_outlined,
                                          size: 14),
                                      label: const Text(
                                        'Edit',
                                        style: TextStyle(fontSize: 11.5),
                                      ),
                                    ),
                                  ],
                                );

                                if (stackRow) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      infoPart,
                                      const SizedBox(height: 8),
                                      stockControls,
                                    ],
                                  );
                                }

                                return Row(
                                  children: [
                                    Expanded(child: infoPart),
                                    const SizedBox(width: 10),
                                    stockControls,
                                  ],
                                );
                              },
                            ),
                          );
                        }),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => _showAddVariantDialog(product),
                            style: TextButton.styleFrom(
                              foregroundColor: _ConsolePalette.ink,
                            ),
                            icon: const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 17,
                            ),
                            label: const Text(
                              'Tambah Varian',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _DarkStatusBadge extends StatelessWidget {
  const _DarkStatusBadge({
    this.dotColor,
    this.icon,
    required this.label,
  });

  final Color? dotColor;
  final IconData? icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6.5,
              height: 6.5,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 11.5, color: const Color(0xFFCBD5E1)),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFE2E8F0),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsoleKpiCard extends StatelessWidget {
  const _ConsoleKpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _ConsolePalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _ConsolePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: _ConsolePalette.inkMuted,
                  ),
                ),
              ),
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(icon, size: 15, color: accent),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: ArthaniaTypography.tabular(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: _ConsolePalette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConsoleFilterChip extends StatelessWidget {
  const _ConsoleFilterChip({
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
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: selected ? _ConsolePalette.header : _ConsolePalette.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? _ConsolePalette.header : _ConsolePalette.border,
          ),
        ),
        child: Text(
          label,
          style: ArthaniaTypography.tabular(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : _ConsolePalette.ink,
          ),
        ),
      ),
    );
  }
}

class _StockStepButton extends StatelessWidget {
  const _StockStepButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 16,
          color: onTap == null
              ? const Color(0xFFCBD5E1)
              : _ConsolePalette.ink,
        ),
      ),
    );
  }
}

class _ConsoleOrderCard extends StatelessWidget {
  const _ConsoleOrderCard({
    required this.order,
    required this.isUpdating,
    required this.onCopyCode,
    required this.onCopyNote,
    required this.onPreviewProof,
    required this.onChangeStatus,
    required this.statusLabelBuilder,
  });

  final StoreOrder order;
  final bool isUpdating;
  final VoidCallback onCopyCode;
  final VoidCallback onCopyNote;
  final VoidCallback onPreviewProof;
  final ValueChanged<OrderStatus> onChangeStatus;
  final String Function(OrderStatus) statusLabelBuilder;

  @override
  Widget build(BuildContext context) {
    final hasLocalProof = order.localProofBytes != null;
    final hasRemoteProof =
        order.paymentProofUrl != null && order.paymentProofUrl!.isNotEmpty;
    final hasProof = hasLocalProof || hasRemoteProof;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _ConsolePalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _ConsolePalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            order.orderCode,
                            overflow: TextOverflow.ellipsis,
                            style: ArthaniaTypography.tabular(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: _ConsolePalette.ink,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: onCopyCode,
                          borderRadius: BorderRadius.circular(6),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(
                              Icons.copy_rounded,
                              size: 13.5,
                              color: _ConsolePalette.inkMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      formatDateTime(order.createdAt),
                      style: ArthaniaTypography.tabular(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _ConsolePalette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: order.status),
            ],
          ),
          const Divider(height: 18, color: _ConsolePalette.border),
          Text(
            '${order.customerName} • ${order.customerEmail}',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: _ConsolePalette.ink,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: _ConsolePalette.surfaceAlt,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _ConsolePalette.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CATATAN ORDER',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                          color: _ConsolePalette.inkMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.note.isEmpty ? '-' : order.note,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: _ConsolePalette.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                if (order.note.isNotEmpty)
                  TextButton.icon(
                    onPressed: onCopyNote,
                    style: TextButton.styleFrom(
                      foregroundColor: _ConsolePalette.ink,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 13.5),
                    label: const Text('Copy', style: TextStyle(fontSize: 11.5)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ...order.items.map(
            (it) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      '${it.productNameSnapshot} — ${it.variantNameSnapshot} (×${it.quantity})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _ConsolePalette.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    formatRupiah(it.subtotal),
                    style: ArthaniaTypography.tabular(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _ConsolePalette.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              InkWell(
                onTap: onPreviewProof,
                borderRadius: BorderRadius.circular(8),
                child: hasProof
                    ? Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _ConsolePalette.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            hasLocalProof
                                ? Image.memory(
                                    order.localProofBytes!,
                                    fit: BoxFit.cover,
                                  )
                                : Image.network(
                                    order.paymentProofUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.broken_image_outlined,
                                      color: _ConsolePalette.inkMuted,
                                    ),
                                  ),
                            Positioned(
                              right: 2,
                              bottom: 2,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Icon(
                                  Icons.zoom_in_rounded,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _ConsolePalette.surfaceAlt,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: _ConsolePalette.border),
                        ),
                        child: const Text(
                          'Tanpa bukti',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: _ConsolePalette.inkMuted,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'TOTAL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        color: _ConsolePalette.inkMuted,
                      ),
                    ),
                    Text(
                      formatRupiah(order.totalAmount),
                      style: ArthaniaTypography.tabular(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: _ConsolePalette.ink,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onPreviewProof,
                      style: TextButton.styleFrom(
                        foregroundColor: _ConsolePalette.accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.visibility_outlined, size: 13.5),
                      label: Text(
                        hasProof ? 'Lihat Bukti' : 'Info Bukti',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<OrderStatus>(
                  initialValue: order.status,
                  decoration: InputDecoration(
                    labelText: 'Update Status',
                    isDense: true,
                    filled: true,
                    fillColor: _ConsolePalette.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide:
                          const BorderSide(color: _ConsolePalette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide:
                          const BorderSide(color: _ConsolePalette.border),
                    ),
                  ),
                  items: OrderStatus.values
                      .map(
                        (s) => DropdownMenuItem(
                          value: s,
                          child: Text(statusLabelBuilder(s)),
                        ),
                      )
                      .toList(),
                  onChanged: isUpdating
                      ? null
                      : (next) {
                          if (next != null) onChangeStatus(next);
                        },
                ),
              ),
              if (isUpdating) ...[
                const SizedBox(width: 8),
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _ConsolePalette.header,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
