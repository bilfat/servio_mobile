import 'package:servio_mobile/features/account/models/account_feature_models.dart';

/// Deterministic seed data for Section 3 (non-backend) Account features: Maintenance, Loyalty & FAQ (`CUST-27`).
class MockAccountFeatures {
  const MockAccountFeatures._();

  static List<MaintenancePlanModel> createInitialMaintenancePlans() {
    return const [
      MaintenancePlanModel(
        id: 'mnt-ac-1',
        assetName: 'AC Split Daikin 1 PK — Kamar Utama',
        locationLabel: 'Rumah Kebayoran Baru',
        linkedServiceId: 'srv-cuci-ac',
        linkedServiceTitle: 'Cuci AC Split & Cek Tekanan Freon',
        frequencyMonths: 3,
        status: MaintenanceStatus.overdue,
        nextDueLabel: 'Terlambat 5 hari',
        lastServiceLabel: '3 Sep 2026',
      ),
      MaintenancePlanModel(
        id: 'mnt-pompa-2',
        assetName: 'Pompa Air Jet Pump Shimizu',
        locationLabel: 'Area Taman Belakang',
        linkedServiceId: 'srv-pompa-air',
        linkedServiceTitle: 'Servis Pompa Air & Cek Otomatis',
        frequencyMonths: 6,
        status: MaintenanceStatus.healthy,
        nextDueLabel: '42 hari lagi (Jan 2027)',
        lastServiceLabel: '18 Jul 2026',
      ),
      MaintenancePlanModel(
        id: 'mnt-motor-3',
        assetName: 'Honda PCX 160 — Perawatan CVT',
        locationLabel: 'Garasi Rumah',
        linkedServiceId: 'srv-servis-motor',
        linkedServiceTitle: 'Tune-Up & Servis CVT Motor Matic',
        frequencyMonths: 3,
        status: MaintenanceStatus.snoozed,
        nextDueLabel: 'Ditunda 7 hari',
        lastServiceLabel: '10 Agu 2026',
      ),
    ];
  }

  static LoyaltyWalletState createInitialLoyaltyWallet() {
    return const LoyaltyWalletState(
      tier: LoyaltyTier.gold,
      coins: 4250,
      expiringCoins: 850,
      expiringDateLabel: '31 Des 2026',
      progressToNextTier: 0.68,
      nextTierHint: 'Kumpulkan 750 poin lagi untuk naik ke Platinum',
      vouchers: [
        LoyaltyVoucherModel(
          id: 'voc-1',
          code: 'SERVIOAC25',
          title: 'Diskon Cuci & Servis AC Rp 25.000',
          discountLabel: 'Potongan Rp 25.000',
          minSpendLabel: 'Min. transaksi Rp 100.000',
          validUntilLabel: 'Berlaku s/d 31 Des 2026',
        ),
        LoyaltyVoucherModel(
          id: 'voc-2',
          code: 'SPAREPART15',
          title: 'Cashback 15% Belanja Sparepart Resmi',
          discountLabel: 'Diskon 15% maks Rp 40.000',
          minSpendLabel: 'Min. belanja Rp 150.000',
          validUntilLabel: 'Berlaku s/d 15 Jan 2027',
        ),
      ],
    );
  }

  static List<SupportFaqItem> createFaqItems() {
    return const [
      SupportFaqItem(
        id: 'faq-1',
        categoryCode: 'WARRANTY',
        categoryLabel: 'Garansi',
        question: 'Berapa lama masa perlindungan garansi jasa di SERVIO?',
        answer:
            'Setiap layanan jasa dilengkapi garansi perbaikan ulang 14 hingga 60 hari sesuai kategori SOP.',
      ),
      SupportFaqItem(
        id: 'faq-2',
        categoryCode: 'ESCROW',
        categoryLabel: 'Escrow',
        question: 'Bagaimana dana Escrow melindungi pembayaran saya?',
        answer:
            'Dana ditahan aman di rekening Escrow Servio dan baru dilepas ke mitra setelah Anda mengonfirmasi pekerjaan selesai atau lewat batas konfirmasi 72 jam.',
      ),
      SupportFaqItem(
        id: 'faq-3',
        categoryCode: 'SERVICE',
        categoryLabel: 'Layanan',
        question: 'Apakah saya harus membayar penuh sebelum diagnosa teknisi?',
        answer:
            'Tidak. Untuk perbaikan kompleks, Anda hanya menyetujui biaya setelah teknisi mengirim diagnosa dan rincian harga transparan.',
      ),
      SupportFaqItem(
        id: 'faq-4',
        categoryCode: 'PARTS',
        categoryLabel: 'Sparepart',
        question:
            'Bisakah saya menggunakan sparepart milik sendiri saat servis?',
        answer:
            'Bisa. Anda dapat memilih sumber sparepart dari bengkel mitra, Toko SERVIO resmi, atau milik sendiri dengan biaya part Rp 0.',
      ),
      SupportFaqItem(
        id: 'faq-5',
        categoryCode: 'WARRANTY',
        categoryLabel: 'Garansi',
        question:
            'Apa yang terjadi jika mitra tidak merespon klaim lewat 72 jam?',
        answer:
            'Sistem menandai klaim melewati SLA 72 jam dan membuka tombol eskalasi ke Tim Dukungan Servio.',
      ),
      SupportFaqItem(
        id: 'faq-6',
        categoryCode: 'ESCROW',
        categoryLabel: 'Escrow',
        question:
            'Apakah saldo S-Pay Refund bisa dipakai untuk belanja ulang?',
        answer:
            'Tidak. S-Pay adalah dompet khusus pengembalian dana (REFUND_ONLY) yang dapat ditarik ke rekening bank terverifikasi via BI-FAST.',
      ),
      SupportFaqItem(
        id: 'faq-7',
        categoryCode: 'PARTS',
        categoryLabel: 'Sparepart',
        question: 'Berapa lama batas pengajuan retur barang belanja?',
        answer:
            'Retur dapat diajukan maksimal 2x24 jam setelah barang diterima atau sebelum masa konfirmasi otomatis berakhir.',
      ),
      SupportFaqItem(
        id: 'faq-8',
        categoryCode: 'SERVICE',
        categoryLabel: 'Layanan',
        question:
            'Bagaimana jika diagnosa tambahan muncul di tengah pengerjaan?',
        answer:
            'Teknisi wajib meminta persetujuan ulang Anda di aplikasi atau persetujuan tatap muka sebelum melanjutkan.',
      ),
      SupportFaqItem(
        id: 'faq-9',
        categoryCode: 'PARTNERS',
        categoryLabel: 'Mitra',
        question: 'Bagaimana verifikasi teknisi mitra SERVIO dilakukan?',
        answer:
            'Seluruh teknisi terdaftar melalui undangan resmi bengkel induk, verifikasi KTP, dan pelatihan SOP K3.',
      ),
      SupportFaqItem(
        id: 'faq-10',
        categoryCode: 'PARTNERS',
        categoryLabel: 'Mitra',
        question:
            'Apakah diperbolehkan transfer tunai langsung ke rekening pribadi teknisi?',
        answer:
            'Dilarang demi keamanan Anda. Transaksi di luar sistem SERVIO tidak tercakup perlindungan Escrow dan Garansi resmi.',
      ),
      SupportFaqItem(
        id: 'faq-11',
        categoryCode: 'ESCROW',
        categoryLabel: 'Escrow',
        question: 'Berapa biaya admin pencairan S-Pay Refund ke bank?',
        answer:
            'Biaya transfer BI-FAST Gratis (Rp 0) dengan minimal pencairan Rp 20.000.',
      ),
      SupportFaqItem(
        id: 'faq-12',
        categoryCode: 'WARRANTY',
        categoryLabel: 'Garansi',
        question:
            'Bisakah saya mengajukan dua klaim garansi sekaligus untuk satu order?',
        answer:
            'Tidak. Satu transaksi hanya dapat memiliki satu klaim aktif berjalan pada satu waktu hingga selesai.',
      ),
    ];
  }
}
