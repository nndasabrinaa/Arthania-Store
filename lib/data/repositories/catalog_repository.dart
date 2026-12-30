import '../datasources/catalog_remote_datasource.dart';
import '../models/product.dart';

class CatalogRepository {
  CatalogRepository(this._remote);

  final CatalogRemoteDatasource _remote;

  Future<List<Product>> fetchProducts({bool includeInactive = false}) =>
      _remote.fetchProducts(includeInactive: includeInactive);

  Future<void> toggleProductActive(String productId, bool isActive) =>
      _remote.toggleProductActive(productId, isActive);

  Future<void> updateProductStock(String productId, int stock) =>
      _remote.updateProductStock(productId, stock);

  Future<void> updateVariantPrice({
    required String productId,
    required String variantId,
    required int newPrice,
  }) =>
      _remote.updateVariantPrice(
        productId: productId,
        variantId: variantId,
        newPrice: newPrice,
      );

  Future<void> updateVariant({
    required String productId,
    required String variantId,
    String? name,
    int? price,
    int? stock,
    bool? isActive,
  }) =>
      _remote.updateVariant(
        productId: productId,
        variantId: variantId,
        name: name,
        price: price,
        stock: stock,
        isActive: isActive,
      );

  Future<void> addVariant({
    required String productId,
    required String name,
    required int price,
    required int stock,
  }) =>
      _remote.addVariant(
        productId: productId,
        name: name,
        price: price,
        stock: stock,
      );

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
  }) =>
      _remote.addProduct(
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
}
