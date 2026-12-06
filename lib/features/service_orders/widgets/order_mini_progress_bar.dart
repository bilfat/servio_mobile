import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Compact 4-stage mini progress stepper shared across service and product order cards.
class OrderMiniProgressBar extends StatelessWidget {
  const OrderMiniProgressBar({
    super.key,
    required this.currentStep,
    required this.labels,
    required this.accentColor,
    this.isCancelled = false,
  }) : assert(labels.length == 4, 'OrderMiniProgressBar requires exactly 4 labels.');

  /// Active stage in `1..4`.
  final int currentStep;

  /// Four stage labels rendered beneath the 4 dots.
  final List<String> labels;

  /// Semantic status accent color for active/completed nodes and connectors.
  final Color accentColor;

  /// Whether the order is cancelled, rendering the active node with error styling.
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final clampedStep = currentStep.clamp(1, 4);
    final effectiveAccent = isCancelled ? colors.error : accentColor;
    final isAllCompleted = !isCancelled && clampedStep >= 4;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(
          color: effectiveAccent.withValues(alpha: 0.16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            child: Row(
              children: [
                for (var i = 0; i < 4; i++) ...[
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: (i + 1) <= clampedStep && !isCancelled
                              ? effectiveAccent
                              : colors.border,
                          borderRadius: AppRadius.pillAll,
                        ),
                      ),
                    ),
                  _ProgressDot(
                    isCompleted: isAllCompleted || (!isCancelled && (i + 1) < clampedStep),
                    isCurrent: !isAllCompleted && (i + 1) == clampedStep,
                    accentColor: effectiveAccent,
                    isCancelled: isCancelled && (i + 1) == clampedStep,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels[i],
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: textTheme.microLabel.copyWith(
                          color: (i + 1) == clampedStep
                              ? effectiveAccent
                              : (i + 1) < clampedStep && !isCancelled
                                  ? colors.textSecondary
                                  : colors.textMuted,
                          fontWeight: (i + 1) == clampedStep
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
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

class _ProgressDot extends StatelessWidget {
  const _ProgressDot({
    required this.isCompleted,
    required this.isCurrent,
    required this.accentColor,
    required this.isCancelled,
  });

  final bool isCompleted;
  final bool isCurrent;
  final Color accentColor;
  final bool isCancelled;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    if (isCancelled) {
      return Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: colors.errorSubtle,
          shape: BoxShape.circle,
          border: Border.all(color: colors.error, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Icon(
          PhosphorIconsBold.x,
          size: 8,
          color: colors.error,
        ),
      );
    }

    if (isCompleted) {
      return Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: accentColor,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Icon(
          PhosphorIconsBold.check,
          size: 8,
          color: ServioColorTokens.onPrimary,
        ),
      );
    }

    if (isCurrent) {
      return Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: accentColor.withValues(alpha: 0.16),
          shape: BoxShape.circle,
          border: Border.all(color: accentColor, width: 1.8),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: accentColor,
            shape: BoxShape.circle,
          ),
        ),
      );
    }

    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        shape: BoxShape.circle,
        border: Border.all(color: colors.border, width: 1.5),
      ),
    );
  }
}
