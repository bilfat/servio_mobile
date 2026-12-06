import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_models.dart';

/// 2x2 Proof of Delivery (POD) gallery card with an interactive 4-photo Lightbox viewer (`CUST-19`, `CUST-20`).
class PodGalleryCard extends StatelessWidget {
  const PodGalleryCard({
    super.key,
    required this.pod,
    this.title = 'Bukti Pengiriman (POD)',
  });

  final PodEvidence pod;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final photos = pod.photos.take(4).toList(growable: false);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.camera,
                      size: 20,
                      color: colors.success,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        title,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  label: '${photos.length} Foto POD',
                  tone: StatusBadgeTone.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PodRecipientSummary(pod: pod),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Ketuk foto untuk membuka tampilan penuh (Lightbox)',
              style: textTheme.caption.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: AppSpacing.sm),
            _PodGrid(
              photos: photos,
              onOpenPhoto: (index) => _openLightbox(context, photos, index),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _openLightbox(
    BuildContext context,
    List<PodPhotoItem> photos,
    int initialIndex,
  ) {
    AppMotion.lightHaptic();
    return showDialog<void>(
      context: context,
      barrierColor: context.servioColors.background.withValues(alpha: 0.9),
      builder: (_) => _PodLightboxDialog(
        photos: photos,
        initialIndex: initialIndex,
        recipientName: pod.recipientName,
      ),
    );
  }
}

class _PodRecipientSummary extends StatelessWidget {
  const _PodRecipientSummary({required this.pod});

  final PodEvidence pod;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.successSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.success.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Diterima oleh: ${pod.recipientName}',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                pod.deliveredAtLabel,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.success),
                ),
              ),
            ],
          ),
          if (pod.notes.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              pod.notes,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _PodGrid extends StatelessWidget {
  const _PodGrid({required this.photos, required this.onOpenPhoto});

  final List<PodPhotoItem> photos;
  final ValueChanged<int> onOpenPhoto;

  @override
  Widget build(BuildContext context) {
    final rows = <List<int>>[];
    for (var i = 0; i < photos.length; i += 2) {
      rows.add([i, if (i + 1 < photos.length) i + 1]);
    }

    return Column(
      children: [
        for (var r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var c = 0; c < rows[r].length; c++) ...[
                if (c > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _PodPhotoTile(
                    index: rows[r][c],
                    totalCount: photos.length,
                    photo: photos[rows[r][c]],
                    onTap: () => onOpenPhoto(rows[r][c]),
                  ),
                ),
              ],
              if (rows[r].length == 1) const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ],
    );
  }
}

class _PodPhotoTile extends StatelessWidget {
  const _PodPhotoTile({
    required this.index,
    required this.totalCount,
    required this.photo,
    required this.onTap,
  });

  final int index;
  final int totalCount;
  final PodPhotoItem photo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 112),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colors.skyLight,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            'Foto ${index + 1}/$totalCount',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabularStyle(
                              textTheme.microLabel.copyWith(
                                color: colors.primaryBright,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        PhosphorIconsRegular.magnifyingGlassPlus,
                        size: 16,
                        color: colors.primaryBright,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ServioPhotoPreviewArt(
                    label: photo.label,
                    kind: ServioPhotoArtKind.pod,
                    height: 68,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    photo.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    photo.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PodLightboxDialog extends StatefulWidget {
  const _PodLightboxDialog({
    required this.photos,
    required this.initialIndex,
    required this.recipientName,
  });

  final List<PodPhotoItem> photos;
  final int initialIndex;
  final String recipientName;

  @override
  State<_PodLightboxDialog> createState() => _PodLightboxDialogState();
}

class _PodLightboxDialogState extends State<_PodLightboxDialog> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, widget.photos.length - 1);
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goTo(int target) {
    if (target < 0 || target >= widget.photos.length) return;
    AppMotion.selectionHaptic();
    _pageController.animateToPage(
      target,
      duration: AppMotion.fast,
      curve: AppMotion.easeFast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final activePhoto = widget.photos[_currentIndex];

    return Dialog(
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      backgroundColor: colors.surfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.heroAll,
        side: BorderSide(color: colors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Bukti POD · ${widget.recipientName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.h3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        Text(
                          '${_currentIndex + 1} / ${widget.photos.length}',
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: 'Tutup Lightbox',
                    icon: Icon(
                      PhosphorIconsRegular.x,
                      size: 22,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Flexible(
                child: SizedBox(
                  height: 250,
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: widget.photos.length,
                    onPageChanged: (index) {
                      setState(() => _currentIndex = index);
                    },
                    itemBuilder: (_, index) {
                      final item = widget.photos[index];
                      return InteractiveViewer(
                        minScale: 1.0,
                        maxScale: 3.0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: colors.surfaceSoft,
                            borderRadius: AppRadius.cardAll,
                            border: Border.all(color: colors.border),
                          ),
                          padding: AppSpacing.cardPadding,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: ServioPhotoPreviewArt(
                                  label: item.label,
                                  kind: ServioPhotoArtKind.pod,
                                  badgeText:
                                      'POD ${index + 1}/${widget.photos.length}',
                                  height: 165,
                                  showFooterLabel: true,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                item.label,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyPrimary.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                item.capturedAtLabel,
                                style: AppTypography.tabularStyle(
                                  textTheme.caption.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                activePhoto.caption,
                textAlign: TextAlign.center,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: _currentIndex > 0
                        ? () => _goTo(_currentIndex - 1)
                        : null,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: 'Foto Sebelumnya',
                    icon: Icon(
                      PhosphorIconsRegular.caretLeft,
                      color: _currentIndex > 0
                          ? colors.primaryBright
                          : colors.textDisabled,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      'Cubit atau geser untuk zoom',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                  ),
                  IconButton(
                    onPressed: _currentIndex < widget.photos.length - 1
                        ? () => _goTo(_currentIndex + 1)
                        : null,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    tooltip: 'Foto Berikutnya',
                    icon: Icon(
                      PhosphorIconsRegular.caretRight,
                      color: _currentIndex < widget.photos.length - 1
                          ? colors.primaryBright
                          : colors.textDisabled,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
