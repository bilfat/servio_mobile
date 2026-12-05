import '../../../shared/widgets/status_badge.dart';

/// Immutable data model describing one Onboarding slide (`docs/kebutuhan/03`).
class OnboardingSlideModel {
  const OnboardingSlideModel({
    required this.index,
    required this.badge,
    required this.headline,
    required this.description,
    required this.trustChips,
    required this.stageTag,
    required this.badgeTone,
  });

  final int index;
  final String badge;
  final String headline;
  final String description;
  final List<String> trustChips;
  final String stageTag;
  final StatusBadgeTone badgeTone;

  /// All 5 onboarding slides with exact copywriting from `docs/kebutuhan/03`.
  static const List<OnboardingSlideModel> slides = [
    OnboardingSlideModel(
      index: 0,
      badge: 'SERBA BISA • SATU APLIKASI',
      headline: 'Urusan Rumah & Kendaraan Beres Tanpa Ribet',
      description:
          'AC bocor, listrik bermasalah, kendaraan butuh servis, atau cari sparepart asli? Di Servio, kamu bisa panggil teknisi terverifikasi sekaligus belanja suku cadang resmi sesuai lokasimu — kapan saja tanpa bingung cari bengkel terpercaya.',
      trustChips: ['Teknisi Berizin KYC', 'Jasa & Sparepart Terintegrasi'],
      stageTag: 'Home & Bengkel 3D',
      badgeTone: StatusBadgeTone.primary,
    ),
    OnboardingSlideModel(
      index: 1,
      badge: 'ASISTEN DIAGNOSA AI',
      headline: 'Cek Dugaan Kerusakan & Estimasi Sebelum Order',
      description:
          'Takut ditipu karena tidak paham teknis? Cukup ceritakan keluhan atau kirim foto dan video singkat ke AI Diagnosa Servio. Sistem akan menganalisa kemungkinan penyebab, tingkat urgensi, serta merekomendasikan layanan dan sparepart yang sesuai.',
      trustChips: [
        'Kirim Foto & Video Kerusakan',
        'Rekomendasi Katalog Resmi',
      ],
      stageTag: 'AI Scan Engine',
      badgeTone: StatusBadgeTone.info,
    ),
    OnboardingSlideModel(
      index: 2,
      badge: 'TRANSPARANSI 100%',
      headline: 'Pantau Teknisi Live, Biaya Wajib Izinmu',
      description:
          'Lihat pergerakan teknisi menuju rumahmu secara real-time. Setelah pemeriksaan fisik di lokasi, teknisi wajib mengirim rincian pekerjaan dan pilihan sparepart. Pekerjaan baru berjalan setelah kamu menyetujui total biayanya — nol biaya kejutan!',
      trustChips: ['Live Tracking Peta', 'Pilih Sendiri Sumber Sparepart'],
      stageTag: 'GPS Live & Approval',
      badgeTone: StatusBadgeTone.success,
    ),
    OnboardingSlideModel(
      index: 3,
      badge: 'PERLINDUNGAN DANA ESCROW',
      headline: 'Uangmu Ditahan Aman Sampai Kerja Tuntas',
      description:
          'Setiap pembayaranmu diamankan di rekening Escrow Servio dan tidak langsung cair ke mitra sebelum teknisi mengunggah bukti foto Before–After dan kamu mengonfirmasi pekerjaan selesai. Jika dibatalkan atau klaim disetujui, dana kembali ke S-Pay dan bisa ditarik ke bank.',
      trustChips: [
        'Bayar QRIS & Virtual Account',
        'Refund Cair ke Rekening Bank',
      ],
      stageTag: 'Brankas Escrow S-Pay',
      badgeTone: StatusBadgeTone.warning,
    ),
    OnboardingSlideModel(
      index: 4,
      badge: 'GARANSI & MEDIASI 24/7',
      headline: 'Ada Garansi Resmi & Tim Pembela Jika Bermasalah',
      description:
          'Nikmati garansi layanan 30–90 hari dan hak retur barang jika unit bermasalah lagi. Jika ada kendala dengan toko atau teknisi, mediator Servio siap menengahi secara adil hingga perbaikan ulang gratis atau pengembalian dana. Siap hidup lebih tenang?',
      trustChips: [
        'Perbaikan Ulang Gratis (Rework)',
        'Logbook & Pengingat Servis',
      ],
      stageTag: 'Garansi 30–90 Hari',
      badgeTone: StatusBadgeTone.secondary,
    ),
  ];
}
