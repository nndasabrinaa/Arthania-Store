import 'product.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.variant,
    this.quantity = 1,
  });

  final Product product;
  final ProductVariant variant;
  final int quantity;

  String get key => '${product.id}::${variant.id}';

  int get subtotal => variant.price * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      product: product,
      variant: variant,
      quantity: quantity ?? this.quantity,
    );
  }
}
