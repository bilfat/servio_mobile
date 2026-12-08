import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/after_sales_constants.dart';

/// Interactive 1–5 star rating row with `48dp` minimum touch targets.
class ReviewStarRow extends StatelessWidget {
  const ReviewStarRow({
    super.key,
    required this.rating,
    this.onChanged,
    this.tooltipPrefix = 'Bintang',
    this.readOnly = false,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final String tooltipPrefix;
  final bool readOnly;

  String get ratingLabel => switch (rating) {
    1 => 'Sangat Kurang',
    2 => 'Kurang Memuaskan',
    3 => 'Cukup Baik',
    4 => 'Memuaskan',
    5 => 'Sangat Puas',
    _ => 'Pilih 1–5 Bintang',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.start,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                onPressed: readOnly || onChanged == null
                    ? null
                    : () {
                        AppMotion.selectionHaptic();
                        onChanged!(star);
                      },
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: tooltipPrefix == 'Bintang'
                    ? 'Bintang $star'
                    : '$tooltipPrefix $star',
                icon: Icon(
                  star <= rating
                      ? PhosphorIconsFill.star
                      : PhosphorIconsRegular.star,
                  size: 26,
                  color: star <= rating ? colors.warning : colors.border,
                ),
              ),
          ],
        ),
        Text(
          rating >= 1 ? '$rating/5 · $ratingLabel' : ratingLabel,
          style: AppTypography.tabularStyle(
            textTheme.caption.copyWith(
              color: rating >= 1 ? colors.primaryBright : colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

/// 7 preset review tags matching Web `PRESET_TAGS`.
class ReviewPresetTagSelector extends StatelessWidget {
  const ReviewPresetTagSelector({
    super.key,
    required this.selectedTags,
    this.onToggle,
    this.readOnly = false,
  });

  final List<String> selectedTags;
  final ValueChanged<String>? onToggle;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tags = readOnly ? selectedTags : AfterSalesConstants.reviewPresetTags;
    if (tags.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final tag in tags)
          _PresetTagPill(
            label: tag,
            selected: selectedTags.contains(tag),
            readOnly: readOnly,
            onTap: readOnly || onToggle == null ? null : () => onToggle!(tag),
            colors: colors,
            textTheme: textTheme,
          ),
      ],
    );
  }
}

class _PresetTagPill extends StatelessWidget {
  const _PresetTagPill({
    required this.label,
    required this.selected,
    required this.readOnly,
    required this.onTap,
    required this.colors,
    required this.textTheme,
  });

  final String label;
  final bool selected;
  final bool readOnly;
  final VoidCallback? onTap;
  final ServioColorTokens colors;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final isHighlighted = !readOnly && selected;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs + 2,
        ),
        decoration: BoxDecoration(
          color: isHighlighted ? colors.skyLight : colors.surfaceSoft,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isHighlighted ? colors.primaryBright : colors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isHighlighted) ...[
              Icon(
                PhosphorIconsBold.check,
                size: 14,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                style: textTheme.caption.copyWith(
                  color: isHighlighted
                      ? colors.primaryBright
                      : colors.textPrimary,
                  fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visual photo thumbnail preview strip (max 3 photos).
class ReviewPhotoThumbnailGrid extends StatelessWidget {
  const ReviewPhotoThumbnailGrid({
    super.key,
    required this.photoLabels,
    this.onAddPhoto,
    this.onRemoveAt,
    this.maxPhotos = 3,
  });

  final List<String> photoLabels;
  final VoidCallback? onAddPhoto;
  final ValueChanged<int>? onRemoveAt;
  final int maxPhotos;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < photoLabels.length; i++)
          Container(
            width: 82,
            height: 82,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.sky),
            ),
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        PhosphorIconsDuotone.image,
                        size: 26,
                        color: colors.primaryBright,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        photoLabels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onRemoveAt != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: InkWell(
                      onTap: () => onRemoveAt!(i),
                      borderRadius: AppRadius.pillAll,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: colors.error,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: const Icon(
                          PhosphorIconsBold.x,
                          size: 10,
                          color: ServioColorTokens.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (onAddPhoto != null && photoLabels.length < maxPhotos)
          InkWell(
            onTap: onAddPhoto,
            borderRadius: AppRadius.inputAll,
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PhosphorIconsRegular.camera,
                    size: 22,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '+ Foto (${photoLabels.length}/$maxPhotos)',
                    style: textTheme.microLabel.copyWith(
                      color: colors.primaryBright,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Official Business Reply display card for submitted reviews.
class ReviewBusinessReplyCard extends StatelessWidget {
  const ReviewBusinessReplyCard({
    super.key,
    required this.partnerName,
    required this.replyText,
    this.replyAtLabel,
  });

  final String partnerName;
  final String replyText;
  final String? replyAtLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.sky.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.chatCircleText,
                    size: 16,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Balasan Resmi $partnerName',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (replyAtLabel != null && replyAtLabel!.isNotEmpty)
                Text(
                  replyAtLabel!,
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            replyText,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Displays `orderedAtLabel` and `submittedAtLabel` timestamps cleanly.
class ReviewTimestampsStrip extends StatelessWidget {
  const ReviewTimestampsStrip({
    super.key,
    required this.orderedAtLabel,
    this.submittedAtLabel,
  });

  final String orderedAtLabel;
  final String? submittedAtLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.xs,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIconsRegular.calendarBlank,
                size: 14,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  'Tanggal Order: $orderedAtLabel',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (submittedAtLabel != null && submittedAtLabel!.isNotEmpty)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 14,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    'Tanggal Ulasan: $submittedAtLabel',
                    style: textTheme.caption.copyWith(
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
