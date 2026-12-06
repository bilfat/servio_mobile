import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';

/// Deterministic Indonesian seed data for Warranties, Returns, Disputes, & Reviews (`CUST-24`–`CUST-26`).
class MockAfterSales {
  const MockAfterSales._();

  static const List<String> productClaimReasons = [
    'Produk tidak berfungsi / mati total',
    'Komponen tidak cocok / cacat bawaan',
    'Kebocoran atau kerusakan fisik saat diterima',
    'Kinerja menurun dalam masa garansi',
  ];

  static const List<String> serviceClaimReasons = [
    'Kendala yang sama kambuh kembali',
    'Kebocoran air / freon setelah pengerjaan',
    'Bunyi bising atau getaran tidak wajar',
    'Hasil perbaikan belum tuntas sesuai SOP',
  ];

  static const List<String> reviewPresetTags = [
    'Sangat Tepat Waktu',
    'Pengerjaan Bersih & Rapi',
    'Penjelasan Jelas & Transparan',
    'Kualitas Barang Original',
    'Harga Sesuai Estimasi',
  ];

  static List<WarrantyCardModel> createInitialWarranties() {
    return const [
      WarrantyCardModel(
        id: 'wrm-01',
        orderId: 'ord-109',
        orderNumber: '#SRV-2026-109',
        title: 'Perbaikan Kebocoran & Isi Freon AC Split 1 PK',
        partnerId: 'prv-sejuk-jaya',
        partnerName: 'Sejuk Jaya Teknik',
        category: AfterSalesCategory.service,
        validUntilLabel: 'Berlaku s/d 20 Jan 2027',
        remainingDays: 45,
        quantity: 1,
        termsSummary: 'Garansi jasa 60 hari untuk pekerjaan ulang kebocoran flare & isi freon.',
        technicianName: 'Ahmad Teknisi',
        diagnosisSummary: 'Penggantian flare nut indoor + pengisian R32 45 PSI',
        isActive: true,
        hasClaimHistory: false,
      ),
      WarrantyCardModel(
        id: 'wrm-02',
        orderId: 'prd-ord-204',
        orderNumber: '#PRD-2026-204',
        title: 'Modul PCB Kulkas Inverter Original',
        partnerId: 'mrc-dingin-part',
        partnerName: 'DinginPart Store',
        category: AfterSalesCategory.product,
        validUntilLabel: 'Berlaku s/d 02 Feb 2027',
        remainingDays: 58,
        quantity: 2,
        termsSummary: 'Garansi toko 90 hari tukar unit baru jika modul error/konslet non-human error.',
        isActive: true,
        hasClaimHistory: false,
      ),
      WarrantyCardModel(
        id: 'wrm-03',
        orderId: 'ord-101',
        orderNumber: '#SRV-2026-101',
        title: 'Cuci AC Split Rutin & Drainase',
        partnerId: 'prv-sejuk-jaya',
        partnerName: 'Sejuk Jaya Teknik',
        category: AfterSalesCategory.service,
        validUntilLabel: 'Berakhir 15 Nov 2026',
        remainingDays: 0,
        quantity: 1,
        termsSummary: 'Garansi kebersihan & anti-bocor drainase 14 hari.',
        technicianName: 'Ahmad Teknisi',
        isActive: false,
        hasClaimHistory: false,
      ),
    ];
  }

  static List<WarrantyClaimCaseModel> createInitialCases() {
    return const [
      WarrantyClaimCaseModel(
        id: 'case-wrm-01',
        caseNumber: '#CLM-2026-01',
        warrantyId: 'wrm-01-hist',
        orderId: 'ord-102',
        orderNumber: '#SRV-2026-102',
        itemTitle: 'Servis Pompa Air Jet Pump Tidak Mengisap',
        partnerName: 'Sejuk Jaya Teknik',
        category: AfterSalesCategory.service,
        status: AfterSalesMainStatus.awaitingCustomerConsent,
        chosenSolution: ClaimSolutionType.rework,
        selectedReason: 'Tekanan air kembali melemah setelah 3 hari',
        description: 'Pompa menyala namun debit air mengecil signifikan setelah hari ketiga.',
        claimedQuantity: 1,
        claimAmountIdr: 220000,
        isSlaOverdue: false,
        slaCountdownLabel: 'SLA Respon 18j tersisa',
        evidencePhotos: ['foto_pompa_1.jpg', 'foto_pipa_hisap_2.jpg'],
        proposal: SolutionProposalModel(
          id: 'prop-901',
          proposedSolution: ClaimSolutionType.rework,
          partnerNote: 'Teknisi akan mengganti seal tusen klep gratis di kunjungan ulang besok pukul 10:00 WIB.',
          proposedAmountIdr: 0,
        ),
        timelineSteps: [
          ClaimTimelineStep(
            title: 'Klaim Diajukan',
            actorLabel: 'Pelanggan (Rina)',
            timestampLabel: '2 hari lalu, 09:15 WIB',
            note: 'Mengajukan klaim perbaikan ulang dengan 2 foto bukti.',
            isCompleted: true,
          ),
          ClaimTimelineStep(
            title: 'Ditinjau Mitra',
            actorLabel: 'Sejuk Jaya Teknik',
            timestampLabel: 'Kemarin, 14:20 WIB',
            note: 'Admin bengkel memverifikasi riwayat servis & menugaskan teknisi.',
            isCompleted: true,
          ),
          ClaimTimelineStep(
            title: 'Tawaran Solusi',
            actorLabel: 'Sejuk Jaya Teknik',
            timestampLabel: 'Hari ini, 08:30 WIB',
            note: 'Menawarkan pengerjaan ulang gratis (penggantian seal).',
            isCompleted: false,
            isCurrent: true,
          ),
          ClaimTimelineStep(
            title: 'Kunjungan Ulang',
            actorLabel: 'Teknisi Lapangan',
            timestampLabel: 'Menunggu konfirmasi',
            note: 'Pengerjaan ulang garansi Rp 0.',
            isCompleted: false,
          ),
          ClaimTimelineStep(
            title: 'Verifikasi Hasil',
            actorLabel: 'Pelanggan',
            timestampLabel: 'Menunggu selesai',
            note: 'Konfirmasi unit normal kembali.',
            isCompleted: false,
          ),
          ClaimTimelineStep(
            title: 'Kasus Selesai',
            actorLabel: 'Sistem Servio',
            timestampLabel: 'Menunggu final',
            note: 'Penutupan klaim resmi.',
            isCompleted: false,
          ),
        ],
      ),
      WarrantyClaimCaseModel(
        id: 'case-wrm-02',
        caseNumber: '#CLM-2026-02',
        warrantyId: null,
        orderId: 'prd-ord-205',
        orderNumber: '#PRD-2026-205',
        itemTitle: 'MCB Schneider 16A 1 Phase',
        partnerName: 'ElectroPart Nusantara',
        category: AfterSalesCategory.product,
        status: AfterSalesMainStatus.awaitingReturn,
        chosenSolution: ClaimSolutionType.refund,
        selectedReason: 'Unit trip terus pada beban di bawah 800W',
        description: 'MCB baru terpasang namun langsung memutus arus saat menyalakan AC 1 PK.',
        claimedQuantity: 1,
        claimAmountIdr: 85000,
        isSlaOverdue: true,
        slaCountdownLabel: 'Lewat SLA 72 Jam (76j)',
        evidencePhotos: ['video_trip_mcb.jpg'],
        timelineSteps: [
          ClaimTimelineStep(
            title: 'Klaim Diajukan',
            actorLabel: 'Pelanggan',
            timestampLabel: '4 hari lalu',
            note: 'Meminta refund dana S-Pay.',
            isCompleted: true,
          ),
          ClaimTimelineStep(
            title: 'Disetujui Retur Fisik',
            actorLabel: 'ElectroPart Nusantara',
            timestampLabel: '3 hari lalu',
            note: 'Mohon kirim balik unit MCB untuk verifikasi toko.',
            isCompleted: true,
          ),
          ClaimTimelineStep(
            title: 'Kirim Retur Fisik',
            actorLabel: 'Pelanggan',
            timestampLabel: 'Menunggu resi',
            note: 'Isi kurir dan nomor resi pengiriman balik.',
            isCompleted: false,
            isCurrent: true,
          ),
          ClaimTimelineStep(
            title: 'Refund S-Pay',
            actorLabel: 'Finance Servio',
            timestampLabel: 'Menunggu selesai',
            note: 'Kredit otomatis Rp 85.000 ke Dompet Refund S-Pay.',
            isCompleted: false,
          ),
        ],
      ),
    ];
  }

  static List<ReturnShipmentModel> createInitialReturns() {
    return const [
      ReturnShipmentModel(
        id: 'ret-201',
        returnNumber: 'RMA-2026-0201',
        orderId: 'prd-ord-205',
        orderNumber: '#PRD-2026-205',
        itemTitle: 'MCB Schneider 16A 1 Phase (1 unit)',
        status: ReturnShipmentStatus.waitingReturn,
        warehouseAddress:
            'Gudang QC Servio Jakarta Timur — Jl. Raya Bekasi KM 18 No. 45, Pulo Gadung 13260',
        refundAmount: 85000,
        qcSummary: 'Siapkan dus & segel toko; tim QC memproses maks 1x24 jam setelah paket tiba.',
      ),
    ];
  }

  static List<DisputeCaseModel> createInitialDisputes() {
    return const [
      DisputeCaseModel(
        id: 'disp-901',
        caseNumber: '#MED-2026-901',
        orderId: 'ord-106',
        orderNumber: '#SRV-2026-106',
        title: 'Selisih Biaya Penggantian Kapasitor Outdoor AC',
        requestedSolution: 'FREE_REWORK',
        status: DisputeCaseStatus.inMediation,
        escrowHeldAmount: 275000,
        csRecommendation:
            'Mediator Servio merekomendasikan penggantian kapasitor ulang oleh mitra tanpa biaya jasa tambahan.',
        messages: [
          DisputeMessageItem(
            senderRoleLabel: 'Pelanggan',
            senderName: 'Rina Pelanggan',
            message: 'Outdoor AC masih belum berputar stabil padahal kapasitor sudah diganti.',
            timeLabel: 'Kemarin, 10:15 WIB',
            photoLabels: ['outdoor_unit.jpg'],
          ),
          DisputeMessageItem(
            senderRoleLabel: 'Mitra Teknisi',
            senderName: 'Sejuk Jaya Teknik',
            message: 'Kemungkinan perlu pengecekan fan motor dan koneksi terminal ulang.',
            timeLabel: 'Kemarin, 13:40 WIB',
          ),
          DisputeMessageItem(
            senderRoleLabel: 'Mediator Servio',
            senderName: 'CS Maya (Mediator)',
            message:
                'Dana Rp 275.000 tetap kami tahan di Escrow. Kami rekomendasikan teknisi senior melakukan pengecekan ulang gratis.',
            timeLabel: 'Hari ini, 09:05 WIB',
          ),
        ],
      ),
    ];
  }

  static List<OrderReviewRecordModel> createInitialReviews() {
    return const [
      OrderReviewRecordModel(
        orderId: 'ord-109',
        orderNumber: '#SRV-2026-109',
        title: 'Perbaikan Kebocoran & Isi Freon AC Split 1 PK',
        partnerName: 'Sejuk Jaya Teknik',
        technicianName: 'Ahmad Teknisi',
        isServiceOrder: true,
        isSubmitted: false,
      ),
      OrderReviewRecordModel(
        orderId: 'ord-101',
        orderNumber: '#SRV-2026-101',
        title: 'Cuci AC Split Rutin & Drainase',
        partnerName: 'Sejuk Jaya Teknik',
        technicianName: 'Ahmad Teknisi',
        isServiceOrder: true,
        isSubmitted: true,
        itemRating: 5,
        partnerRating: 5,
        technicianRating: 5,
        selectedTags: ['Sangat Tepat Waktu', 'Pengerjaan Bersih & Rapi'],
        comment: 'AC kembali dingin maksimal dan area kamar dibersihkan setelah kerja.',
        photoLabels: ['ac_bersih.jpg'],
        partnerReply: 'Terima kasih Bu Rina! Senang AC Anda kembali sejuk dan nyaman.',
      ),
    ];
  }
}
