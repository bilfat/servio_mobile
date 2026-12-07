import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../data/mock/mock_services.dart';
import 'category_domain_model.dart';
import 'product_model.dart';
import 'service_model.dart';
import 'storefront_model.dart';

/// Sort options supported by [ServicesCatalogScreen].
enum ServiceSortOption {
  relevant('Paling Relevan'),
  priceAsc('Harga Terendah'),
  priceDesc('Harga Tertinggi'),
  ratingDesc('Rating Tertinggi');

  const ServiceSortOption(this.label);
  final String label;
}

/// Immutable filter state for [ServicesCatalogScreen] and [ServiceFilterSheet].
class ServiceFilterCriteria {
  const ServiceFilterCriteria({
    this.sortBy = ServiceSortOption.relevant,
    this.categoryIds = const <String>{},
    this.subcategoryIds = const <String>{},
    this.executionMode,
    this.surveyRequirement,
    this.maxPrice = defaultMaxPrice,
    this.minRating = 0.0,
    this.withinRadiusOnly = false,
  });

  static const double minPriceBound = 100000.0;
  static const double defaultMaxPrice = 2000000.0;
  static const ServiceFilterCriteria empty = ServiceFilterCriteria();

  final ServiceSortOption sortBy;
  final Set<String> categoryIds;
  final Set<String> subcategoryIds;
  final String? executionMode;
  final SurveyRequirement? surveyRequirement;
  final double maxPrice;
  final double minRating;
  final bool withinRadiusOnly;

  bool get hasActiveFilters =>
      categoryIds.isNotEmpty ||
      subcategoryIds.isNotEmpty ||
      executionMode != null ||
      surveyRequirement != null ||
      maxPrice < defaultMaxPrice ||
      minRating > 0.0 ||
      withinRadiusOnly ||
      sortBy != ServiceSortOption.relevant;

  int get activeFilterCount {
    var count = 0;
    if (categoryIds.isNotEmpty) count += categoryIds.length;
    if (subcategoryIds.isNotEmpty) count += subcategoryIds.length;
    if (executionMode != null) count++;
    if (surveyRequirement != null) count++;
    if (maxPrice < defaultMaxPrice) count++;
    if (minRating > 0.0) count++;
    if (withinRadiusOnly) count++;
    if (sortBy != ServiceSortOption.relevant) count++;
    return count;
  }

  ServiceFilterCriteria copyWith({
    ServiceSortOption? sortBy,
    Set<String>? categoryIds,
    Set<String>? subcategoryIds,
    String? executionMode,
    bool clearExecutionMode = false,
    SurveyRequirement? surveyRequirement,
    bool clearSurveyRequirement = false,
    double? maxPrice,
    double? minRating,
    bool? withinRadiusOnly,
  }) {
    return ServiceFilterCriteria(
      sortBy: sortBy ?? this.sortBy,
      categoryIds: categoryIds ?? this.categoryIds,
      subcategoryIds: subcategoryIds ?? this.subcategoryIds,
      executionMode:
          clearExecutionMode ? null : (executionMode ?? this.executionMode),
      surveyRequirement: clearSurveyRequirement
          ? null
          : (surveyRequirement ?? this.surveyRequirement),
      maxPrice: maxPrice ?? this.maxPrice,
      minRating: minRating ?? this.minRating,
      withinRadiusOnly: withinRadiusOnly ?? this.withinRadiusOnly,
    );
  }

  /// Returns a copy with [categoryId] and its [childSubcategoryIds] removed.
  ServiceFilterCriteria withoutCategory(
    String categoryId,
    Iterable<String> childSubcategoryIds,
  ) {
    final nextCats = Set<String>.from(categoryIds)..remove(categoryId);
    final nextSubs = Set<String>.from(subcategoryIds)
      ..removeAll(childSubcategoryIds);
    return copyWith(categoryIds: nextCats, subcategoryIds: nextSubs);
  }
}

/// Sort options for [UnifiedSearchScreen].
enum SearchSortOption {
  recommended('Direkomendasikan'),
  priceAsc('Termurah'),
  priceDesc('Termahal'),
  ratingDesc('Rating Tertinggi');

  const SearchSortOption(this.label);
  final String label;
}

/// Immutable filter criteria for [UnifiedSearchScreen] (`CUST-09`).
class SearchFilterCriteria {
  const SearchFilterCriteria({
    this.domainId,
    this.executionMode,
    this.minRating = 0.0,
    this.priceRange = defaultPriceRange,
    this.sortBy = SearchSortOption.recommended,
  });

  static const double minPriceBound = 50000.0;
  static const double maxPriceBound = 3000000.0;
  static const RangeValues defaultPriceRange = RangeValues(
    minPriceBound,
    maxPriceBound,
  );
  static const SearchFilterCriteria empty = SearchFilterCriteria();

  final String? domainId;
  final String? executionMode;
  final double minRating;
  final RangeValues priceRange;
  final SearchSortOption sortBy;

  bool get hasCustomPriceRange =>
      priceRange.start > minPriceBound || priceRange.end < maxPriceBound;

  bool get hasActiveFilters =>
      domainId != null ||
      executionMode != null ||
      minRating > 0.0 ||
      hasCustomPriceRange ||
      sortBy != SearchSortOption.recommended;

  int get activeFilterCount {
    var count = 0;
    if (domainId != null) count++;
    if (executionMode != null) count++;
    if (minRating > 0.0) count++;
    if (hasCustomPriceRange) count++;
    if (sortBy != SearchSortOption.recommended) count++;
    return count;
  }

  SearchFilterCriteria copyWith({
    String? domainId,
    bool clearDomain = false,
    String? executionMode,
    bool clearExecutionMode = false,
    double? minRating,
    RangeValues? priceRange,
    SearchSortOption? sortBy,
  }) {
    return SearchFilterCriteria(
      domainId: clearDomain ? null : (domainId ?? this.domainId),
      executionMode:
          clearExecutionMode ? null : (executionMode ?? this.executionMode),
      minRating: minRating ?? this.minRating,
      priceRange: priceRange ?? this.priceRange,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Pure filtering and sorting logic for [UnifiedSearchScreen] (`CUST-09`).
class UnifiedSearchEngine {
  const UnifiedSearchEngine._();

  static List<ServiceItemModel> filterServices({
    required String query,
    required SearchFilterCriteria criteria,
    required double Function(double lat, double lng) distanceTo,
    List<ServiceItemModel>? sourceServices,
  }) {
    final q = query.trim().toLowerCase();
    final candidates = sourceServices != null
        ? (q.isEmpty
              ? sourceServices
              : sourceServices.where((s) {
                  return s.title.toLowerCase().contains(q) ||
                      s.description.toLowerCase().contains(q) ||
                      s.providerName.toLowerCase().contains(q) ||
                      s.domainId.toLowerCase().contains(q);
                }))
        : MockServices.search(query);
    final base = candidates.where((s) {
      if (criteria.domainId != null && s.domainId != criteria.domainId) {
        return false;
      }
      if (criteria.executionMode != null &&
          !s.supportsMode(criteria.executionMode!)) {
        return false;
      }
      if (criteria.minRating > 0 && s.rating < criteria.minRating) {
        return false;
      }
      if (criteria.hasCustomPriceRange &&
          (s.maxPrice < criteria.priceRange.start ||
              s.minPrice > criteria.priceRange.end)) {
        return false;
      }
      return true;
    }).toList();

    switch (criteria.sortBy) {
      case SearchSortOption.recommended:
        base.sort(
          (a, b) => distanceTo(a.latitude, a.longitude)
              .compareTo(distanceTo(b.latitude, b.longitude)),
        );
      case SearchSortOption.priceAsc:
        base.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case SearchSortOption.priceDesc:
        base.sort((a, b) => b.minPrice.compareTo(a.minPrice));
      case SearchSortOption.ratingDesc:
        base.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return base;
  }

  static List<ProductItemModel> filterProducts({
    required String query,
    required SearchFilterCriteria criteria,
    required double Function(double lat, double lng) distanceTo,
    List<ProductItemModel>? sourceProducts,
  }) {
    final q = query.trim().toLowerCase();
    final candidates = sourceProducts != null
        ? (q.isEmpty
              ? sourceProducts
              : sourceProducts.where((p) {
                  return p.title.toLowerCase().contains(q) ||
                      p.brandName.toLowerCase().contains(q) ||
                      p.merchantName.toLowerCase().contains(q) ||
                      p.description.toLowerCase().contains(q);
                }))
        : MockProducts.search(query);
    final base = candidates.where((p) {
      if (criteria.domainId != null && p.domainId != criteria.domainId) {
        return false;
      }
      if (criteria.minRating > 0 && p.rating < criteria.minRating) {
        return false;
      }
      if (criteria.hasCustomPriceRange &&
          (p.maxPrice < criteria.priceRange.start ||
              p.minPrice > criteria.priceRange.end)) {
        return false;
      }
      return true;
    }).toList();

    switch (criteria.sortBy) {
      case SearchSortOption.recommended:
        base.sort(
          (a, b) => distanceTo(a.latitude, a.longitude)
              .compareTo(distanceTo(b.latitude, b.longitude)),
        );
      case SearchSortOption.priceAsc:
        base.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case SearchSortOption.priceDesc:
        base.sort((a, b) => b.minPrice.compareTo(a.minPrice));
      case SearchSortOption.ratingDesc:
        base.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return base;
  }

  static List<ProviderStorefrontModel> filterProviders({
    required String query,
    required SearchFilterCriteria criteria,
    required double Function(double lat, double lng) distanceTo,
    List<ProviderStorefrontModel>? sourceProviders,
  }) {
    final q = query.trim().toLowerCase();
    final base = (sourceProviders ?? MockProvidersMerchants.providers).where((p) {
      if (q.isNotEmpty) {
        final match =
            p.name.toLowerCase().contains(q) ||
            p.city.toLowerCase().contains(q) ||
            p.specialties.any((s) => s.toLowerCase().contains(q));
        if (!match) return false;
      }
      if (criteria.domainId != null &&
          !p.domainIds.contains(criteria.domainId)) {
        return false;
      }
      if (criteria.minRating > 0 && p.rating < criteria.minRating) {
        return false;
      }
      return true;
    }).toList();

    if (criteria.sortBy == SearchSortOption.ratingDesc) {
      base.sort((a, b) => b.rating.compareTo(a.rating));
    } else {
      base.sort(
        (a, b) => distanceTo(a.latitude, a.longitude)
            .compareTo(distanceTo(b.latitude, b.longitude)),
      );
    }
    return base;
  }
}

/// Pure filtering and sorting logic for [ServicesCatalogScreen] (`CUST-04`).
class ServicesCatalogEngine {
  const ServicesCatalogEngine._();

  static List<ServiceItemModel> filterServices({
    required String query,
    required ServiceFilterCriteria criteria,
    required double Function(ServiceItemModel service) distanceTo,
    List<ServiceItemModel>? sourceServices,
    List<ServiceCategoryModel>? categories,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = (sourceServices ?? MockServices.all).where((service) {
      if (normalizedQuery.isNotEmpty) {
        final matchesText =
            service.title.toLowerCase().contains(normalizedQuery) ||
            service.description.toLowerCase().contains(normalizedQuery) ||
            service.providerName.toLowerCase().contains(normalizedQuery);
        if (!matchesText) return false;
      }
      if (criteria.categoryIds.isNotEmpty) {
        if (!criteria.categoryIds.contains(service.categoryId)) {
          return false;
        }
        final catSubIds = (categories != null
                ? categories
                      .where((c) => c.id == service.categoryId)
                      .expand((c) => c.subcategories)
                : MockCategoriesDomains.subcategoriesForCategory(
                    service.categoryId,
                  ))
            .map((s) => s.id)
            .toSet();
        final pickedForCat = criteria.subcategoryIds.intersection(catSubIds);
        if (pickedForCat.isNotEmpty &&
            !pickedForCat.contains(service.subcategoryId)) {
          return false;
        }
      } else if (criteria.subcategoryIds.isNotEmpty &&
          !criteria.subcategoryIds.contains(service.subcategoryId)) {
        return false;
      }
      if (criteria.executionMode != null &&
          !service.supportsMode(criteria.executionMode!)) {
        return false;
      }
      if (criteria.surveyRequirement != null &&
          service.surveyRequirement != criteria.surveyRequirement) {
        return false;
      }
      if (criteria.maxPrice < ServiceFilterCriteria.defaultMaxPrice &&
          service.minPrice > criteria.maxPrice) {
        return false;
      }
      if (criteria.minRating > 0 && service.rating < criteria.minRating) {
        return false;
      }
      if (criteria.withinRadiusOnly &&
          distanceTo(service) > AppConstants.maxCoverageRadiusKm) {
        return false;
      }
      return true;
    }).toList();

    switch (criteria.sortBy) {
      case ServiceSortOption.relevant:
        filtered.sort((a, b) => distanceTo(a).compareTo(distanceTo(b)));
      case ServiceSortOption.priceAsc:
        filtered.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case ServiceSortOption.priceDesc:
        filtered.sort((a, b) => b.minPrice.compareTo(a.minPrice));
      case ServiceSortOption.ratingDesc:
        filtered.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return filtered;
  }
}
