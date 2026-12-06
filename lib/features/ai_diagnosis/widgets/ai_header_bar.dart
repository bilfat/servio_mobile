import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';

/// Header bar for `AiDiscoveryTab` displaying title, active device context, and reset action.
class AiHeaderBar extends StatelessWidget {
  const AiHeaderBar({
    super.key,
    required this.activeDeviceCategory,
    required this.onResetTap,
  });

  final String? activeDeviceCategory;
  final VoidCallback onResetTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final titleRow = Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.xsAll,
          ),
          alignment: Alignment.center,
          child: Icon(
            PhosphorIconsFill.sparkle,
            size: 18,
            color: colors.primaryBright,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tanya AI Servio',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              Text(
                activeDeviceCategory != null
                    ? 'Konteks: $activeDeviceCategory'
                    : 'Diagnosa Foto, Video & Audio',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              const StatusBadge(
                label: 'Model AI Siap',
                tone: StatusBadgeTone.success,
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );

    final resetButton = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: TextButton.icon(
        onPressed: onResetTap,
        icon: const Icon(
          PhosphorIconsRegular.arrowCounterClockwise,
          size: 16,
        ),
        label: const Text('Konsultasi Baru'),
      ),
    );

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 340 || textScale > 1.15;
          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleRow,
                const SizedBox(height: AppSpacing.xs),
                resetButton,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: titleRow),
              const SizedBox(width: AppSpacing.xs),
              resetButton,
            ],
          );
        },
      ),
    );
  }
}
