import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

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
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final titleRow = Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: ServioColorTokens.onPrimary.withValues(alpha: 0.18),
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: ServioColorTokens.onPrimary.withValues(alpha: 0.28),
            ),
          ),
          alignment: Alignment.center,
          child: const Icon(
            PhosphorIconsFill.sparkle,
            size: 18,
            color: ServioColorTokens.onPrimary,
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
                style: textTheme.h3.copyWith(
                  color: ServioColorTokens.onPrimary,
                ),
              ),
              Text(
                activeDeviceCategory != null
                    ? 'Konteks: $activeDeviceCategory'
                    : 'Diagnosa Foto, Video & Audio',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: ServioColorTokens.onPrimary.withValues(alpha: 0.86),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: ServioColorTokens.onPrimary.withValues(alpha: 0.16),
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: ServioColorTokens.onPrimary.withValues(alpha: 0.26),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        'Model AI Siap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel.copyWith(
                          color: ServioColorTokens.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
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
        style: TextButton.styleFrom(
          foregroundColor: ServioColorTokens.onPrimary,
          backgroundColor: ServioColorTokens.onPrimary.withValues(alpha: 0.16),
          side: BorderSide(
            color: ServioColorTokens.onPrimary.withValues(alpha: 0.28),
          ),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.inputAll),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
        ),
        icon: const Icon(
          PhosphorIconsRegular.arrowCounterClockwise,
          size: 16,
        ),
        label: const Text('Konsultasi Baru'),
      ),
    );

    return Container(
      key: const ValueKey('ai_studio_gradient_header'),
      decoration: BoxDecoration(
        gradient: ServioColorTokens.aiStudioGradient,
        borderRadius: AppRadius.cardAll,
        boxShadow: AppShadows.md(isDark),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm + 2,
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
