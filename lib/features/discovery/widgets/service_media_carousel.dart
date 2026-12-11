import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';
import 'catalog_hero_visual.dart';

/// Interactive swipeable media gallery with page indicator pills and warranty overlay (`CUST-05`).
class ServiceMediaCarousel extends StatefulWidget {
  const ServiceMediaCarousel({
    super.key,
    required this.service,
    this.galleryUrls = const <String>[],
  });

  final ServiceItemModel service;
  final List<String> galleryUrls;

  @override
  State<ServiceMediaCarousel> createState() => _ServiceMediaCarouselState();
}

class _ServiceMediaCarouselState extends State<ServiceMediaCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;

  List<_ServiceMediaSlide> get _slides {
    final s = widget.service;
    final photoUrls = <String>{
      ...widget.galleryUrls.where(CatalogHeroVisual.isImageUrl),
      if (CatalogHeroVisual.isImageUrl(s.imageIconKey)) s.imageIconKey.trim(),
    }.toList(growable: false);

    return [
      if (photoUrls.isNotEmpty)
        for (var i = 0; i < photoUrls.length; i++)
          _ServiceMediaSlide(
            title: s.title,
            subtitle: i == 0
                ? 'Layanan Terverifikasi ${s.providerName}'
                : 'Galeri Foto ${i + 1} · ${s.providerName}',
            iconKey: 'wrench',
            imageUrl: photoUrls[i],
            tag: i == 0 ? 'Foto Utama' : 'Foto ${i + 1}',
          )
      else
        _ServiceMediaSlide(
          title: s.title,
          subtitle: 'Layanan Terverifikasi ${s.providerName}',
          iconKey: s.imageIconKey,
          tag: 'Foto Utama',
        ),
      _ServiceMediaSlide(
        title: s.sopSteps.isNotEmpty
            ? s.sopSteps.first
            : 'Inspeksi & Penanganan Profesional',
        subtitle: 'Standar SOP Pengerjaan Teknisi',
        iconKey: 'wrench',
        tag: 'Proses SOP',
      ),
      _ServiceMediaSlide(
        title: 'Dokumentasi Before & After',
        subtitle: 'Bukti pengerjaan transparan di aplikasi',
        iconKey: 'sparkle',
        tag: 'Hasil Kerja',
      ),
      _ServiceMediaSlide(
        title: s.hasWarranty ? s.warrantyName : 'Jaminan Escrow Servio',
        subtitle: s.hasWarranty
            ? 'Perlindungan aktif ${s.warrantyDays} hari pasca selesai'
            : 'Dana aman hingga pekerjaan dikonfirmasi selesai',
        iconKey: 'shieldCheck',
        tag: 'Garansi',
      ),
    ];
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpTo(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final slides = _slides;
    final palette = CatalogHeroVisual.resolvePalette(
      colors,
      widget.service.domainId,
    );
    final domainLabel = CatalogHeroVisual.domainLabel(widget.service.domainId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 232,
          decoration: BoxDecoration(
            borderRadius: AppRadius.heroAll,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.start, palette.end],
            ),
            border: Border.all(
              color: palette.accent.withValues(alpha: 0.24),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) {
                  final slide = slides[index];
                  Widget buildIconSlide() {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        48,
                        AppSpacing.lg,
                        44,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: SizedBox(
                            width: 280,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 56,
                                  height: 56,
                                  decoration: BoxDecoration(
                                    color: colors.surfaceCard.withValues(alpha: 0.9),
                                    borderRadius: AppRadius.cardAll,
                                    border: Border.all(
                                      color: palette.accent.withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Icon(
                                    CatalogHeroVisual.resolveIcon(slide.iconKey),
                                    size: 28,
                                    color: palette.accent,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  slide.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: textTheme.h3.copyWith(
                                    color: colors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  slide.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: textTheme.caption.copyWith(
                                    color: colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  if (slide.imageUrl == null) {
                    return buildIconSlide();
                  }

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        slide.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => buildIconSlide(),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.35),
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.62),
                            ],
                            stops: const [0.0, 0.4, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        left: AppSpacing.md,
                        right: AppSpacing.md,
                        bottom: 52,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              slide.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              slide.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
              Positioned(
                top: AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    StatusBadge(
                      label: domainLabel,
                      tone: StatusBadgeTone.primary,
                      compact: true,
                    ),
                    if (widget.service.hasWarranty)
                      StatusBadge(
                        label: 'Garansi ${widget.service.warrantyDays} Hari',
                        tone: StatusBadgeTone.success,
                        icon: PhosphorIconsFill.shieldCheck,
                        compact: true,
                      ),
                  ],
                ),
              ),
              Positioned(
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.md,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: StatusBadge(
                        label: slides[_currentPage].tag,
                        tone: StatusBadgeTone.neutral,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceCard.withValues(alpha: 0.9),
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        '${_currentPage + 1} / ${slides.length}',
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < slides.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                _CarouselThumbnailPill(
                  label: slides[i].tag,
                  icon: CatalogHeroVisual.resolveIcon(slides[i].iconKey),
                  imageUrl: slides[i].imageUrl,
                  selected: i == _currentPage.clamp(0, slides.length - 1),
                  onTap: () => _jumpTo(i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ServiceMediaSlide {
  const _ServiceMediaSlide({
    required this.title,
    required this.subtitle,
    required this.iconKey,
    this.imageUrl,
    required this.tag,
  });

  final String title;
  final String subtitle;
  final String iconKey;
  final String? imageUrl;
  final String tag;
}

class _CarouselThumbnailPill extends StatelessWidget {
  const _CarouselThumbnailPill({
    required this.label,
    required this.icon,
    this.imageUrl,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String? imageUrl;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        widthFactor: 1.0,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.inputAll,
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? colors.sky : colors.surfaceCard,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: selected ? colors.primaryBright : colors.border,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.inputAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (imageUrl != null)
                      ClipRRect(
                        borderRadius: AppRadius.xsAll,
                        child: Image.network(
                          imageUrl!,
                          width: 20,
                          height: 20,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            icon,
                            size: 14,
                            color: selected
                                ? colors.primaryBright
                                : colors.textSecondary,
                          ),
                        ),
                      )
                    else
                      Icon(
                        icon,
                        size: 14,
                        color: selected
                            ? colors.primaryBright
                            : colors.textSecondary,
                      ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      style: textTheme.caption.copyWith(
                        color: selected
                            ? colors.primaryBright
                            : colors.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
