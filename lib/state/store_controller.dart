import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../data/models/app_user.dart';
import '../data/models/cart_item.dart';
import '../data/models/order.dart';
import '../data/models/product.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/catalog_repository.dart';
import '../data/repositories/order_repository.dart';

class StoreController extends ChangeNotifier {
  StoreController({
    required AuthRepository authRepository,
    required CatalogRepository catalogRepository,
    required OrderRepository orderRepository,
  })  : _authRepo = authRepository,
        _catalogRepo = catalogRepository,
        _orderRepo = orderRepository;

  final AuthRepository _authRepo;
  final CatalogRepository _catalogRepo;
  final OrderRepository _orderRepo;

  AppUser? currentUser;
  bool isAuthLoading = false;
  bool isCatalogLoading = false;
  bool isSubmittingOrder = false;
  String? errorMessage;

  List<Product> products = [];
  List<Product> adminProducts = [];
  StoreCategory? selectedCategory;
  String searchQuery = '';

  final List<CartItem> _cart = [];
  List<CartItem> get cartItems => List.unmodifiable(_cart);

  String orderNote = '';
  List<StoreOrder> myOrders = [];
  List<StoreOrder> adminOrders = [];
  StoreOrder? latestOrder;

  StreamSubscription<List<StoreOrder>>? _myOrdersSub;
  StreamSubscription<List<StoreOrder>>? _adminOrdersSub;

  int get cartCount => _cart.fold<int>(0, (sum, item) => sum + item.quantity);
  int get cartTotal => _cart.fold<int>(0, (sum, item) => sum + item.subtotal);

  List<Product> get filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    return products.where((product) {
      final matchesCategory =
          selectedCategory == null || product.category == selectedCategory;
      if (!matchesCategory) return false;
      if (q.isEmpty) return true;
      final inName = product.name.toLowerCase().contains(q);
      final inDesc = product.description.toLowerCase().contains(q);
      final inVariants = product.variants.any(
        (v) => v.name.toLowerCase().contains(q),
      );
      return inName || inDesc || inVariants;
    }).toList();
  }

  Future<void> bootstrap() async {
    isAuthLoading = true;
    notifyListeners();
    try {
      currentUser = await _authRepo.getCurrentUser();
      await loadProducts();
      if (currentUser != null) {
        _bindOrderStreams();
      }
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    isAuthLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      currentUser = await _authRepo.signIn(email: email, password: password);
      await loadProducts();
      _bindOrderStreams();
      return true;
    } catch (e) {
      errorMessage = _cleanError(e);
      return false;
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    isAuthLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      currentUser = await _authRepo.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
      await loadProducts();
      _bindOrderStreams();
      return true;
    } catch (e) {
      errorMessage = _cleanError(e);
      return false;
    } finally {
      isAuthLoading = false;
      notifyListeners();
    }
  }

  Future<bool> resetPassword(String email) async {
    errorMessage = null;
    try {
      await _authRepo.resetPassword(email);
      return true;
    } catch (e) {
      errorMessage = _cleanError(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    await _cancelOrderStreams();
    await _authRepo.signOut();
    currentUser = null;
    myOrders = [];
    adminOrders = [];
    latestOrder = null;
    _cart.clear();
    orderNote = '';
    selectedCategory = null;
    searchQuery = '';
    notifyListeners();
  }

  Future<void> loadProducts({bool includeInactiveForAdmin = false}) async {
    isCatalogLoading = true;
    notifyListeners();
    try {
      products = await _catalogRepo.fetchProducts();
      if (includeInactiveForAdmin || (currentUser?.isAdmin ?? false)) {
        adminProducts = await _catalogRepo.fetchProducts(includeInactive: true);
      }
    } catch (e) {
      errorMessage = _cleanError(e);
    } finally {
      isCatalogLoading = false;
      notifyListeners();
    }
  }

  void setCategory(StoreCategory? category) {
    selectedCategory = category;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    searchQuery = query;
    notifyListeners();
  }

  void setOrderNote(String note) {
    orderNote = note;
  }

  void addToCart(Product product, ProductVariant variant) {
    final key = '${product.id}::${variant.id}';
    final idx = _cart.indexWhere((c) => c.key == key);
    if (idx >= 0) {
      _cart[idx] = _cart[idx].copyWith(quantity: _cart[idx].quantity + 1);
    } else {
      _cart.add(CartItem(product: product, variant: variant, quantity: 1));
    }
    notifyListeners();
  }

  void updateCartQuantity(String key, int delta) {
    final idx = _cart.indexWhere((c) => c.key == key);
    if (idx < 0) return;
    final nextQty = _cart[idx].quantity + delta;
    if (nextQty <= 0) {
      _cart.removeAt(idx);
    } else {
      _cart[idx] = _cart[idx].copyWith(quantity: nextQty);
    }
    notifyListeners();
  }

  void removeFromCart(String key) {
    _cart.removeWhere((c) => c.key == key);
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  Future<StoreOrder?> submitOrder({
    required Uint8List proofBytes,
    required String proofFileName,
    String? preferredOrderCode,
  }) async {
    final user = currentUser;
    if (user == null || _cart.isEmpty) return null;

    isSubmittingOrder = true;
    errorMessage = null;
    notifyListeners();
    try {
      final created = await _orderRepo.createOrder(
        user: user,
        items: List<CartItem>.from(_cart),
        note: orderNote,
        preferredOrderCode: preferredOrderCode,
        proofBytes: proofBytes,
        proofFileName: proofFileName,
      );
      latestOrder = created;
      _cart.clear();
      orderNote = '';
      await refreshOrders();
      return created;
    } catch (e) {
      errorMessage = _cleanError(e);
      return null;
    } finally {
      isSubmittingOrder = false;
      notifyListeners();
    }
  }

  Future<void> refreshOrders() async {
    final user = currentUser;
    if (user == null) return;
    myOrders = await _orderRepo.fetchOrders(user: user);
    if (user.isAdmin) {
      adminOrders = await _orderRepo.fetchOrders(user: user, allForAdmin: true);
    }
    notifyListeners();
  }

  Future<void> updateOrderStatus(
    String orderId,
    OrderStatus status, {
    String? orderCode,
  }) async {
    await _orderRepo.updateOrderStatus(
      orderId: orderId,
      orderCode: orderCode,
      status: status,
    );
    await refreshOrders();
  }

  Future<void> toggleProductActive(String productId, bool isActive) async {
    await _catalogRepo.toggleProductActive(productId, isActive);
    await loadProducts(includeInactiveForAdmin: true);
  }

  Future<void> updateProductStock(String productId, int stock) async {
    await _catalogRepo.updateProductStock(productId, stock);
    await loadProducts(includeInactiveForAdmin: true);
  }

  Future<void> updateVariantPrice({
    required String productId,
    required String variantId,
    required int newPrice,
  }) async {
    await _catalogRepo.updateVariantPrice(
      productId: productId,
      variantId: variantId,
      newPrice: newPrice,
    );
    await loadProducts(includeInactiveForAdmin: true);
  }

  Future<void> updateVariant({
    required String productId,
    required String variantId,
    String? name,
    int? price,
    int? stock,
    bool? isActive,
  }) async {
    await _catalogRepo.updateVariant(
      productId: productId,
      variantId: variantId,
      name: name,
      price: price,
      stock: stock,
      isActive: isActive,
    );
    await loadProducts(includeInactiveForAdmin: true);
  }

  Future<void> addVariant({
    required String productId,
    required String name,
    required int price,
    required int stock,
  }) async {
    await _catalogRepo.addVariant(
      productId: productId,
      name: name,
      price: price,
      stock: stock,
    );
    await loadProducts(includeInactiveForAdmin: true);
  }

  Future<void> addProduct({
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
  }) async {
    await _catalogRepo.addProduct(
      category: category,
      name: name,
      description: description,
      estimation: estimation,
      warranty: warranty,
      badge: badge,
      iconKey: iconKey,
      stock: stock,
      initialVariantName: initialVariantName,
      initialVariantPrice: initialVariantPrice,
    );
    await loadProducts(includeInactiveForAdmin: true);
  }

  void _bindOrderStreams() {
    _cancelOrderStreams();
    final user = currentUser;
    if (user == null) return;

    _myOrdersSub = _orderRepo
        .watchOrders(user: user)
        .listen((orders) {
      myOrders = orders;
      notifyListeners();
    });

    if (user.isAdmin) {
      _adminOrdersSub = _orderRepo
          .watchOrders(user: user, allForAdmin: true)
          .listen((orders) {
        adminOrders = orders;
        notifyListeners();
      });
    }
  }

  Future<void> _cancelOrderStreams() async {
    await _myOrdersSub?.cancel();
    await _adminOrdersSub?.cancel();
    _myOrdersSub = null;
    _adminOrdersSub = null;
  }

  String _cleanError(Object error) {
    final msg = error.toString();
    return msg.replaceFirst('Exception: ', '').trim();
  }

  @override
  void dispose() {
    _cancelOrderStreams();
    super.dispose();
  }
}
