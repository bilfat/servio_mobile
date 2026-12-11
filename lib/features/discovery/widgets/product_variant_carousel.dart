import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_model.dart';
import 'catalog_hero_visual.dart';
import 'discovery_filter_pill.dart';

/// 2-way synced `GENERAL` + `VARIANT` product media carousel (`CUST-07`).
///
/// Updating [selectedVariantIndex] (or [syncVersion]) animates to the mapped
/// variant slide; swiping to a `VARIANT` slide notifies [onVariantSelected]
/// without triggering a feedback loop.
class ProductVariantCarousel extends StatefulWidget {
  const ProductVariantCarousel({
    super.key,
    required this.product,
    required this.selectedVariantIndex,
    required this.onVariantSelected,
    this.syncVersion = 0,
  });

  final ProductItemModel product;
  final int selectedVariantIndex;
  final ValueChanged<int> onVariantSelected;
  final int syncVersion;

  @override
  State<ProductVariantCarousel> createState() => _ProductVariantCarouselState();
}

class _ProductVariantCarouselState extends State<ProductVariantCarousel> {
  late final PageController _pageController;
  int _currentPage = 0;
  int? _programmaticTargetPage;
  int _programmaticAnimationSeq = 0;

  @override
  void initState() {
    super.initState();
    var initialPage = 0;
    if (widget.syncVersion > 0 &&
        widget.selectedVariantIndex >= 0 &&
        widget.selectedVariantIndex < widget.product.variants.length) {
      final variant = widget.product.variants[widget.selectedVariantIndex];
      final mapped = widget.product.mediaIndexForVariant(variant.id);
      if (mapped >= 0 && mapped < widget.product.media.length) {
        initialPage = mapped;
      }
    }
    _currentPage = initialPage;
    _pageController = PageController(initialPage: initialPage);
  }

  @override
  void didUpdateWidget(covariant ProductVariantCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.product.id != oldWidget.product.id) {
      _currentPage = 0;
      _programmaticTargetPage = null;
      _programmaticAnimationSeq++;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
      return;
    }

    final variantChanged =
        widget.selectedVariantIndex != oldWidget.selectedVariantIndex ||
        widget.syncVersion != oldWidget.syncVersion;
    if (!variantChanged) return;

    final variants = widget.product.variants;
    if (widget.selectedVariantIndex < 0 ||
        widget.selectedVariantIndex >= variants.length) {
      return;
    }

    final selectedVariant = variants[widget.selectedVariantIndex];
    final targetSlide = widget.product.mediaIndexForVariant(selectedVariant.id);
    if (targetSlide >= 0 &&
        targetSlide < widget.product.media.length &&
        targetSlide != _currentPage) {
      _animateToSlide(targetSlide);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _animateToSlide(int targetSlide) {
    if (!_pageController.hasClients) return;
    if (_programmaticTargetPage == targetSlide) return;
    final seq = ++_programmaticAnimationSeq;
    _programmaticTargetPage = targetSlide;
    _pageController
        .animateToPage(
          targetSlide,
          duration: AppMotion.defaultDuration,
          curve: AppMotion.easeFast,
        )
        .whenComplete(() {
          if (mounted && _programmaticAnimationSeq == seq) {
            _programmaticTargetPage = null;
          }
        });
  }

  int _variantIndexForSlide(ProductMediaItem slide, int slideIndex) {
    if (slide.type != ProductMediaType.variant) return -1;
    if (slide.variantId != null) {
      final byId = widget.product.variants.indexWhere(
        (v) => v.id == slide.variantId,
      );
      if (byId >= 0) return byId;
    }
    return widget.product.variants.indexWhere(
      (v) => v.imageIndex == slideIndex,
    );
  }

  void _handlePageChanged(int index) {
    setState(() => _currentPage = index);
    if (_programmaticTargetPage != null) {
      if (index == _programmaticTargetPage) {
        _programmaticTargetPage = null;
      }
      return;
    }

    final media = widget.product.media;
    if (index < 0 || index >= media.length) return;
    final slide = media[index];
    final vIdx = _variantIndexForSlide(slide, index);
    if (vIdx >= 0 && vIdx != widget.selectedVariantIndex) {
      widget.onVariantSelected(vIdx);
    }
  }

  void _handleThumbnailTap(int index) {
    if (index == _currentPage) return;
    final media = widget.product.media;
    if (index < 0 || index >= media.length) return;
    final slide = media[index];
    final vIdx = _variantIndexForSlide(slide, index);
    if (vIdx >= 0 && vIdx != widget.selectedVariantIndex) {
      _animateToSlide(index);
      widget.onVariantSelected(vIdx);
      return;
    }
    _animateToSlide(index);
  }

  String _thumbnailLabel(ProductMediaItem slide, int index) {
    if (slide.type == ProductMediaType.general) return 'Foto Utama';
    final vIdx = _variantIndexForSlide(slide, index);
    if (vIdx >= 0) {
      return widget.product.variants[vIdx].name;
    }
    return slide.caption;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final product = widget.product;
    final media = product.media.isNotEmpty
        ? product.media
        : <ProductMediaItem>[
            ProductMediaItem(
              urlOrKey: product.imageIconKey,
              type: ProductMediaType.general,
              caption: 'Foto Produk: ${product.title}',
            ),
          ];
    final safeIndex = _currentPage.clamp(0, media.length - 1);
    final palette = CatalogHeroVisual.resolvePalette(colors, product.domainId);
    final domainLabel = CatalogHeroVisual.domainLabel(product.domainId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 236,
          decoration: BoxDecoration(
            borderRadius: AppRadius.heroAll,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [palette.start, palette.end],
            ),
            border: Border.all(color: palette.accent.withValues(alpha: 0.24)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: media.length,
                onPageChanged: _handlePageChanged,
                itemBuilder: (context, index) {
                  final item = media[index];
                  final vIdx = _variantIndexForSlide(item, index);
                  final variant = vIdx >= 0 ? product.variants[vIdx] : null;
                  final subtitleLine = variant != null
                      ? 'SKU ${variant.sku} · ${variant.inStock ? 'Stok ${variant.stock}' : 'Stok Habis'}'
                      : '${product.brandName} · ${product.merchantName}';

                  Widget buildIconSlide() {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        48,
                        AppSpacing.lg,
                        48,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: colors.surfaceCard.withValues(alpha: 0.92),
                              borderRadius: AppRadius.cardAll,
                              border: Border.all(
                                color: palette.accent.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Icon(
                              CatalogHeroVisual.resolveIcon(
                                product.imageIconKey,
                              ),
                              size: 28,
                              color: palette.accent,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            item.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitleLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  if (!CatalogHeroVisual.isImageUrl(item.urlOrKey)) {
                    return buildIconSlide();
                  }

                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        item.urlOrKey.trim(),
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
                              item.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.h3.copyWith(
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              subtitleLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.tabularStyle(
                                textTheme.caption.copyWith(
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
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
                    if (product.hasWarranty)
                      StatusBadge(
                        label: 'Garansi ${product.warrantyDays} Hari',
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
                        label: media[safeIndex].type == ProductMediaType.variant
                            ? 'Foto Varian'
                            : 'Foto Produk',
                        tone: media[safeIndex].type == ProductMediaType.variant
                            ? StatusBadgeTone.info
                            : StatusBadgeTone.neutral,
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
                        color: colors.surfaceCard.withValues(alpha: 0.92),
                        borderRadius: AppRadius.pillAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: Text(
                        '${safeIndex + 1} / ${media.length}',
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
              for (var i = 0; i < media.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.sm),
                DiscoveryFilterPill(
                  label: _thumbnailLabel(media[i], i),
                  selected: i == safeIndex,
                  onTap: () => _handleThumbnailTap(i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
