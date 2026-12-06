import 'package:servio_mobile/data/mock/mock_products_extra.dart';
import 'package:servio_mobile/features/discovery/models/product_model.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';

/// Mock repository of Servio spareparts & equipment with variant media & compatibilities.
class MockProducts {
  const MockProducts._();

  static const List<ProductItemModel> _coreItems = [
    ProductItemModel(
      id: 'prd-freon-r32',
      title: 'Freon R32 Eco Refrigerant Murni 99.9%',
      brandName: 'Chemours',
      categoryId: 'cat-prod-ac',
      subcategoryId: 'sub-prod-freon',
      merchantId: 'mrc-sentra-hvac',
      merchantName: 'Sentra Sparepart HVAC',
      merchantCity: 'Jakarta Selatan',
      description:
          'Refrigeran R32 ramah lingkungan dengan kemurnian tinggi untuk AC Split & Inverter terbaru.',
      specs: {
        'Kemurnian': '99.9% R32 Grade A',
        'Tekanan Kerja': '130 - 150 PSI',
        'Sertifikasi': 'SNI & Ramah Ozon',
      },
      variants: [
        ProductVariantModel(
          id: 'var-r32-800g',
          name: 'Kaleng 800g',
          price: 135000,
          stock: 16,
          sku: 'CHM-R32-800',
          imageIndex: 1,
          compatibilities: ['AC Split R32 0.5 PK - 2 PK', 'Daikin / Sharp / Panasonic'],
        ),
        ProductVariantModel(
          id: 'var-r32-3kg',
          name: 'Tabung Mini 3 Kg',
          price: 420000,
          stock: 5,
          sku: 'CHM-R32-3KG',
          imageIndex: 2,
          compatibilities: ['AC Inverter Multi-Split R32', 'Teknisi Lapangan'],
        ),
      ],
      media: [
        ProductMediaItem(
          urlOrKey: 'freon_r32_main',
          type: ProductMediaType.general,
          caption: 'Foto Produk: Freon R32 Eco Refrigerant',
        ),
        ProductMediaItem(
          urlOrKey: 'freon_r32_800g',
          type: ProductMediaType.variant,
          variantId: 'var-r32-800g',
          caption: 'Foto Varian: Kaleng 800g',
        ),
        ProductMediaItem(
          urlOrKey: 'freon_r32_3kg',
          type: ProductMediaType.variant,
          variantId: 'var-r32-3kg',
          caption: 'Foto Varian: Tabung Mini 3 Kg',
        ),
      ],
      warrantyDays: 30,
      warrantySummary: 'Garansi segel keaslian & retur jika katup kaleng bocor.',
      rating: 4.9,
      reviewCount: 96,
      soldCount: 640,
      maxDeliveryRadiusKm: 40.0,
      latitude: -6.2590,
      longitude: 106.8140,
      domainId: 'repair',
      imageIconKey: 'thermometerCold',
      isFeatured: true,
    ),
    ProductItemModel(
      id: 'prd-filter-ac',
      title: 'Filter AC Anti-Bakteri & Karbon Aktif HEPA',
      brandName: 'Sharp',
      categoryId: 'cat-prod-ac',
      subcategoryId: 'sub-prod-filter-ac',
      merchantId: 'mrc-sentra-hvac',
      merchantName: 'Sentra Sparepart HVAC',
      merchantCity: 'Jakarta Selatan',
      description:
          'Saringan udara evaporator anti bakteri dan debu mikro PM2.5 agar hembusan AC tetap bersih dan sehat.',
      specs: {
        'Material': 'Serat Karbon + Silver Ion',
        'Ketebalan': '3.5 mm',
        'Umur Pakai': '6 Bulan',
      },
      variants: [
        ProductVariantModel(
          id: 'var-flt-std',
          name: 'Ukuran Standar (0.5 - 1 PK)',
          price: 75000,
          stock: 24,
          sku: 'SHP-FLT-1PK',
          imageIndex: 1,
          compatibilities: ['AC Split 0.5 - 1 PK Daikin / Sharp / LG'],
        ),
        ProductVariantModel(
          id: 'var-flt-lrg',
          name: 'Ukuran Besar (1.5 - 2 PK)',
          price: 98000,
          stock: 0,
          sku: 'SHP-FLT-2PK',
          imageIndex: 2,
          compatibilities: ['AC Split 1.5 - 2 PK Daikin / Panasonic'],
        ),
      ],
      media: [
        ProductMediaItem(
          urlOrKey: 'filter_ac_main',
          type: ProductMediaType.general,
          caption: 'Foto Produk: Filter AC Anti-Bakteri',
        ),
        ProductMediaItem(
          urlOrKey: 'filter_ac_std',
          type: ProductMediaType.variant,
          variantId: 'var-flt-std',
          caption: 'Foto Varian: Ukuran Standar (0.5 - 1 PK)',
        ),
        ProductMediaItem(
          urlOrKey: 'filter_ac_lrg',
          type: ProductMediaType.variant,
          variantId: 'var-flt-lrg',
          caption: 'Foto Varian: Ukuran Besar (1.5 - 2 PK)',
        ),
      ],
      warrantyDays: 14,
      warrantySummary: 'Garansi tukar ukuran gratis dalam 14 hari (segel utuh).',
      rating: 4.8,
      reviewCount: 58,
      soldCount: 320,
      maxDeliveryRadiusKm: 40.0,
      latitude: -6.2590,
      longitude: 106.8140,
      domainId: 'repair',
      imageIconKey: 'fan',
      isFeatured: true,
    ),
    ProductItemModel(
      id: 'prd-pcb-kulkas',
      title: 'Modul PCB Digital Kulkas 2 Pintu Inverter',
      brandName: 'LG',
      categoryId: 'cat-prod-elektronik',
      subcategoryId: 'sub-prod-pcb',
      merchantId: 'mrc-elektro-part',
      merchantName: 'ElektroPart Nusantara',
      merchantCity: 'Jakarta Barat',
      description:
          'Mainboard kontrol inverter original lengkap dengan soket sensor thermistor dan proteksi lonjakan daya.',
      specs: {
        'Tegangan Input': '220V AC / 50Hz',
        'Konektor': 'Plug & Play 6-Pin',
        'Kondisi': 'Baru Original OEM',
      },
      variants: [
        ProductVariantModel(
          id: 'var-pcb-lg',
          name: 'Seri GN-B200 / B215',
          price: 365000,
          stock: 6,
          sku: 'LGE-PCB-215',
          imageIndex: 1,
          compatibilities: ['LG GN-B200SQBB', 'LG GN-B215SQMT'],
        ),
        ProductVariantModel(
          id: 'var-pcb-uni',
          name: 'Seri Inverter Universal',
          price: 295000,
          stock: 3,
          sku: 'UNI-PCB-INV',
          imageIndex: 2,
          compatibilities: ['Kulkas 2 Pintu Inverter 180L - 250L'],
        ),
      ],
      media: [
        ProductMediaItem(
          urlOrKey: 'pcb_kulkas_main',
          type: ProductMediaType.general,
          caption: 'Foto Produk: Modul PCB Digital Kulkas',
        ),
        ProductMediaItem(
          urlOrKey: 'pcb_kulkas_lg',
          type: ProductMediaType.variant,
          variantId: 'var-pcb-lg',
          caption: 'Foto Varian: Seri GN-B200 / B215',
        ),
        ProductMediaItem(
          urlOrKey: 'pcb_kulkas_uni',
          type: ProductMediaType.variant,
          variantId: 'var-pcb-uni',
          caption: 'Foto Varian: Seri Inverter Universal',
        ),
      ],
      warrantyDays: 30,
      warrantySummary: 'Garansi fungsi modul 30 hari dengan video unboxing.',
      rating: 4.8,
      reviewCount: 41,
      soldCount: 185,
      maxDeliveryRadiusKm: 35.0,
      latitude: -6.1695,
      longitude: 106.7650,
      domainId: 'repair',
      imageIconKey: 'cpu',
    ),
    ProductItemModel(
      id: 'prd-mcb-schneider',
      title: 'MCB Proteksi Listrik 1 Phase Domae SNI',
      brandName: 'Schneider Electric',
      categoryId: 'cat-prod-elektronik',
      subcategoryId: 'sub-prod-mcb',
      merchantId: 'mrc-elektro-part',
      merchantName: 'ElektroPart Nusantara',
      merchantCity: 'Jakarta Barat',
      description:
          'Pemutus sirkuit mini berstandar SNI untuk melindungi instalasi rumah dari hubung singkat dan beban berlebih.',
      specs: {
        'Kapasitas Putus': '4.5 kA',
        'Kurva Trip': 'C-Curve',
        'Sertifikasi': 'SNI & IEC 60898',
      },
      variants: [
        ProductVariantModel(
          id: 'var-mcb-10a',
          name: '10A (2.200W)',
          price: 68000,
          stock: 34,
          sku: 'SCH-MCB-10A',
          imageIndex: 1,
          compatibilities: ['Jalur Lampu & Stopkontak Kamar', 'AC 0.5 - 1 PK'],
        ),
        ProductVariantModel(
          id: 'var-mcb-16a',
          name: '16A (3.500W)',
          price: 78000,
          stock: 19,
          sku: 'SCH-MCB-16A',
          imageIndex: 2,
          compatibilities: ['Jalur Dapur, Pompa Air & Water Heater'],
        ),
      ],
      media: [
        ProductMediaItem(
          urlOrKey: 'mcb_main',
          type: ProductMediaType.general,
          caption: 'Foto Produk: MCB Proteksi Listrik Schneider',
        ),
        ProductMediaItem(
          urlOrKey: 'mcb_10a',
          type: ProductMediaType.variant,
          variantId: 'var-mcb-10a',
          caption: 'Foto Varian: 10A (2.200W)',
        ),
        ProductMediaItem(
          urlOrKey: 'mcb_16a',
          type: ProductMediaType.variant,
          variantId: 'var-mcb-16a',
          caption: 'Foto Varian: 16A (3.500W)',
        ),
      ],
      warrantyDays: 60,
      warrantySummary: 'Garansi original Schneider & ganti baru jika gagal trip.',
      rating: 4.9,
      reviewCount: 77,
      soldCount: 410,
      maxDeliveryRadiusKm: 35.0,
      latitude: -6.1695,
      longitude: 106.7650,
      domainId: 'repair',
      imageIconKey: 'lightning',
    ),
  ];

  static List<ProductItemModel> get all =>
      <ProductItemModel>[..._coreItems, ...MockProductsExtra.items];

  static ProductItemModel? findById(String id) {
    for (final product in all) {
      if (product.id == id) return product;
    }
    return null;
  }

  static List<ProductItemModel> byMerchant(String merchantId) {
    return all
        .where((p) => p.merchantId == merchantId)
        .toList(growable: false);
  }

  static List<ProductItemModel> byCategory(
    String categoryId, {
    String? subcategoryId,
  }) {
    return all.where((p) {
      if (p.categoryId != categoryId) return false;
      if (subcategoryId != null && p.subcategoryId != subcategoryId) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  static List<ProductItemModel> relatedToService(ServiceItemModel service) {
    final matches = all
        .where((p) => p.domainId == service.domainId)
        .toList(growable: false);
    if (matches.isNotEmpty) return matches;
    return all.take(4).toList(growable: false);
  }

  static List<ProductItemModel> search(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return all;
    return all.where((p) {
      return p.title.toLowerCase().contains(normalized) ||
          p.brandName.toLowerCase().contains(normalized) ||
          p.merchantName.toLowerCase().contains(normalized) ||
          p.description.toLowerCase().contains(normalized);
    }).toList(growable: false);
  }

  static List<String> get availableBrands {
    final brands = all.map((p) => p.brandName).toSet().toList()..sort();
    return List<String>.unmodifiable(brands);
  }
}
