import '../../../core/constants/app_constants.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import 'category_domain_model.dart';
import 'product_model.dart';
import 'storefront_model.dart';

/// Sort options supported by [ProductsCatalogScreen] and [ProductFilterSheet].
enum ProductSortOption {
  nearest('Terdekat'),
  priceAsc('Termurah'),
  priceDesc('Termahal'),
  ratingDesc('Rating Tertinggi');

  const ProductSortOption(this.label);
  final String label;
}

/// Immutable filter state for [ProductsCatalogScreen] and [ProductFilterSheet].
class ProductFilterCriteria {
  const ProductFilterCriteria({
    this.sortBy = ProductSortOption.nearest,
    this.categoryIds = const <String>{},
    this.subcategoryIds = const <String>{},
    this.brands = const <String>{},
    this.maxPrice = defaultMaxPrice,
    this.readyStockOnly = false,
    this.withinRadiusOnly = true,
  });

  static const double minPriceBound = 50000.0;
  static const double defaultMaxPrice = 3000000.0;
  static const ProductFilterCriteria empty = ProductFilterCriteria();

  final ProductSortOption sortBy;
  final Set<String> categoryIds;
  final Set<String> subcategoryIds;
  final Set<String> brands;
  final double maxPrice;
  final bool readyStockOnly;
  final bool withinRadiusOnly;

  bool get hasActiveFilters =>
      categoryIds.isNotEmpty ||
      subcategoryIds.isNotEmpty ||
      brands.isNotEmpty ||
      maxPrice < defaultMaxPrice ||
      readyStockOnly ||
      !withinRadiusOnly ||
      sortBy != ProductSortOption.nearest;

  int get activeFilterCount {
    var count = 0;
    if (categoryIds.isNotEmpty) count += categoryIds.length;
    if (subcategoryIds.isNotEmpty) count += subcategoryIds.length;
    if (brands.isNotEmpty) count += brands.length;
    if (maxPrice < defaultMaxPrice) count++;
    if (readyStockOnly) count++;
    if (!withinRadiusOnly) count++;
    if (sortBy != ProductSortOption.nearest) count++;
    return count;
  }

  ProductFilterCriteria copyWith({
    ProductSortOption? sortBy,
    Set<String>? categoryIds,
    Set<String>? subcategoryIds,
    Set<String>? brands,
    double? maxPrice,
    bool? readyStockOnly,
    bool? withinRadiusOnly,
  }) {
    return ProductFilterCriteria(
      sortBy: sortBy ?? this.sortBy,
      categoryIds: categoryIds ?? this.categoryIds,
      subcategoryIds: subcategoryIds ?? this.subcategoryIds,
      brands: brands ?? this.brands,
      maxPrice: maxPrice ?? this.maxPrice,
      readyStockOnly: readyStockOnly ?? this.readyStockOnly,
      withinRadiusOnly: withinRadiusOnly ?? this.withinRadiusOnly,
    );
  }

  /// Returns a copy with [categoryId] and its [childSubcategoryIds] removed.
  ProductFilterCriteria withoutCategory(
    String categoryId,
    Iterable<String> childSubcategoryIds,
  ) {
    final nextCats = Set<String>.from(categoryIds)..remove(categoryId);
    final nextSubs = Set<String>.from(subcategoryIds)
      ..removeAll(childSubcategoryIds);
    return copyWith(categoryIds: nextCats, subcategoryIds: nextSubs);
  }
}

/// Pure filtering and sorting logic for [ProductsCatalogScreen] (`CUST-06`).
class ProductsCatalogEngine {
  const ProductsCatalogEngine._();

  /// Filters and sorts products by search query, merchant, 80km radius, & criteria.
  static List<ProductItemModel> filterProducts({
    required String query,
    String? merchantId,
    required ProductFilterCriteria criteria,
    required double Function(ProductItemModel product) distanceTo,
    List<ProductItemModel>? sourceProducts,
    List<ServiceCategoryModel>? categories,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = (sourceProducts ?? MockProducts.all).where((product) {
      if (merchantId != null &&
          merchantId.isNotEmpty &&
          product.merchantId != merchantId) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final matchesText =
            product.title.toLowerCase().contains(normalizedQuery) ||
            product.brandName.toLowerCase().contains(normalizedQuery) ||
            product.merchantName.toLowerCase().contains(normalizedQuery) ||
            product.description.toLowerCase().contains(normalizedQuery);
        if (!matchesText) return false;
      }
      if (criteria.withinRadiusOnly &&
          distanceTo(product) > AppConstants.maxCoverageRadiusKm) {
        return false;
      }
      if (criteria.categoryIds.isNotEmpty) {
        if (!criteria.categoryIds.contains(product.categoryId)) {
          return false;
        }
        final catSubIds = (categories != null
                ? categories
                      .where((c) => c.id == product.categoryId)
                      .expand((c) => c.subcategories)
                : MockCategoriesDomains.subcategoriesForCategory(
                    product.categoryId,
                  ))
            .map((s) => s.id)
            .toSet();
        final pickedForCat = criteria.subcategoryIds.intersection(catSubIds);
        if (pickedForCat.isNotEmpty &&
            !pickedForCat.contains(product.subcategoryId)) {
          return false;
        }
      } else if (criteria.subcategoryIds.isNotEmpty &&
          !criteria.subcategoryIds.contains(product.subcategoryId)) {
        return false;
      }
      if (criteria.brands.isNotEmpty &&
          !criteria.brands.contains(product.brandName)) {
        return false;
      }
      if (criteria.maxPrice < ProductFilterCriteria.defaultMaxPrice &&
          product.minPrice > criteria.maxPrice) {
        return false;
      }
      if (criteria.readyStockOnly && !product.hasStock) {
        return false;
      }
      return true;
    }).toList();

    switch (criteria.sortBy) {
      case ProductSortOption.nearest:
        filtered.sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
      case ProductSortOption.priceAsc:
        filtered.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case ProductSortOption.priceDesc:
        filtered.sort((a, b) => b.minPrice.compareTo(a.minPrice));
      case ProductSortOption.ratingDesc:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return filtered;
  }

  /// Returns merchants matching [query] sorted by distance to active location.
  static List<MerchantStorefrontModel> matchingMerchants({
    required String query,
    required bool withinRadiusOnly,
    required double Function(MerchantStorefrontModel merchant) distanceTo,
    List<MerchantStorefrontModel>? sourceMerchants,
  }) {
    final q = query.trim().toLowerCase();
    final list = (sourceMerchants ?? MockProvidersMerchants.merchants).where((m) {
      if (withinRadiusOnly &&
          distanceTo(m) > AppConstants.maxCoverageRadiusKm) {
        return false;
      }
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.city.toLowerCase().contains(q) ||
          m.brandSpecialties.any((b) => b.toLowerCase().contains(q));
    }).toList();

    list.sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
    return list;
  }
}
