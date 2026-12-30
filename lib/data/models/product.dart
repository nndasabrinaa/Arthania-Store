import 'package:flutter/material.dart';

enum StoreCategory {
  mlbbGame(
    dbKey: 'mlbb_game',
    label: 'Top Up MLBB & Game',
    shortLabel: 'MLBB & Game',
    subtitle: 'WDP, Starlight & Diamond cepat',
    icon: Icons.diamond_rounded,
  ),
  robux(
    dbKey: 'robux',
    label: 'Top Up Robux',
    shortLabel: 'Robux',
    subtitle: 'Gamepass hemat & instant code',
    icon: Icons.monetization_on_rounded,
  ),
  appsPremium(
    dbKey: 'apps_premium',
    label: 'Aplikasi Premium',
    shortLabel: 'Apps Premium',
    subtitle: 'Netflix, Disney+, Spotify & lainnya',
    icon: Icons.subscriptions_rounded,
  ),
  jokiMlbb(
    dbKey: 'joki_mlbb',
    label: 'Joki MLBB',
    shortLabel: 'Joki MLBB',
    subtitle: 'Aman, cepat & privacy terjaga',
    icon: Icons.emoji_events_rounded,
  ),
  otherGames(
    dbKey: 'other_games',
    label: 'Other Games',
    shortLabel: 'Other Games',
    subtitle: 'Genshin Impact, Valorant & lainnya',
    icon: Icons.sports_esports_rounded,
  );

  const StoreCategory({
    required this.dbKey,
    required this.label,
    required this.shortLabel,
    required this.subtitle,
    required this.icon,
  });

  final String dbKey;
  final String label;
  final String shortLabel;
  final String subtitle;
  final IconData icon;

  static StoreCategory fromDbKey(String key) {
    return StoreCategory.values.firstWhere(
      (c) => c.dbKey == key,
      orElse: () => StoreCategory.mlbbGame,
    );
  }
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.productId,
    required this.name,
    required this.price,
    this.stock = 100,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final String id;
  final String productId;
  final String name;
  final int price;
  final int stock;
  final bool isActive;
  final int sortOrder;

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    return ProductVariant(
      id: (map['id'] ?? '').toString(),
      productId: (map['product_id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  ProductVariant copyWith({
    String? name,
    int? price,
    int? stock,
    bool? isActive,
  }) {
    return ProductVariant(
      id: id,
      productId: productId,
      name: name ?? this.name,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder,
    );
  }
}

class Product {
  const Product({
    required this.id,
    required this.category,
    required this.name,
    required this.slug,
    required this.description,
    this.badge,
    this.iconKey = 'diamond',
    this.stock = 100,
    this.estimation = '5-30 menit',
    this.warranty = 'Garansi penuh',
    this.isActive = true,
    this.sortOrder = 0,
    this.variants = const [],
  });

  final String id;
  final StoreCategory category;
  final String name;
  final String slug;
  final String description;
  final String? badge;
  final String iconKey;
  final int stock;
  final String estimation;
  final String warranty;
  final bool isActive;
  final int sortOrder;
  final List<ProductVariant> variants;

  int get minPrice {
    if (variants.isEmpty) return 0;
    return variants.map((v) => v.price).reduce((a, b) => a < b ? a : b);
  }

  IconData get iconData {
    switch (iconKey) {
      case 'star':
        return Icons.auto_awesome_rounded;
      case 'gem':
        return Icons.hexagon_rounded;
      case 'robux':
        return Icons.monetization_on_rounded;
      case 'card':
        return Icons.card_giftcard_rounded;
      case 'movie':
        return Icons.movie_filter_rounded;
      case 'sparkle':
        return Icons.stars_rounded;
      case 'music':
        return Icons.music_note_rounded;
      case 'palette':
        return Icons.palette_rounded;
      case 'trophy':
        return Icons.emoji_events_rounded;
      case 'controller':
        return Icons.sports_esports_rounded;
      case 'bolt':
        return Icons.bolt_rounded;
      default:
        return Icons.diamond_rounded;
    }
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    final rawVariants = map['product_variants'];
    final parsedVariants = <ProductVariant>[];
    if (rawVariants is List) {
      for (final item in rawVariants) {
        if (item is Map<String, dynamic>) {
          parsedVariants.add(ProductVariant.fromMap(item));
        } else if (item is Map) {
          parsedVariants.add(
            ProductVariant.fromMap(Map<String, dynamic>.from(item)),
          );
        }
      }
      parsedVariants.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    }

    return Product(
      id: (map['id'] ?? '').toString(),
      category: StoreCategory.fromDbKey((map['category'] ?? '').toString()),
      name: (map['name'] ?? '').toString(),
      slug: (map['slug'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      badge: map['badge']?.toString(),
      iconKey: (map['icon_key'] ?? 'diamond').toString(),
      stock: (map['stock'] as num?)?.toInt() ?? 0,
      estimation: (map['estimation'] ?? '5-30 menit').toString(),
      warranty: (map['warranty'] ?? 'Garansi penuh').toString(),
      isActive: map['is_active'] as bool? ?? true,
      sortOrder: (map['sort_order'] as num?)?.toInt() ?? 0,
      variants: parsedVariants,
    );
  }

  Product copyWith({
    int? stock,
    bool? isActive,
    List<ProductVariant>? variants,
  }) {
    return Product(
      id: id,
      category: category,
      name: name,
      slug: slug,
      description: description,
      badge: badge,
      iconKey: iconKey,
      stock: stock ?? this.stock,
      estimation: estimation,
      warranty: warranty,
      isActive: isActive ?? this.isActive,
      sortOrder: sortOrder,
      variants: variants ?? this.variants,
    );
  }
}
