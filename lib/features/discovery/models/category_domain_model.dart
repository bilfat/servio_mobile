/// Top-level Servio service domain displayed in the Super-Home 2x4 grid.
class BigDomainModel {
  const BigDomainModel({
    required this.id,
    required this.name,
    required this.shortLabel,
    required this.tagline,
    required this.iconKey,
  });

  /// Canonical domain identifier (`repair|home|cleaning|maintenance|environment|automotive`).
  final String id;
  final String name;
  final String shortLabel;
  final String tagline;
  final String iconKey;
}

/// Leaf subcategory node under a [ServiceCategoryModel].
class ServiceSubcategoryModel {
  const ServiceSubcategoryModel({
    required this.id,
    required this.categoryId,
    required this.name,
    this.description = '',
    this.iconKey = 'tag',
  });

  final String id;
  final String categoryId;
  final String name;
  final String description;
  final String iconKey;
}

/// Service or product catalog category grouped under a [BigDomainModel].
class ServiceCategoryModel {
  const ServiceCategoryModel({
    required this.id,
    required this.domainId,
    required this.name,
    required this.description,
    required this.iconKey,
    this.masterCode = 'JASA',
    this.badgeLabel,
    this.subcategories = const [],
  });

  final String id;
  final String domainId;
  final String name;
  final String description;
  final String iconKey;

  /// Catalog master scope: `JASA` or `PRODUK`.
  final String masterCode;
  final String? badgeLabel;
  final List<ServiceSubcategoryModel> subcategories;
}
