/// Distinguishes general product gallery items from variant-specific photos.
enum ProductMediaType {
  general,
  variant,
}

/// Selectable SKU variant of a [ProductItemModel] with pricing, stock, and fitment.
class ProductVariantModel {
  const ProductVariantModel({
    required this.id,
    required this.name,
    required this.price,
    required this.stock,
    required this.sku,
    required this.imageIndex,
    required this.compatibilities,
  });

  final String id;
  final String name;
  final int price;
  final int stock;
  final String sku;
  final int imageIndex;
  final List<String> compatibilities;

  bool get inStock => stock > 0;
}

/// Media item in a product's 2-way gallery carousel (`CUST-07`).
class ProductMediaItem {
  const ProductMediaItem({
    required this.urlOrKey,
    required this.type,
    this.variantId,
    required this.caption,
  });

  final String urlOrKey;
  final ProductMediaType type;
  final String? variantId;
  final String caption;
}

/// Domain model for a sparepart or equipment listing (`CUST-06`, `CUST-07`).
class ProductItemModel {
  const ProductItemModel({
    required this.id,
    required this.title,
    required this.brandName,
    required this.categoryId,
    required this.subcategoryId,
    required this.merchantId,
    required this.merchantName,
    required this.merchantCity,
    required this.description,
    required this.specs,
    required this.variants,
    required this.media,
    required this.warrantyDays,
    required this.warrantySummary,
    required this.rating,
    required this.reviewCount,
    required this.soldCount,
    required this.maxDeliveryRadiusKm,
    required this.latitude,
    required this.longitude,
    this.domainId = 'repair',
    this.imageIconKey = 'package',
    this.isFeatured = false,
  });

  final String id;
  final String title;
  final String brandName;
  final String categoryId;
  final String subcategoryId;
  final String merchantId;
  final String merchantName;
  final String merchantCity;
  final String description;
  final Map<String, String> specs;
  final List<ProductVariantModel> variants;
  final List<ProductMediaItem> media;
  final int warrantyDays;
  final String warrantySummary;
  final double rating;
  final int reviewCount;
  final int soldCount;
  final double maxDeliveryRadiusKm;
  final double latitude;
  final double longitude;
  final String domainId;
  final String imageIconKey;
  final bool isFeatured;

  int get minPrice {
    if (variants.isEmpty) return 0;
    return variants
        .map((v) => v.price)
        .reduce((a, b) => a < b ? a : b);
  }

  int get maxPrice {
    if (variants.isEmpty) return 0;
    return variants
        .map((v) => v.price)
        .reduce((a, b) => a > b ? a : b);
  }

  int get totalStock =>
      variants.fold<int>(0, (sum, variant) => sum + variant.stock);

  bool get hasStock => totalStock > 0;
  bool get hasWarranty => warrantyDays > 0;

  /// Returns the primary remote image URL from [media] or [imageIconKey], if any.
  String? get primaryImageUrl {
    bool isHttpUrl(String raw) {
      final lower = raw.trim().toLowerCase();
      return lower.startsWith('http://') || lower.startsWith('https://');
    }

    for (final item in media) {
      if (isHttpUrl(item.urlOrKey)) return item.urlOrKey.trim();
    }
    return isHttpUrl(imageIconKey) ? imageIconKey.trim() : null;
  }

  ProductVariantModel? findVariantById(String variantId) {
    for (final variant in variants) {
      if (variant.id == variantId) return variant;
    }
    return null;
  }

  /// Resolves the carousel slide index for [variantId], or `-1` if unavailable.
  int mediaIndexForVariant(String variantId) {
    final direct = media.indexWhere((m) => m.variantId == variantId);
    if (direct >= 0) return direct;
    final variant = findVariantById(variantId);
    if (variant != null &&
        variant.imageIndex >= 0 &&
        variant.imageIndex < media.length) {
      return variant.imageIndex;
    }
    return -1;
  }
}
