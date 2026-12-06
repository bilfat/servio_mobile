import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../models/product_order_models.dart';

/// Chronological shipment manifest timeline (`CUST-19` & `CUST-20`).
class ShipmentManifestTimeline extends StatelessWidget {
  const ShipmentManifestTimeline({
    super.key,
    required this.checkpoints,
    this.title = 'Riwayat Manifest Pengiriman',
  });

  final List<ShipmentCheckpoint> checkpoints;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final chronological = checkpoints.reversed.toList(growable: false);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.mapTrifold,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (chronological.isEmpty)
            Text(
              'Belum ada riwayat perjalanan tercatat.',
              style: textTheme.bodySecondary.copyWith(color: colors.textMuted),
            )
          else
            for (var i = 0; i < chronological.length; i++)
              _ManifestNodeRow(
                checkpoint: chronological[i],
                isLatest: i == 0,
                isLast: i == chronological.length - 1,
              ),
        ],
      ),
    );
  }
}

class _ManifestNodeRow extends StatelessWidget {
  const _ManifestNodeRow({
    required this.checkpoint,
    required this.isLatest,
    required this.isLast,
  });

  final ShipmentCheckpoint checkpoint;
  final bool isLatest;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isDone = checkpoint.isCompleted;
    final dotColor = isDone
        ? (isLatest ? colors.primaryBright : colors.success)
        : colors.textMuted;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: isDone
                        ? dotColor.withValues(alpha: 0.16)
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(color: dotColor, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    isDone
                        ? PhosphorIconsFill.circle
                        : PhosphorIconsRegular.clock,
                    size: 9,
                    color: dotColor,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: colors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    checkpoint.title,
                    style: textTheme.bodySecondary.copyWith(
                      color: isDone ? colors.textPrimary : colors.textSecondary,
                      fontWeight: isLatest ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    checkpoint.location,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    checkpoint.timestampLabel,
                    style: AppTypography.tabularStyle(
                      textTheme.microLabel.copyWith(color: colors.textMuted),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
