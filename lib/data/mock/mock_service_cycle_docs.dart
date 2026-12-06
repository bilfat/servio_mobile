import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Seeded quotations, proof reviews, and `Pesanan Barang` summaries (`CUST-12`, `CUST-15`).
class MockServiceCycleDocs {
  const MockServiceCycleDocs._();

  static List<QuotationModel> createInitialQuotations() {
    final now = DateTime.now();
    return [
      QuotationModel(
        id: 'qt-108',
        orderId: 'ord-108',
        orderNumber: '#SRV-2026-108',
        serviceTitle: 'Servis Kulkas 2 Pintu & Penggantian Modul PCB',
        providerName: 'Kilat Listrik & Elektronik',
        surveySummary:
            'Hasil pengukuran multimeter menunjukkan modul PCB utama tidak mengeluarkan arus ke kipas evaporator. Perlu penggantian PCB inverter & sensor thermal fuse.',
        laborCost: 185000,
        materialCost: 430000,
        surveyFee: 45000,
        surveyFeeDeduction: 45000,
        status: QuotationStatus.pendingCustomer,
        validUntil: now.add(const Duration(hours: 2)),
        items: const [
          QuotationLineItem(
            label: 'Jasa Penggantian Modul PCB & Pencairan Bunga Es',
            category: 'Tenaga Kerja',
            quantity: 1,
            unitPrice: 185000,
          ),
          QuotationLineItem(
            label: 'Modul PCB Digital Kulkas LG GN-B215 Original',
            category: 'Material',
            quantity: 1,
            unitPrice: 365000,
          ),
          QuotationLineItem(
            label: 'Sensor Thermal Fuse & Defrost Bimetal',
            category: 'Material',
            quantity: 1,
            unitPrice: 65000,
          ),
        ],
      ),
      QuotationModel(
        id: 'qt-106',
        orderId: 'ord-106',
        orderNumber: '#SRV-2026-106',
        serviceTitle: 'Perbaikan Korsleting Listrik, MCB Sering Turun & Instalasi',
        providerName: 'Kilat Listrik & Elektronik',
        surveySummary:
            'Kabel jalur dapur berbeban puncak 2.800W sedangkan MCB terpasang hanya 6A. Disarankan upgrade ke MCB Schneider 16A SNI.',
        laborCost: 150000,
        materialCost: 78000,
        surveyFee: 50000,
        surveyFeeDeduction: 50000,
        status: QuotationStatus.accepted,
        validUntil: now.add(const Duration(hours: 1, minutes: 30)),
        items: const [
          QuotationLineItem(
            label: 'Jasa Penggantian MCB & Penyeimbangan Beban Jalur',
            category: 'Tenaga Kerja',
            quantity: 1,
            unitPrice: 150000,
          ),
          QuotationLineItem(
            label: 'MCB Proteksi Listrik Schneider Domae 16A SNI',
            category: 'Material',
            quantity: 1,
            unitPrice: 78000,
          ),
        ],
      ),
    ];
  }

  static List<ProofReviewModel> createInitialProofReviews() {
    return const [
      ProofReviewModel(
        id: 'prf-109',
        orderId: 'ord-109',
        orderNumber: '#SRV-2026-109',
        serviceTitle: 'Perbaikan AC Tidak Dingin, Bocor & Isi Freon R32',
        workerName: 'Teknisi Hendra',
        providerName: 'Sejuk Jaya Teknik',
        proof: ServiceOrderProof(
          summary:
              'Sambungan flare telah diperbaiki, sistem divakum 15 menit, dan diisi Freon R32 hingga tekanan normal 145 PSI.',
          testedParameters: [
            ProofTestedParameter(
              parameter: 'Tekanan Refrigeran R32',
              value: '145 PSI',
              standard: '130 - 150 PSI',
            ),
            ProofTestedParameter(
              parameter: 'Suhu Hembusan Indoor',
              value: '13.8°C',
              standard: '12°C - 16°C',
            ),
            ProofTestedParameter(
              parameter: 'Arus Kompresor',
              value: '3.2 A',
              standard: '2.9 - 3.6 A',
            ),
            ProofTestedParameter(
              parameter: 'Kebocoran Saluran Drainase',
              value: '0 Tetes / 15 Menit',
              standard: 'Kering & Lancar',
            ),
          ],
          beforeLabels: ['before_suhu_26c.jpg', 'before_tekanan_55psi.jpg'],
          afterLabels: ['after_suhu_13c.jpg', 'after_tekanan_145psi.jpg'],
          sopChecked: [
            'Uji kebocoran sambungan flare dengan busa tekanan',
            'Vakum jalur refrigeran sebelum pengisian',
            'Cek suhu keluar evaporator minimal 15 menit',
            'Pembersihan area kerja & serah terima ke pelanggan',
          ],
          status: ProofReviewStatus.pendingReview,
        ),
      ),
    ];
  }

  static List<ProductOrderSummaryModel> createInitialProductOrders() {
    return const [
      ProductOrderSummaryModel(
        id: 'prd-ord-201',
        orderNumber: '#PRD-2026-201',
        status: ProductOrderStatus.belumBayar,
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        courierName: 'GoSend Instant',
        trackingCode: 'MENUNGGU-BAYAR',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-freon-r32',
            title: 'Freon R32 Eco Refrigerant Murni 99.9%',
            variantName: 'Kaleng 800g',
            quantity: 1,
            unitPrice: 135000,
          ),
        ],
        shippingCost: 18000,
        totalAmount: 153000,
        orderedAtLabel: 'Hari ini, 12:30 WIB',
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-202',
        orderNumber: '#PRD-2026-202',
        status: ProductOrderStatus.diproses,
        merchantId: 'mrc-elektro-part',
        merchantName: 'ElektroPart Nusantara',
        courierName: 'Kurir Toko SERVIO',
        trackingCode: 'PACK-ELK-8821',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-mcb-schneider',
            title: 'MCB Proteksi Listrik 1 Phase Domae SNI',
            variantName: '16A (3.500W)',
            quantity: 2,
            unitPrice: 78000,
          ),
        ],
        shippingCost: 12000,
        totalAmount: 168000,
        orderedAtLabel: 'Hari ini, 10:10 WIB',
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-203',
        orderNumber: '#PRD-2026-203',
        status: ProductOrderStatus.dikirim,
        merchantId: 'mrc-sentra-hvac',
        merchantName: 'Sentra Sparepart HVAC',
        courierName: 'GoSend Instant',
        trackingCode: 'GS-JKT-99124',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-filter-ac',
            title: 'Filter AC Anti-Bakteri & Karbon Aktif HEPA',
            variantName: 'Ukuran Standar (0.5 - 1 PK)',
            quantity: 2,
            unitPrice: 75000,
          ),
        ],
        shippingCost: 15000,
        totalAmount: 165000,
        orderedAtLabel: 'Hari ini, 08:45 WIB',
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-204',
        orderNumber: '#PRD-2026-204',
        status: ProductOrderStatus.tiba,
        merchantId: 'mrc-oto-nusantara',
        merchantName: 'OtoPart & Pelumas Resmi',
        courierName: 'Kurir Toko SERVIO',
        trackingCode: 'SRV-DEL-5521',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-oli-mesin',
            title: 'Oli Mesin Full Synthetic 5W-30 API SP Resmi',
            variantName: 'Galon 4 Liter',
            quantity: 1,
            unitPrice: 385000,
          ),
        ],
        shippingCost: 20000,
        totalAmount: 405000,
        orderedAtLabel: 'Kemarin, 16:00 WIB',
        podPhotoLabels: [
          'pod_paket_depan.jpg',
          'pod_segel_resmi.jpg',
          'pod_serah_terima.jpg',
          'pod_lokasi_rumah.jpg',
        ],
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-205',
        orderNumber: '#PRD-2026-205',
        status: ProductOrderStatus.selesai,
        merchantId: 'mrc-elektro-part',
        merchantName: 'ElektroPart Nusantara',
        courierName: 'GoSend Instant',
        trackingCode: 'GS-JKT-77410',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-pcb-kulkas',
            title: 'Modul PCB Digital Kulkas 2 Pintu Inverter',
            variantName: 'Seri GN-B200 / B215',
            quantity: 1,
            unitPrice: 365000,
          ),
        ],
        shippingCost: 15000,
        totalAmount: 380000,
        orderedAtLabel: '4 hari lalu',
        customerRating: 5,
        customerReview: 'Barang segel ori LG, langsung dipasang teknisi dan kulkas normal.',
        partnerReviewReply:
            'Terima kasih banyak! Senang modul PCB original LG langsung cocok dan kulkas kembali normal.',
        partnerReviewReplyAtLabel: '2 hari lalu',
        podPhotoLabels: [
          'pod_paket_depan.jpg',
          'pod_segel_resmi.jpg',
          'pod_serah_terima.jpg',
          'pod_lokasi_rumah.jpg',
        ],
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-206',
        orderNumber: '#PRD-2026-206',
        status: ProductOrderStatus.batal,
        merchantId: 'mrc-bandung-sanitasi',
        merchantName: 'Bandung Home & Pipe Supply',
        courierName: 'Kurir Toko SERVIO',
        trackingCode: 'CANCELLED',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-seal-pipa',
            title: 'Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi',
            variantName: 'Kit Drat 3/4 Inch Heavy',
            quantity: 1,
            unitPrice: 115000,
          ),
        ],
        shippingCost: 15000,
        totalAmount: 130000,
        orderedAtLabel: '6 hari lalu',
      ),
      ProductOrderSummaryModel(
        id: 'prd-ord-207',
        orderNumber: '#PRD-2026-207',
        status: ProductOrderStatus.penilaian,
        merchantId: 'mrc-oto-nusantara',
        merchantName: 'OtoPart & Pelumas Resmi',
        courierName: 'GoSend Instant',
        trackingCode: 'GS-JKT-66302',
        items: [
          ProductOrderLineSummary(
            productId: 'prd-pompa-ban',
            title: 'Pompa Ban Digital Portable & Kit Tambal Darurat',
            variantName: 'Unit Pompa Digital Saja',
            quantity: 1,
            unitPrice: 345000,
          ),
        ],
        shippingCost: 15000,
        totalAmount: 360000,
        orderedAtLabel: '3 hari lalu',
        podPhotoLabels: [
          'pod_paket_depan.jpg',
          'pod_segel_resmi.jpg',
          'pod_serah_terima.jpg',
          'pod_lokasi_rumah.jpg',
        ],
      ),
    ];
  }

  static List<QuotationModel> get quotations => createInitialQuotations();
  static List<ProofReviewModel> get proofReviews => createInitialProofReviews();
  static List<ProductOrderSummaryModel> get productOrders =>
      createInitialProductOrders();
}
