import '../../features/service_orders/models/service_order_models.dart';
import '../../features/worker_portal/models/worker_sparepart_models.dart';

/// Deterministic seed data and policy calculators for Web `WorkerSparepartStation` (`D1–D11`).
class MockWorkerSparepartData {
  const MockWorkerSparepartData._();

  static const String activePartnerMerchantId = 'mch-01';
  static const String activePartnerMerchantName = 'Sejuk Sentra Part AC';

  static List<WorkerPartnerProduct> createPartnerCatalog() {
    return const <WorkerPartnerProduct>[
      WorkerPartnerProduct(
        id: 'mp-1',
        title: 'Kapasitor Dual Running 35+1.5uF 450VAC Daikin / Panasonic',
        sku: 'CAP-DAIKIN-35UF',
        category: 'Kapasitor',
        unitPrice: 125000,
        stock: 14,
        merchantId: activePartnerMerchantId,
        merchantName: activePartnerMerchantName,
        compatibilityTags: ['AC Split', '0.5-1.5 PK', 'Inverter', 'Outdoor'],
      ),
      WorkerPartnerProduct(
        id: 'mp-2',
        title: 'Refrigerant Freon R32 Chemours Kaleng 1kg Original',
        sku: 'FRN-R32-1KG',
        category: 'Refrigerant',
        unitPrice: 185000,
        stock: 9,
        merchantId: activePartnerMerchantId,
        merchantName: activePartnerMerchantName,
        compatibilityTags: ['R32', 'Isi Ulang', 'AC Modern'],
      ),
      WorkerPartnerProduct(
        id: 'mp-3',
        title: 'Thermistor Sensor Suhu Pipa & Ruang Universal AC',
        sku: 'THM-AC-UNI',
        category: 'Elektronik',
        unitPrice: 78000,
        stock: 3,
        merchantId: activePartnerMerchantId,
        merchantName: activePartnerMerchantName,
        compatibilityTags: ['Error Timer', 'Sensor Evaporator'],
      ),
      WorkerPartnerProduct(
        id: 'mp-4',
        title: 'Filter Drier Tembaga 1/4 Inch Heavy Duty',
        sku: 'FLT-DRIER-14',
        category: 'Pipa & Valve',
        unitPrice: 65000,
        stock: 0,
        merchantId: activePartnerMerchantId,
        merchantName: activePartnerMerchantName,
        compatibilityTags: ['Las Pipa', 'Outdoor'],
      ),
      WorkerPartnerProduct(
        id: 'mp-5',
        title: 'MCB Schneider Electric Domae 10A 1 Phase',
        sku: 'MCB-SCH-10A',
        category: 'Elektronik',
        unitPrice: 92000,
        stock: 11,
        merchantId: activePartnerMerchantId,
        merchantName: activePartnerMerchantName,
        compatibilityTags: ['Panel Listrik', 'Anti Trip'],
      ),
    ];
  }

  static WorkerSparepartStationState createInitialStationState(String jobId) {
    return WorkerSparepartStationState(
      providerMaterials: const <WorkerProviderMaterialProposal>[
        WorkerProviderMaterialProposal(
          id: 'pm-seed-1',
          partName: 'Kapasitor Dual Running 35+1.5uF 450VAC',
          quantity: 1,
          unitPrice: 125000,
          reason:
              'Kapasitor starting outdoor drop ke 14uF; dibekalkan bengkel sebagai cadangan.',
          createdAtLabel: 'Dibawa dari bengkel',
        ),
      ],
      recommendations: <WorkerProductRecommendation>[
        WorkerProductRecommendation(
          id: 'rec-$jobId-1',
          productId: 'mp-3',
          productTitle: 'Thermistor Sensor Suhu Pipa & Ruang Universal AC',
          merchantId: activePartnerMerchantId,
          merchantName: activePartnerMerchantName,
          priceSnapshot: 78000,
          reason:
              'Pembacaan sensor pipa evaporator tidak stabil saat uji pendinginan awal.',
          compatibilityContext:
              'Kompatibel terverifikasi untuk unit AC Split & Multi-S.',
          shippingEstimate: 'Instan Courier (1–2 Jam)',
          status: WorkerRecommendationStatus.pending,
          affiliatePoints: calculateAffiliatePoints(78000),
        ),
      ],
    );
  }

  static int calculateAffiliatePoints(int priceIdr) {
    final calculated = (priceIdr / 1000).round();
    return calculated < 30 ? 30 : calculated;
  }

  static ({String level, String label, String notes}) evaluateCompatibility(
    WorkerPartnerProduct product,
    ServiceOrderModel? order,
  ) {
    final service = (order?.serviceTitle ?? '').toLowerCase();
    final issue = (order?.issueDetails ?? '').toLowerCase();
    if (product.sku.contains('CAP-DAIKIN') &&
        (service.contains('ac') || issue.contains('outdoor'))) {
      return (
        level: 'COMPATIBLE',
        label: 'Kompatibel Terverifikasi',
        notes: 'Cocok 100% untuk unit AC Split 0.5 – 1.5 PK.',
      );
    }
    if (product.category.contains('Refrigerant') ||
        product.category.contains('Pipa')) {
      return (
        level: 'NEEDS_VERIFICATION',
        label: 'Perlu Verifikasi Dimensi / Tipe',
        notes: 'Cocokkan spesifikasi ukuran pipa & label refrigeran unit.',
      );
    }
    return (
      level: 'UNKNOWN',
      label: 'Cek Spesifikasi Unit',
      notes: 'Pastikan voltase dan konektor cocok dengan manual perangkat.',
    );
  }

  static ({String signal, String label}) evaluateAvailability(int stock) {
    if (stock > 5) {
      return (signal: 'AVAILABLE', label: 'Tersedia di Toko Mitra');
    }
    if (stock > 0) {
      return (signal: 'LIMITED', label: 'Stok Terbatas ($stock Unit)');
    }
    return (signal: 'UNAVAILABLE', label: 'Stok Toko Habis');
  }

  static const List<({String code, String title, String desc})> fallbackOptions =
      <({String code, String title, String desc})>[
    (
      code: 'CUSTOMER_ALREADY_OWNS',
      title: 'Klien Sudah Punya Part',
      desc: 'Klien sudah memiliki suku cadang baru di rumah.',
    ),
    (
      code: 'CUSTOMER_PURCHASED_ELSEWHERE',
      title: 'Klien Beli Mandiri di Luar',
      desc: 'Klien memilih belanja mandiri di toko langganan fisik.',
    ),
    (
      code: 'CUSTOMER_DECLINED',
      title: 'Klien Menolak Part',
      desc: 'Klien menolak penggantian suku cadang.',
    ),
    (
      code: 'ALTERNATIVE_PRODUCT_USED',
      title: 'Part Alternatif Digunakan',
      desc: 'Menggunakan part substitusi dengan persetujuan klien.',
    ),
    (
      code: 'WAITING_CUSTOMER',
      title: 'Servis Ditunda / Tertahan',
      desc: 'Pekerjaan tertunda menunggu ketersediaan part klien.',
    ),
  ];
}
