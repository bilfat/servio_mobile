/// Immutable data model describing one Onboarding slide (`docs/kebutuhan/03`).
///
/// Copy is intentionally short — one headline plus two or three lines of body —
/// so the illustration stays the hero of each page and the reader never has to
/// work to understand what Servio does.
class OnboardingSlideModel {
  const OnboardingSlideModel({
    required this.index,
    required this.eyebrow,
    required this.headline,
    required this.description,
    required this.scene,
    required this.accent,
  });

  final int index;

  /// Small uppercase kicker above the headline (e.g. `SERVIS TERVERIFIKASI`).
  final String eyebrow;
  final String headline;
  final String description;

  /// Which vector scene to draw on the stage (`OnboardingScene`).
  final OnboardingScene scene;

  /// Accent family used by the background wash and the scene highlights.
  final OnboardingAccent accent;

  /// The five onboarding slides, in reading order.
  static const List<OnboardingSlideModel> slides = [
    OnboardingSlideModel(
      index: 0,
      eyebrow: 'Servis Terverifikasi',
      headline: 'Rusak? Teknisi Datang, Beres.',
      description:
          'AC bocor, listrik mati, atau kendaraan mogok — panggil teknisi '
          'berizin resmi yang datang ke lokasimu. Tanpa antre bengkel.',
      scene: OnboardingScene.repair,
      accent: OnboardingAccent.primary,
    ),
    OnboardingSlideModel(
      index: 1,
      eyebrow: 'Fleksibel & Transparan',
      headline: 'Kamu Pegang Kendali Penuh.',
      description:
          'Atur jadwal sesuai waktumu dan pantau teknisi menuju rumah. '
          'Biaya wajib disetujui dulu — tidak ada tagihan kejutan.',
      scene: OnboardingScene.worker,
      accent: OnboardingAccent.sky,
    ),
    OnboardingSlideModel(
      index: 2,
      eyebrow: 'Sparepart Resmi',
      headline: 'Suku Cadang Asli, Bukan Tiruan.',
      description:
          'Belanja sparepart bergaransi resmi langsung dari merchant '
          'terverifikasi, atau minta teknisi yang membawanya.',
      scene: OnboardingScene.parts,
      accent: OnboardingAccent.ivory,
    ),
    OnboardingSlideModel(
      index: 3,
      eyebrow: 'Escrow S-Pay',
      headline: 'Uangmu Aman Sampai Selesai.',
      description:
          'Pembayaran ditahan di rekening escrow dan baru diteruskan setelah '
          'kamu konfirmasi pekerjaan tuntas. Batal? Dana kembali utuh.',
      scene: OnboardingScene.escrow,
      accent: OnboardingAccent.violet,
    ),
    OnboardingSlideModel(
      index: 4,
      eyebrow: 'Garansi & Pengiriman',
      headline: 'Diantar Rapi, Dijamin Lama.',
      description:
          'Pesanan dikirim cepat dengan bukti terima, dan setiap servis '
          'bergigaransi 30–90 hari plus perbaikan ulang gratis.',
      scene: OnboardingScene.delivery,
      accent: OnboardingAccent.success,
    ),
  ];

  /// Total number of slides.
  static int get slideCount => slides.length;
}

/// Vector scenes drawn by `OnboardingScenePainter` (no bitmap assets, no backdrop).
enum OnboardingScene { repair, worker, parts, escrow, delivery }

/// Accent families that tint the page wash and the scene highlights.
enum OnboardingAccent { primary, sky, ivory, violet, success }
