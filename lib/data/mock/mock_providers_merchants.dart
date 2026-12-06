import 'package:servio_mobile/data/mock/mock_reviews_seed.dart';
import 'package:servio_mobile/features/discovery/models/review_model.dart';
import 'package:servio_mobile/features/discovery/models/storefront_model.dart';

/// Mock repository of verified Servio providers, merchants, and reviews.
class MockProvidersMerchants {
  const MockProvidersMerchants._();

  static const List<ProviderStorefrontModel> providers = [
    ProviderStorefrontModel(
      id: 'prv-sejuk-jaya',
      name: 'Sejuk Jaya Teknik',
      avatarInitials: 'SJ',
      cityCode: 'JKT-SELATAN',
      city: 'Jakarta Selatan',
      address: 'Jl. Kemang Selatan VIII No. 14, Jakarta Selatan',
      operatingHours: '08:00 - 20:00 WIB',
      rating: 4.9,
      reviewCount: 186,
      completedJobs: 420,
      workRadiusKm: 35.0,
      latitude: -6.2560,
      longitude: 106.8095,
      specialties: ['Cuci AC', 'Freon R32', 'AC Inverter'],
      phoneDisplay: '+62 816-3344-556',
      description: 'Mitra spesialis tata udara & pendingin bersertifikat K3 sejak 2019.',
      domainIds: ['repair', 'maintenance'],
    ),
    ProviderStorefrontModel(
      id: 'prv-kilat-listrik',
      name: 'Kilat Listrik & Elektronik',
      avatarInitials: 'KL',
      cityCode: 'JKT-BARAT',
      city: 'Jakarta Barat',
      address: 'Jl. Tanjung Duren Raya No. 72, Jakarta Barat',
      operatingHours: '08:00 - 21:00 WIB',
      rating: 4.8,
      reviewCount: 142,
      completedJobs: 315,
      workRadiusKm: 30.0,
      latitude: -6.1710,
      longitude: 106.7620,
      specialties: ['Panel MCB', 'Kulkas Inverter', 'Mesin Cuci'],
      phoneDisplay: '+62 812-7788-9900',
      description: 'Teknisi bersertifikat PUIL untuk instalasi listrik aman & modul elektronik.',
      domainIds: ['repair'],
    ),
    ProviderStorefrontModel(
      id: 'prv-karya-pipa',
      name: 'Karya Pipa & Bangunan',
      avatarInitials: 'KP',
      cityCode: 'JKT-PUSAT',
      city: 'Jakarta Pusat',
      address: 'Jl. Bendungan Hilir Raya No. 31, Jakarta Pusat',
      operatingHours: '08:00 - 18:00 WIB',
      rating: 4.8,
      reviewCount: 118,
      completedJobs: 268,
      workRadiusKm: 35.0,
      latitude: -6.1912,
      longitude: 106.8325,
      specialties: ['Deteksi Pipa Bocor', 'Kuras Toren', 'Cat Interior'],
      phoneDisplay: '+62 813-4455-6677',
      description: 'Ahli perpipaan tanpa bobok berlebih, sanitasi tandon, dan finishing bangunan.',
      domainIds: ['home', 'maintenance'],
    ),
    ProviderStorefrontModel(
      id: 'prv-bersih-prima',
      name: 'Bersih Prima Sanitasi',
      avatarInitials: 'BP',
      cityCode: 'TANGSEL',
      city: 'Tangerang Selatan',
      address: 'Jl. Rawa Buntu Raya No. 88, Serpong, Tangerang Selatan',
      operatingHours: '07:30 - 19:00 WIB',
      rating: 4.9,
      reviewCount: 214,
      completedJobs: 512,
      workRadiusKm: 40.0,
      latitude: -6.2830,
      longitude: 106.7230,
      specialties: ['Deep Cleaning', 'Vakum Tungau', 'Cuci Sofa'],
      phoneDisplay: '+62 815-9900-1122',
      description: 'Layanan kebersihan menyeluruh menggunakan cairan ramah anak & hewan peliharaan.',
      domainIds: ['cleaning'],
    ),
    ProviderStorefrontModel(
      id: 'prv-eco-guard',
      name: 'EcoGuard Pest & Care',
      avatarInitials: 'EG',
      cityCode: 'DEPOK',
      city: 'Depok',
      address: 'Jl. Margonda Raya No. 205, Beji, Depok',
      operatingHours: '08:00 - 18:00 WIB',
      rating: 4.7,
      reviewCount: 89,
      completedJobs: 194,
      workRadiusKm: 45.0,
      latitude: -6.3950,
      longitude: 106.7980,
      specialties: ['Anti Rayap', 'Pest Control', 'Sterilisasi'],
      phoneDisplay: '+62 817-2233-4455',
      description: 'Pengendalian hama terpadu bersertifikat Kemenkes dengan garansi 90 hari.',
      domainIds: ['environment'],
    ),
    ProviderStorefrontModel(
      id: 'prv-oto-mobile',
      name: 'OtoCare Express Garage',
      avatarInitials: 'OC',
      cityCode: 'JKT-SELATAN',
      city: 'Jakarta Selatan',
      address: 'Jl. Fatmawati Raya No. 54, Cilandak, Jakarta Selatan',
      operatingHours: '07:00 - 21:00 WIB',
      rating: 4.8,
      reviewCount: 163,
      completedJobs: 389,
      workRadiusKm: 30.0,
      latitude: -6.2690,
      longitude: 106.8170,
      specialties: ['Tune Up Home Service', 'Ban Darurat', 'Ganti Oli'],
      phoneDisplay: '+62 811-5566-7788',
      description: 'Mekanik mobil panggilan & bengkel resmi untuk perawatan berkala tanpa antre.',
      domainIds: ['automotive'],
    ),
    ProviderStorefrontModel(
      id: 'prv-bandung-raya',
      name: 'Parahyangan Teknik',
      avatarInitials: 'PT',
      cityCode: 'BANDUNG',
      city: 'Bandung',
      address: 'Jl. Ir. H. Juanda No. 112, Coblong, Bandung',
      operatingHours: '08:00 - 18:00 WIB',
      rating: 4.8,
      reviewCount: 74,
      completedJobs: 165,
      workRadiusKm: 25.0,
      latitude: -6.9175,
      longitude: 107.6191,
      specialties: ['Servis AC Bandung', 'Instalasi Unit'],
      phoneDisplay: '+62 812-2100-3344',
      description: 'Mitra teknisi resmi Servio untuk wilayah Kota Bandung & sekitarnya.',
      domainIds: ['repair'],
    ),
  ];

  static const List<MerchantStorefrontModel> merchants = [
    MerchantStorefrontModel(
      id: 'mrc-sentra-hvac',
      name: 'Sentra Sparepart HVAC',
      avatarInitials: 'SH',
      cityCode: 'JKT-SELATAN',
      city: 'Jakarta Selatan',
      address: 'Jl. Radio Dalam No. 29, Kebayoran Baru, Jakarta Selatan',
      operatingHours: '08:30 - 18:00 WIB',
      rating: 4.9,
      reviewCount: 96,
      soldCount: 640,
      maxDeliveryRadiusKm: 40.0,
      latitude: -6.2590,
      longitude: 106.8140,
      brandSpecialties: ['Daikin', 'Chemours', 'Sharp'],
      phoneDisplay: '+62 812-8899-7711',
      description: 'Distributor resmi freon R32, filter AC HEPA, dan suku cadang pendingin.',
    ),
    MerchantStorefrontModel(
      id: 'mrc-elektro-part',
      name: 'ElektroPart Nusantara',
      avatarInitials: 'EN',
      cityCode: 'JKT-BARAT',
      city: 'Jakarta Barat',
      address: 'Jl. Kemanggisan Raya No. 64, Palmerah, Jakarta Barat',
      operatingHours: '09:00 - 18:30 WIB',
      rating: 4.8,
      reviewCount: 82,
      soldCount: 410,
      maxDeliveryRadiusKm: 35.0,
      latitude: -6.1695,
      longitude: 106.7650,
      brandSpecialties: ['Schneider Electric', 'LG', 'Samsung'],
      phoneDisplay: '+62 813-9001-2233',
      description: 'Suku cadang modul PCB kulkas, mesin cuci, dan proteksi MCB standar SNI.',
    ),
    MerchantStorefrontModel(
      id: 'mrc-oto-nusantara',
      name: 'OtoPart & Pelumas Resmi',
      avatarInitials: 'OP',
      cityCode: 'JKT-TIMUR',
      city: 'Jakarta Timur',
      address: 'Jl. Pahlawan Revolusi No. 41, Duren Sawit, Jakarta Timur',
      operatingHours: '08:00 - 19:00 WIB',
      rating: 4.8,
      reviewCount: 112,
      soldCount: 530,
      maxDeliveryRadiusKm: 50.0,
      latitude: -6.2245,
      longitude: 106.8980,
      brandSpecialties: ['Shell Helix', 'Baseus Auto', 'GS Astra'],
      phoneDisplay: '+62 811-7766-5544',
      description: 'Pelumas synthetic bergaransi keaslian & perlengkapan darurat kendaraan.',
    ),
    MerchantStorefrontModel(
      id: 'mrc-bandung-sanitasi',
      name: 'Bandung Home & Pipe Supply',
      avatarInitials: 'BH',
      cityCode: 'BANDUNG',
      city: 'Bandung',
      address: 'Jl. Dipatiukur No. 48, Coblong, Bandung',
      operatingHours: '08:30 - 17:30 WIB',
      rating: 4.7,
      reviewCount: 45,
      soldCount: 215,
      maxDeliveryRadiusKm: 30.0,
      latitude: -6.9175,
      longitude: 107.6191,
      brandSpecialties: ['Rucika', 'Onda', 'Wavin'],
      phoneDisplay: '+62 815-6677-8899',
      description: 'Perlengkapan plumbing, kran kuningan, dan kit perbaikan pipa wilayah Bandung.',
    ),
    MerchantStorefrontModel(
      id: 'mrc-surabaya-parts',
      name: 'Surabaya Teknik Grosir',
      avatarInitials: 'ST',
      cityCode: 'SURABAYA',
      city: 'Surabaya',
      address: 'Jl. Gubeng Kertajaya No. 102, Gubeng, Surabaya',
      operatingHours: '08:00 - 17:00 WIB',
      rating: 4.9,
      reviewCount: 64,
      soldCount: 290,
      maxDeliveryRadiusKm: 30.0,
      latitude: -7.2575,
      longitude: 112.7521,
      brandSpecialties: ['Daikin', 'Panasonic', 'LG'],
      phoneDisplay: '+62 812-3322-1100',
      description: 'Pusat suku cadang kompresor inverter & HVAC wilayah Jawa Timur.',
    ),
  ];

  static ProviderStorefrontModel? findProviderById(String id) {
    for (final provider in providers) {
      if (provider.id == id) return provider;
    }
    return null;
  }

  static MerchantStorefrontModel? findMerchantById(String id) {
    for (final merchant in merchants) {
      if (merchant.id == id) return merchant;
    }
    return null;
  }

  static List<ReviewItemModel> reviewsForService(String serviceId) {
    return MockReviewsSeed.all
        .where((r) => r.targetId == serviceId)
        .toList(growable: false);
  }

  static List<ReviewItemModel> reviewsForProduct(String productId) {
    return MockReviewsSeed.all
        .where((r) => r.targetId == productId)
        .toList(growable: false);
  }

  static List<ReviewItemModel> reviewsForBusiness(String businessId) {
    return MockReviewsSeed.all
        .where((r) => r.businessId == businessId)
        .toList(growable: false);
  }

  static RatingDistributionSummary ratingSummaryForService(String serviceId) =>
      RatingDistributionSummary.fromReviews(reviewsForService(serviceId));

  static RatingDistributionSummary ratingSummaryForProduct(String productId) =>
      RatingDistributionSummary.fromReviews(reviewsForProduct(productId));

  static RatingDistributionSummary ratingSummaryForBusiness(String businessId) =>
      RatingDistributionSummary.fromReviews(reviewsForBusiness(businessId));
}
