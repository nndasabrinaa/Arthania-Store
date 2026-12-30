import 'dart:async';

import '../models/app_user.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../../core/config/app_config.dart';
import '../../core/utils/formatters.dart';
import 'dart:typed_data';

/// Store lokal sementara (in-memory) ketika Supabase URL & anon key
/// belum diisi di `AppConfig`.
/// Memungkinkan seluruh alur (Login, Katalog, Cart, QRIS Upload, Pesanan, Admin)
/// langsung bisa didemokan di Chrome sebelum koneksi Supabase aktif.
class LocalMockStore {
  LocalMockStore._();

  static final LocalMockStore instance = LocalMockStore._();

  final StreamController<List<StoreOrder>> _ordersController =
      StreamController<List<StoreOrder>>.broadcast();

  late final List<Product> products = _seedProducts();
  final List<StoreOrder> _orders = [
    StoreOrder(
      id: 'demo-order-1',
      orderCode: 'ART-20261230-001',
      userId: 'demo-user-1',
      customerName: 'Nadia Putri',
      customerEmail: 'nadia.putri@gmail.com',
      note: 'ID: 12345678 (2345) • WDP Stack',
      totalAmount: 50000,
      status: OrderStatus.pending,
      createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
      items: const [
        OrderItem(
          id: 'demo-item-1',
          orderId: 'demo-order-1',
          productId: 'p-wdp',
          variantId: 'v-wdp-2',
          productNameSnapshot: 'Weekly Diamond Pass (WDP)',
          variantNameSnapshot: 'WDP 2x',
          unitPriceSnapshot: 50000,
          quantity: 1,
          subtotal: 50000,
        ),
      ],
    ),
    StoreOrder(
      id: 'demo-order-2',
      orderCode: 'ART-20261230-002',
      userId: 'demo-user-2',
      customerName: 'Raka Pratama',
      customerEmail: 'raka.p@gmail.com',
      note: 'netflix.raka@gmail.com (Profil A)',
      totalAmount: 56000,
      status: OrderStatus.processing,
      createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
      items: const [
        OrderItem(
          id: 'demo-item-2',
          orderId: 'demo-order-2',
          productId: 'p-netflix',
          variantId: 'v-nf-1p2u',
          productNameSnapshot: 'Netflix Premium',
          variantNameSnapshot: 'Sharing 1P2U — 1 Bulan',
          unitPriceSnapshot: 28000,
          quantity: 2,
          subtotal: 56000,
        ),
      ],
    ),
    StoreOrder(
      id: 'demo-order-3',
      orderCode: 'ART-20261229-018',
      userId: 'demo-user-3',
      customerName: 'Salsa Amelia',
      customerEmail: 'salsa.am@gmail.com',
      note: 'ID: 99887766 (5521)',
      totalAmount: 124000,
      status: OrderStatus.completed,
      createdAt: DateTime.now().subtract(const Duration(hours: 5)),
      items: const [
        OrderItem(
          id: 'demo-item-3',
          orderId: 'demo-order-3',
          productId: 'p-wdp',
          variantId: 'v-wdp-5',
          productNameSnapshot: 'Weekly Diamond Pass (WDP)',
          variantNameSnapshot: 'WDP 5x',
          unitPriceSnapshot: 124000,
          quantity: 1,
          subtotal: 124000,
        ),
      ],
    ),
    StoreOrder(
      id: 'demo-order-4',
      orderCode: 'ART-20261229-011',
      userId: 'demo-user-4',
      customerName: 'Dika Saputra',
      customerEmail: 'dika.s@gmail.com',
      note: 'UID: 801234567 (Asia)',
      totalAmount: 62000,
      status: OrderStatus.cancelled,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      items: const [
        OrderItem(
          id: 'demo-item-4',
          orderId: 'demo-order-4',
          productId: 'p-genshin',
          variantId: 'v-gi-wk',
          productNameSnapshot: 'Genshin Impact (Welkin / GC)',
          variantNameSnapshot: 'Welkin Moon 1x',
          unitPriceSnapshot: 62000,
          quantity: 1,
          subtotal: 62000,
        ),
      ],
    ),
  ];

  AppUser? currentUser;

  AppUser signIn({required String email, required String password}) {
    final normalized = email.trim().toLowerCase();
    final isAdmin = normalized == AppConfig.demoAdminEmail;
    final displayName = isAdmin
        ? 'Admin Arthania'
        : normalized.split('@').first.replaceAll('.', ' ').trim();
    currentUser = AppUser(
      id: isAdmin ? 'demo-admin' : 'demo-user-$normalized',
      fullName: displayName.isEmpty ? 'Sahabat Arthania' : displayName,
      email: normalized,
      role: isAdmin ? 'admin' : 'customer',
    );
    return currentUser!;
  }

  AppUser register({
    required String fullName,
    required String email,
    required String password,
  }) {
    final normalized = email.trim().toLowerCase();
    final isAdmin = normalized == AppConfig.demoAdminEmail;
    currentUser = AppUser(
      id: isAdmin ? 'demo-admin' : 'demo-user-$normalized',
      fullName: fullName.trim(),
      email: normalized,
      role: isAdmin ? 'admin' : 'customer',
    );
    return currentUser!;
  }

  void signOut() {
    currentUser = null;
  }

  List<Product> fetchProducts({bool includeInactive = false}) {
    if (includeInactive) return List.unmodifiable(products);
    return products.where((p) => p.isActive).toList();
  }

  void toggleProductActive(String productId, bool isActive) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx >= 0) {
      products[idx] = products[idx].copyWith(isActive: isActive);
    }
  }

  void updateProductStock(String productId, int stock) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx >= 0) {
      products[idx] = products[idx].copyWith(stock: stock < 0 ? 0 : stock);
    }
  }

  void updateVariantPrice(String productId, String variantId, int newPrice) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final updatedVariants = products[idx].variants.map((v) {
      if (v.id == variantId) return v.copyWith(price: newPrice);
      return v;
    }).toList();
    products[idx] = products[idx].copyWith(variants: updatedVariants);
  }

  void updateVariant({
    required String productId,
    required String variantId,
    String? name,
    int? price,
    int? stock,
    bool? isActive,
  }) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final updatedVariants = products[idx].variants.map((v) {
      if (v.id == variantId) {
        return v.copyWith(
          name: name,
          price: price,
          stock: stock,
          isActive: isActive,
        );
      }
      return v;
    }).toList();
    products[idx] = products[idx].copyWith(variants: updatedVariants);
  }

  void addVariant({
    required String productId,
    required String name,
    required int price,
    required int stock,
  }) {
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;
    final existing = products[idx].variants;
    final nextId = 'v-local-${DateTime.now().millisecondsSinceEpoch}';
    final nextList = [
      ...existing,
      ProductVariant(
        id: nextId,
        productId: productId,
        name: name.trim(),
        price: price,
        stock: stock,
        sortOrder: existing.length + 1,
      ),
    ];
    products[idx] = products[idx].copyWith(variants: nextList);
  }

  void addProduct({
    required StoreCategory category,
    required String name,
    required String description,
    required String estimation,
    required String warranty,
    String? badge,
    required String iconKey,
    required int stock,
    required String initialVariantName,
    required int initialVariantPrice,
  }) {
    final id = 'p-local-${DateTime.now().millisecondsSinceEpoch}';
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final variant = ProductVariant(
      id: 'v-local-${DateTime.now().millisecondsSinceEpoch}',
      productId: id,
      name: initialVariantName.trim(),
      price: initialVariantPrice,
      stock: stock,
      sortOrder: 1,
    );
    products.add(
      Product(
        id: id,
        category: category,
        name: name.trim(),
        slug: '$slug-${products.length + 1}',
        description: description.trim(),
        badge: badge?.trim().isEmpty ?? true ? null : badge!.trim(),
        iconKey: iconKey,
        stock: stock,
        estimation: estimation.trim().isEmpty ? '5-30 menit' : estimation.trim(),
        warranty: warranty.trim().isEmpty ? 'Garansi penuh' : warranty.trim(),
        sortOrder: products.length + 1,
        variants: [variant],
      ),
    );
  }

  StoreOrder createOrder({
    required AppUser user,
    required List<CartItem> items,
    required String note,
    String? preferredOrderCode,
    Uint8List? proofBytes,
    String? proofFileName,
  }) {
    final orderId = 'demo-order-${DateTime.now().millisecondsSinceEpoch}';
    final orderItems = items.asMap().entries.map((entry) {
      final i = entry.key;
      final item = entry.value;
      return OrderItem(
        id: '$orderId-item-$i',
        orderId: orderId,
        productId: item.product.id,
        variantId: item.variant.id,
        productNameSnapshot: item.product.name,
        variantNameSnapshot: item.variant.name,
        unitPriceSnapshot: item.variant.price,
        quantity: item.quantity,
        subtotal: item.subtotal,
      );
    }).toList();

    final total = orderItems.fold<int>(0, (sum, i) => sum + i.subtotal);
    final code = (preferredOrderCode != null && preferredOrderCode.trim().isNotEmpty)
        ? preferredOrderCode.trim()
        : generateOrderCode();
    final order = StoreOrder(
      id: orderId,
      orderCode: code,
      userId: user.id,
      customerName: user.fullName,
      customerEmail: user.email,
      note: note.trim(),
      totalAmount: total,
      status: OrderStatus.pending,
      createdAt: DateTime.now(),
      paymentProofPath: proofFileName,
      localProofBytes: proofBytes,
      items: orderItems,
    );

    _orders.insert(0, order);
    _ordersController.add(List.unmodifiable(_orders));
    return order;
  }

  List<StoreOrder> fetchOrders({required AppUser user, bool allForAdmin = false}) {
    if (allForAdmin && user.isAdmin) {
      return List.unmodifiable(_orders);
    }
    return _orders.where((o) => o.userId == user.id).toList();
  }

  void updateOrderStatus(String orderId, OrderStatus status) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx >= 0) {
      _orders[idx] = _orders[idx].copyWith(status: status);
      _ordersController.add(List.unmodifiable(_orders));
    }
  }

  Stream<List<StoreOrder>> watchOrders({
    required AppUser user,
    bool allForAdmin = false,
  }) async* {
    yield fetchOrders(user: user, allForAdmin: allForAdmin);
    await for (final snapshot in _ordersController.stream) {
      if (allForAdmin && user.isAdmin) {
        yield snapshot;
      } else {
        yield snapshot.where((o) => o.userId == user.id).toList();
      }
    }
  }

  static List<Product> _seedProducts() {
    // PENTING: gunakan list mutable (bukan `const [...]`) agar aksi edit/tambah
    // produk & varian tidak melempar `Unsupported operation: indexed set`.
    return List<Product>.of(const [
      Product(
        id: 'p-wdp',
        category: StoreCategory.mlbbGame,
        name: 'Weekly Diamond Pass (WDP)',
        slug: 'mlbb-wdp',
        description: 'Hemat & resmi via ID + Server. Bisa stack sampai 10x.',
        badge: 'Best Seller',
        iconKey: 'diamond',
        stock: 100,
        estimation: '5-15 menit',
        warranty: 'Garansi aman & legal',
        sortOrder: 1,
        variants: [
          ProductVariant(id: 'v-wdp-1', productId: 'p-wdp', name: 'WDP 1x', price: 25000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-wdp-2', productId: 'p-wdp', name: 'WDP 2x', price: 50000, stock: 100, sortOrder: 2),
          ProductVariant(id: 'v-wdp-3', productId: 'p-wdp', name: 'WDP 3x', price: 75000, stock: 100, sortOrder: 3),
          ProductVariant(id: 'v-wdp-5', productId: 'p-wdp', name: 'WDP 5x', price: 124000, stock: 100, sortOrder: 4),
          ProductVariant(id: 'v-wdp-10', productId: 'p-wdp', name: 'WDP 10x', price: 246000, stock: 100, sortOrder: 5),
        ],
      ),
      Product(
        id: 'p-starlight',
        category: StoreCategory.mlbbGame,
        name: 'Starlight Card',
        slug: 'mlbb-starlight',
        description: 'Gift/top up Starlight Member bulanan resmi.',
        badge: 'Populer',
        iconKey: 'star',
        stock: 100,
        estimation: '5-20 menit',
        warranty: 'Garansi resmi',
        sortOrder: 2,
        variants: [
          ProductVariant(id: 'v-sl-1', productId: 'p-starlight', name: 'Starlight Card Normal', price: 45000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-sl-2', productId: 'p-starlight', name: 'Starlight Card Plus', price: 98000, stock: 100, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-mlbb-dm',
        category: StoreCategory.mlbbGame,
        name: 'Diamond MLBB Fast',
        slug: 'mlbb-diamond',
        description: 'Top up Diamond Mobile Legends proses cepat via ID & Server.',
        badge: 'Fast',
        iconKey: 'gem',
        stock: 100,
        estimation: '1-10 menit',
        warranty: 'Legal 100%',
        sortOrder: 3,
        variants: [
          ProductVariant(id: 'v-dm-86', productId: 'p-mlbb-dm', name: '86 Diamonds', price: 22000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-dm-172', productId: 'p-mlbb-dm', name: '172 Diamonds', price: 43000, stock: 100, sortOrder: 2),
          ProductVariant(id: 'v-dm-257', productId: 'p-mlbb-dm', name: '257 Diamonds', price: 64000, stock: 100, sortOrder: 3),
          ProductVariant(id: 'v-dm-514', productId: 'p-mlbb-dm', name: '514 Diamonds', price: 126000, stock: 100, sortOrder: 4),
        ],
      ),
      Product(
        id: 'p-robux-gp',
        category: StoreCategory.robux,
        name: 'Robux via Gamepass',
        slug: 'robux-gamepass',
        description: 'Robux rate hemat via Gamepass. Estimasi pending 5 hari.',
        badge: 'Hemat',
        iconKey: 'robux',
        stock: 100,
        estimation: 'Pending 5 hari',
        warranty: 'Garansi refund jika gagal',
        sortOrder: 4,
        variants: [
          ProductVariant(id: 'v-rbx-100', productId: 'p-robux-gp', name: '100 Robux', price: 15000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-rbx-300', productId: 'p-robux-gp', name: '300 Robux', price: 42000, stock: 100, sortOrder: 2),
          ProductVariant(id: 'v-rbx-500', productId: 'p-robux-gp', name: '500 Robux', price: 68000, stock: 100, sortOrder: 3),
          ProductVariant(id: 'v-rbx-1000', productId: 'p-robux-gp', name: '1000 Robux', price: 132000, stock: 100, sortOrder: 4),
        ],
      ),
      Product(
        id: 'p-robux-inst',
        category: StoreCategory.robux,
        name: 'Robux Giftcard / Instant',
        slug: 'robux-instant',
        description: 'Kode redeem / instant Robux siap pakai tanpa pending.',
        badge: 'Instant',
        iconKey: 'card',
        stock: 50,
        estimation: '5-15 menit',
        warranty: 'Garansi kode aktif',
        sortOrder: 5,
        variants: [
          ProductVariant(id: 'v-rbxi-400', productId: 'p-robux-inst', name: '400 Robux Instant', price: 78000, stock: 50, sortOrder: 1),
          ProductVariant(id: 'v-rbxi-800', productId: 'p-robux-inst', name: '800 Robux Instant', price: 152000, stock: 50, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-netflix',
        category: StoreCategory.appsPremium,
        name: 'Netflix Premium',
        slug: 'apps-netflix',
        description: 'Nonton 4K UHD tanpa iklan. Tersedia Sharing 1P2U, 1P1U & Private.',
        badge: 'Best Seller',
        iconKey: 'movie',
        stock: 40,
        estimation: '5-30 menit',
        warranty: 'Garansi full durasi',
        sortOrder: 6,
        variants: [
          ProductVariant(id: 'v-nf-1p2u', productId: 'p-netflix', name: 'Sharing 1P2U — 1 Bulan', price: 28000, stock: 25, sortOrder: 1),
          ProductVariant(id: 'v-nf-1p1u', productId: 'p-netflix', name: 'Sharing 1P1U — 1 Bulan', price: 38000, stock: 20, sortOrder: 2),
          ProductVariant(id: 'v-nf-priv', productId: 'p-netflix', name: 'Private 1 Bulan', price: 135000, stock: 10, sortOrder: 3),
        ],
      ),
      Product(
        id: 'p-disney',
        category: StoreCategory.appsPremium,
        name: 'Disney+ Hotstar',
        slug: 'apps-disney',
        description: 'Streaming film Disney, Marvel, Pixar & K-Drama favorit.',
        badge: 'Promo',
        iconKey: 'sparkle',
        stock: 35,
        estimation: '5-30 menit',
        warranty: 'Garansi full durasi',
        sortOrder: 7,
        variants: [
          ProductVariant(id: 'v-dis-sh', productId: 'p-disney', name: 'Sharing — 1 Bulan', price: 22000, stock: 35, sortOrder: 1),
          ProductVariant(id: 'v-dis-pr', productId: 'p-disney', name: 'Private — 1 Bulan', price: 65000, stock: 15, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-spotify',
        category: StoreCategory.appsPremium,
        name: 'Spotify Premium',
        slug: 'apps-spotify',
        description: 'Bebas iklan & download offline dengan akun fresh atau perpanjang.',
        badge: 'Favorit',
        iconKey: 'music',
        stock: 50,
        estimation: '5-30 menit',
        warranty: 'Garansi full durasi',
        sortOrder: 8,
        variants: [
          ProductVariant(id: 'v-sp-ind', productId: 'p-spotify', name: 'Indplan 1 Bulan', price: 20000, stock: 50, sortOrder: 1),
          ProductVariant(id: 'v-sp-fam', productId: 'p-spotify', name: 'Famplan 1 Bulan', price: 16000, stock: 50, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-design',
        category: StoreCategory.appsPremium,
        name: 'CapCut Pro & Canva Pro',
        slug: 'apps-design',
        description: 'Tools editing & desain premium untuk kebutuhan konten & kuliah.',
        badge: 'Student Pick',
        iconKey: 'palette',
        stock: 60,
        estimation: '5-20 menit',
        warranty: 'Garansi full durasi',
        sortOrder: 9,
        variants: [
          ProductVariant(id: 'v-cc-1', productId: 'p-design', name: 'CapCut Pro 1 Bulan', price: 25000, stock: 40, sortOrder: 1),
          ProductVariant(id: 'v-cv-1', productId: 'p-design', name: 'Canva Pro 1 Bulan', price: 12000, stock: 60, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-joki',
        category: StoreCategory.jokiMlbb,
        name: 'Joki Rank MLBB',
        slug: 'joki-rank',
        description: 'Dikerjakan player Mythical Immortal berpengalaman, privacy aman.',
        badge: 'Trusted',
        iconKey: 'trophy',
        stock: 20,
        estimation: 'Sesuai target rank',
        warranty: 'Garansi target tercapai',
        sortOrder: 10,
        variants: [
          ProductVariant(id: 'v-jk-ep', productId: 'p-joki', name: 'Epic (per bintang)', price: 6000, stock: 20, sortOrder: 1),
          ProductVariant(id: 'v-jk-lg', productId: 'p-joki', name: 'Legend (per bintang)', price: 8000, stock: 20, sortOrder: 2),
          ProductVariant(id: 'v-jk-my', productId: 'p-joki', name: 'Mythic (per bintang)', price: 12000, stock: 20, sortOrder: 3),
        ],
      ),
      Product(
        id: 'p-genshin',
        category: StoreCategory.otherGames,
        name: 'Genshin Impact (Welkin / GC)',
        slug: 'other-genshin',
        description: 'Blessing of the Welkin Moon & Genesis Crystal via UID + Server.',
        badge: 'Fast',
        iconKey: 'controller',
        stock: 100,
        estimation: '5-15 menit',
        warranty: 'Legal 100%',
        sortOrder: 11,
        variants: [
          ProductVariant(id: 'v-gi-wk', productId: 'p-genshin', name: 'Welkin Moon 1x', price: 62000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-gi-gc', productId: 'p-genshin', name: '300+30 Genesis Crystal', price: 62000, stock: 100, sortOrder: 2),
        ],
      ),
      Product(
        id: 'p-valorant',
        category: StoreCategory.otherGames,
        name: 'Valorant Points (VP)',
        slug: 'other-valorant',
        description: 'Top up VP Riot ID region Indonesia.',
        badge: 'Fast',
        iconKey: 'bolt',
        stock: 100,
        estimation: '5-15 menit',
        warranty: 'Legal 100%',
        sortOrder: 12,
        variants: [
          ProductVariant(id: 'v-vp-475', productId: 'p-valorant', name: '475 VP', price: 52000, stock: 100, sortOrder: 1),
          ProductVariant(id: 'v-vp-1000', productId: 'p-valorant', name: '1000 VP', price: 105000, stock: 100, sortOrder: 2),
        ],
      ),
    ]);
  }
}
