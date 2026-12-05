import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/date_formatter.dart';
import 'status_badge.dart';

/// Pill-shaped countdown timer badge enforcing `TabularFigures` (`design.md` Section 4).
class CountdownTimerPill extends StatelessWidget {
  const CountdownTimerPill({
    super.key,
    required this.remainingSeconds,
    this.prefixLabel,
    this.icon = PhosphorIconsRegular.clockCountdown,
    this.tone = StatusBadgeTone.warning,
  });

  final int remainingSeconds;
  final String? prefixLabel;
  final IconData? icon;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = StatusBadge.resolveToneColors(context.servioColors, tone);
    final formatted = _formatDuration(remainingSeconds);
    final displayText = prefixLabel == null || prefixLabel!.isEmpty
        ? formatted
        : '$prefixLabel $formatted';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: palette.foreground),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              displayText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabularStyle(
                context.servioText.microLabel.copyWith(
                  color: palette.foreground,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    if (safe < 3600) {
      return DateFormatter.formatCountdown(safe);
    }
    final hours = (safe ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (safe % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }
}
