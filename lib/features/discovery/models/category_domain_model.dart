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

/// Canonical 6 top-level service/product domain ontology used across SERVIO discovery tabs.
class ServioBigDomains {
  const ServioBigDomains._();

  static const List<BigDomainModel> all = [
    BigDomainModel(
      id: 'repair',
      name: 'Repair & Teknis',
      shortLabel: 'Repair',
      tagline: 'AC, kulkas, mesin cuci & kelistrikan rumah',
      iconKey: 'wrench',
    ),
    BigDomainModel(
      id: 'home',
      name: 'Rumah & Bangunan',
      shortLabel: 'Rumah',
      tagline: 'Plumbing, pipa bocor, cat & perbaikan atap',
      iconKey: 'houseLine',
    ),
    BigDomainModel(
      id: 'cleaning',
      name: 'Cleaning & Sanitasi',
      shortLabel: 'Cleaning',
      tagline: 'Deep cleaning rumah, cuci sofa & kasur anti tungau',
      iconKey: 'broom',
    ),
    BigDomainModel(
      id: 'maintenance',
      name: 'Maintenance',
      shortLabel: 'Perawatan',
      tagline: 'Paket servis rutin, kuras toren & filter air',
      iconKey: 'gearSix',
    ),
    BigDomainModel(
      id: 'environment',
      name: 'Lingkungan & Hama',
      shortLabel: 'Lingkungan',
      tagline: 'Anti rayap, pembasmi hama & sterilisasi ruangan',
      iconKey: 'treeEvergreen',
    ),
    BigDomainModel(
      id: 'automotive',
      name: 'Otomotif',
      shortLabel: 'Otomotif',
      tagline: 'Tune up mobil, ganti oli, aki & ban darurat',
      iconKey: 'car',
    ),
  ];

  static BigDomainModel? findById(String id) {
    final normalized = id.trim().toLowerCase();
    for (final domain in all) {
      if (domain.id == normalized) return domain;
    }
    return null;
  }
}
