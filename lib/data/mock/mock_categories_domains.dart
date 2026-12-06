import 'package:servio_mobile/features/discovery/models/category_domain_model.dart';

/// Mock catalog taxonomy for all 6 Servio big domains, categories, and subcategories.
class MockCategoriesDomains {
  const MockCategoriesDomains._();

  static const List<BigDomainModel> bigDomains = [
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

  static const List<ServiceCategoryModel> serviceCategories = [
    ServiceCategoryModel(
      id: 'cat-rep-ac',
      domainId: 'repair',
      name: 'Servis & Instalasi AC',
      description: 'Cuci AC rutin, tambah freon R32/R410A, dan perbaikan bocor.',
      iconKey: 'fan',
      badgeLabel: 'Paling Populer',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-ac-cuci',
          categoryId: 'cat-rep-ac',
          name: 'Cuci AC Split & Inverter',
          iconKey: 'fan',
        ),
        ServiceSubcategoryModel(
          id: 'sub-ac-isi-freon',
          categoryId: 'cat-rep-ac',
          name: 'Isi Freon & Perbaikan Bocor',
          iconKey: 'thermometerCold',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-rep-elektronik',
      domainId: 'repair',
      name: 'Elektronik Rumah Tangga',
      description: 'Diagnosa modul PCB, kompresor kulkas, dan mesin cuci.',
      iconKey: 'snowflake',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-kulkas',
          categoryId: 'cat-rep-elektronik',
          name: 'Servis Kulkas & Freezer',
          iconKey: 'snowflake',
        ),
        ServiceSubcategoryModel(
          id: 'sub-mesin-cuci',
          categoryId: 'cat-rep-elektronik',
          name: 'Servis Mesin Cuci',
          iconKey: 'washingMachine',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-rep-listrik',
      domainId: 'repair',
      name: 'Kelistrikan & Panel',
      description: 'Penanganan MCB turun, korsleting, dan instalasi titik baru.',
      iconKey: 'lightning',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-mcb',
          categoryId: 'cat-rep-listrik',
          name: 'Perbaikan MCB & Korsleting',
          iconKey: 'lightning',
        ),
        ServiceSubcategoryModel(
          id: 'sub-instalasi-titik',
          categoryId: 'cat-rep-listrik',
          name: 'Tambah Stopkontak & Lampu',
          iconKey: 'plug',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-home-plumbing',
      domainId: 'home',
      name: 'Plumbing & Pipa Air',
      description: 'Deteksi pipa bocor, pompa air, dan saluran mampet.',
      iconKey: 'drop',
      badgeLabel: 'Paling Populer',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-pipa-bocor',
          categoryId: 'cat-home-plumbing',
          name: 'Deteksi & Perbaikan Pipa Bocor',
          iconKey: 'drop',
        ),
        ServiceSubcategoryModel(
          id: 'sub-saluran-mampet',
          categoryId: 'cat-home-plumbing',
          name: 'Atasi Saluran Mampet',
          iconKey: 'pipe',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-home-cat',
      domainId: 'home',
      name: 'Cat & Renovasi Ringan',
      description: 'Pengecatan interior, pelapis anti bocor, dan atap rembes.',
      iconKey: 'paintRoller',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-cat-interior',
          categoryId: 'cat-home-cat',
          name: 'Cat Dinding & Anti Lembab',
          iconKey: 'paintRoller',
        ),
        ServiceSubcategoryModel(
          id: 'sub-bocor-atap',
          categoryId: 'cat-home-cat',
          name: 'Perbaikan Rembes & Atap',
          iconKey: 'houseLine',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-clean-rumah',
      domainId: 'cleaning',
      name: 'Cleaning Rumah & Kantor',
      description: 'Pembersihan menyeluruh harian maupun pasca renovasi.',
      iconKey: 'broom',
      badgeLabel: 'Diskon Promo',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-deep-clean',
          categoryId: 'cat-clean-rumah',
          name: 'Deep Cleaning Menyeluruh',
          iconKey: 'broom',
        ),
        ServiceSubcategoryModel(
          id: 'sub-pasca-renov',
          categoryId: 'cat-clean-rumah',
          name: 'Pembersihan Pasca Renovasi',
          iconKey: 'sparkle',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-clean-furnitur',
      domainId: 'cleaning',
      name: 'Cuci Sofa, Kasur & Karpet',
      description: 'Ekstraksi tungau, noda membandel, dan pengeringan cepat.',
      iconKey: 'armchair',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-cuci-sofa',
          categoryId: 'cat-clean-furnitur',
          name: 'Cuci Vakum Sofa & Kasur',
          iconKey: 'armchair',
        ),
        ServiceSubcategoryModel(
          id: 'sub-cuci-karpet',
          categoryId: 'cat-clean-furnitur',
          name: 'Cuci Karpet & Gorden',
          iconKey: 'sparkle',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-maint-berkala',
      domainId: 'maintenance',
      name: 'Kontrak Perawatan Berkala',
      description: 'Jadwal servis rutin AC, toren air, dan utilitas hunian.',
      iconKey: 'gearSix',
      badgeLabel: 'Paket Rutin',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-paket-ac',
          categoryId: 'cat-maint-berkala',
          name: 'Paket Rawat AC Tahunan',
          iconKey: 'fan',
        ),
        ServiceSubcategoryModel(
          id: 'sub-kuras-toren',
          categoryId: 'cat-maint-berkala',
          name: 'Kuras Toren & Filter Air',
          iconKey: 'drop',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-env-hama',
      domainId: 'environment',
      name: 'Pengendalian Hama & Lingkungan',
      description: 'Pembasmian rayap, serangga, dan sterilisasi aman keluarga.',
      iconKey: 'treeEvergreen',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-anti-rayap',
          categoryId: 'cat-env-hama',
          name: 'Anti Rayap & Pest Control',
          iconKey: 'bug',
        ),
        ServiceSubcategoryModel(
          id: 'sub-fogging-steril',
          categoryId: 'cat-env-hama',
          name: 'Disinfeksi & Sterilisasi Ruang',
          iconKey: 'shieldCheck',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-auto-servis',
      domainId: 'automotive',
      name: 'Servis Mesin & Darurat Mobil',
      description: 'Tune up berkala di rumah/bengkel dan layanan ban darurat.',
      iconKey: 'car',
      badgeLabel: 'Paling Populer',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-tuneup',
          categoryId: 'cat-auto-servis',
          name: 'Tune Up & Ganti Oli',
          iconKey: 'car',
        ),
        ServiceSubcategoryModel(
          id: 'sub-ban-darurat',
          categoryId: 'cat-auto-servis',
          name: 'Layanan Ban & Aki Darurat',
          iconKey: 'wrench',
        ),
      ],
    ),
  ];

  static const List<ServiceCategoryModel> productCategories = [
    ServiceCategoryModel(
      id: 'cat-prod-ac',
      domainId: 'repair',
      masterCode: 'PRODUK',
      name: 'Suku Cadang AC & Pendingin',
      description: 'Freon R32 resmi, filter antibakteri, dan kompresor inverter.',
      iconKey: 'fan',
      badgeLabel: 'Paling Populer',
      subcategories: [
        ServiceSubcategoryModel(
          id: 'sub-prod-freon',
          categoryId: 'cat-prod-ac',
          name: 'Refrigeran & Freon',
          iconKey: 'thermometerCold',
        ),
        ServiceSubcategoryModel(
          id: 'sub-prod-filter-ac',
          categoryId: 'cat-prod-ac',
          name: 'Filter & Komponen AC',
          iconKey: 'fan',
        ),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-prod-elektronik',
      domainId: 'repair',
      masterCode: 'PRODUK',
      name: 'Komponen Elektronik & Listrik',
      description: 'Modul PCB digital kulkas, MCB Schneider, dan sensor termostat.',
      iconKey: 'lightning',
      subcategories: [
        ServiceSubcategoryModel(id: 'sub-prod-pcb', categoryId: 'cat-prod-elektronik', name: 'Modul PCB & Sensor', iconKey: 'cpu'),
        ServiceSubcategoryModel(id: 'sub-prod-mcb', categoryId: 'cat-prod-elektronik', name: 'MCB & Proteksi Daya', iconKey: 'lightning'),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-prod-plumb',
      domainId: 'home',
      masterCode: 'PRODUK',
      name: 'Sparepart Plumbing & Air',
      description: 'Seal anti bocor, kran kuningan, dan konektor pipa tekanan tinggi.',
      iconKey: 'drop',
      subcategories: [
        ServiceSubcategoryModel(id: 'sub-prod-pipa', categoryId: 'cat-prod-plumb', name: 'Seal, Kran & Pipa', iconKey: 'drop'),
      ],
    ),
    ServiceCategoryModel(
      id: 'cat-prod-auto',
      domainId: 'automotive',
      masterCode: 'PRODUK',
      name: 'Oli, Aki & Suku Cadang Mobil',
      description: 'Pelumas synthetic resmi, pompa ban digital, dan aki MF.',
      iconKey: 'car',
      subcategories: [
        ServiceSubcategoryModel(id: 'sub-prod-oli', categoryId: 'cat-prod-auto', name: 'Pelumas & Oli Mesin', iconKey: 'drop'),
        ServiceSubcategoryModel(id: 'sub-prod-ban-aki', categoryId: 'cat-prod-auto', name: 'Kompresor Ban & Aki', iconKey: 'car'),
      ],
    ),
  ];

  static List<ServiceCategoryModel> get allCategories =>
      <ServiceCategoryModel>[...serviceCategories, ...productCategories];

  static List<ServiceCategoryModel> categoriesForMaster(String masterCode) {
    final normalized = masterCode.trim().toUpperCase();
    return allCategories
        .where((c) => c.masterCode == normalized)
        .toList(growable: false);
  }

  static List<ServiceCategoryModel> categoriesForDomain(String domainId) {
    return serviceCategories
        .where((c) => c.domainId == domainId)
        .toList(growable: false);
  }

  static List<ServiceSubcategoryModel> subcategoriesForCategory(
    String categoryId,
  ) {
    final category = findById(categoryId);
    return category?.subcategories ?? const [];
  }

  static BigDomainModel? findDomainById(String id) {
    for (final domain in bigDomains) {
      if (domain.id == id) return domain;
    }
    return null;
  }

  static ServiceCategoryModel? findById(String id) {
    for (final category in allCategories) {
      if (category.id == id) return category;
    }
    return null;
  }

  static ServiceSubcategoryModel? findSubcategoryById(String id) {
    for (final category in allCategories) {
      for (final sub in category.subcategories) {
        if (sub.id == id) return sub;
      }
    }
    return null;
  }
}
