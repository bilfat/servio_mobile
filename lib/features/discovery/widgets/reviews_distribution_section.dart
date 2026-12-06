import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/review_model.dart';
import 'discovery_filter_pill.dart';

/// Reusable 5->1 rating distribution bars, star filter pills, and verified review cards.
class ReviewsDistributionSection extends StatelessWidget {
  const ReviewsDistributionSection({
    super.key,
    required this.summary,
    required this.reviews,
    this.selectedRatingFilter,
    this.onRatingFilterChanged,
    this.title = 'Ulasan Terverifikasi',
  });

  final RatingDistributionSummary summary;
  final List<ReviewItemModel> reviews;
  final int? selectedRatingFilter;
  final ValueChanged<int?>? onRatingFilterChanged;
  final String title;

  List<ReviewItemModel> get _filteredReviews {
    if (selectedRatingFilter == null) return reviews;
    return reviews
        .where((r) => r.rating == selectedRatingFilter)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final visibleReviews = _filteredReviews;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.h2.copyWith(color: colors.textPrimary),
                ),
              ),
              const StatusBadge(
                label: 'Terverifikasi',
                tone: StatusBadgeTone.success,
                icon: PhosphorIconsFill.sealCheck,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _AverageScoreBox(summary: summary),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var star = 5; star >= 1; star--) ...[
                      if (star < 5) const SizedBox(height: AppSpacing.xs),
                      _StarDistributionRow(
                        star: star,
                        count: summary.starCounts[star] ?? 0,
                        totalCount: summary.totalCount,
                        isSelected: selectedRatingFilter == star,
                        onTap: onRatingFilterChanged == null
                            ? null
                            : () => onRatingFilterChanged!(
                                  selectedRatingFilter == star ? null : star,
                                ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (onRatingFilterChanged != null) ...[
            const SizedBox(height: AppSpacing.md),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  DiscoveryFilterPill(
                    label: 'Semua',
                    selected: selectedRatingFilter == null,
                    onTap: () => onRatingFilterChanged!(null),
                  ),
                  for (var star = 5; star >= 1; star--) ...[
                    const SizedBox(width: AppSpacing.xs),
                    DiscoveryFilterPill(
                      label: '$star★',
                      selected: selectedRatingFilter == star,
                      onTap: () => onRatingFilterChanged!(star),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          if (visibleReviews.isEmpty)
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Text(
                selectedRatingFilter == null
                    ? 'Belum ada ulasan terverifikasi.'
                    : 'Belum ada ulasan dengan rating $selectedRatingFilter★.',
                textAlign: TextAlign.center,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            )
          else
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < visibleReviews.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.md),
                  _VerifiedReviewCard(review: visibleReviews[i]),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _AverageScoreBox extends StatelessWidget {
  const _AverageScoreBox({required this.summary});

  final RatingDistributionSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: colors.primaryBright.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(PhosphorIconsFill.star, size: 18, color: colors.warning),
              const SizedBox(width: AppSpacing.xs),
              Text(
                summary.totalCount > 0
                    ? summary.average.toStringAsFixed(1)
                    : '0.0',
                style: AppTypography.tabularStyle(
                  textTheme.h1.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${summary.totalCount} ulasan',
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarDistributionRow extends StatelessWidget {
  const _StarDistributionRow({
    required this.star,
    required this.count,
    required this.totalCount,
    required this.isSelected,
    this.onTap,
  });

  final int star;
  final int count;
  final int totalCount;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final ratio = totalCount > 0 ? (count / totalCount).clamp(0.0, 1.0) : 0.0;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.xsAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 24,
              child: Text(
                '$star★',
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(
                    color: isSelected
                        ? colors.primaryBright
                        : colors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: ClipRRect(
                borderRadius: AppRadius.pillAll,
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor: colors.surfaceSoft,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isSelected ? colors.primaryBright : colors.warning,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              width: 24,
              child: Text(
                '$count',
                textAlign: TextAlign.end,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerifiedReviewCard extends StatelessWidget {
  const _VerifiedReviewCard({required this.review});

  final ReviewItemModel review;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  review.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.star,
                    size: 14,
                    color: colors.warning,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    '${review.rating}',
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Order ${review.orderDateLabel} · Ulasan ${review.reviewDateLabel}',
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            review.comment,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (review.hasReply) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.xsAll,
                border: Border.all(
                  color: colors.primaryBright.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balasan ${review.replyAuthor ?? 'Mitra Resmi'}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.primaryBright,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    review.replyText!,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
