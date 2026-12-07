import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'glass_container.dart';
import 'servio_button.dart';
import 'status_badge.dart';

/// Unified Shopee-style Card 1 combining Active Timeline (`>`) + Hairline Divider + Address block.
class OrderTimelineAddressCard extends StatelessWidget {
  const OrderTimelineAddressCard({
    super.key,
    required this.activeStatusTitle,
    required this.activeStatusDescription,
    required this.statusIcon,
    required this.onOpenFullTimeline,
    required this.addressChild,
    this.statusTone = StatusBadgeTone.primary,
    this.stageLabel,
    this.headerExtraBadge,
    this.statusExtraWidget,
    this.timelineExpandHint = 'Semua',
  });

  final String activeStatusTitle;
  final String activeStatusDescription;
  final IconData statusIcon;
  final StatusBadgeTone statusTone;
  final String? stageLabel;
  final Widget? headerExtraBadge;
  final Widget? statusExtraWidget;
  final VoidCallback onOpenFullTimeline;
  final String timelineExpandHint;
  final Widget addressChild;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, statusTone);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: AppRadius.cardAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const Key('order_timeline_expand_tap'),
                onTap: () {
                  AppMotion.lightHaptic();
                  onOpenFullTimeline();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: AppSpacing.cardPadding,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.background,
                            borderRadius: AppRadius.inputAll,
                            border: Border.all(
                              color: palette.foreground.withValues(alpha: 0.28),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            statusIcon,
                            size: 20,
                            color: palette.foreground,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (stageLabel != null ||
                                  headerExtraBadge != null) ...[
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (stageLabel != null)
                                      StatusBadge(
                                        label: stageLabel!,
                                        tone: statusTone,
                                        compact: true,
                                      ),
                                    if (headerExtraBadge != null)
                                      headerExtraBadge!,
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                              ],
                              Text(
                                activeStatusTitle,
                                style: textTheme.h3.copyWith(
                                  color: colors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                activeStatusDescription,
                                style: textTheme.bodySecondary.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (timelineExpandHint.isNotEmpty) ...[
                                Text(
                                  timelineExpandHint,
                                  style: textTheme.caption.copyWith(
                                    color: colors.primaryBright,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 2),
                              ],
                              Icon(
                                PhosphorIconsRegular.caretRight,
                                size: 18,
                                color: colors.primaryBright,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (statusExtraWidget != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: statusExtraWidget!,
              ),
            Divider(height: 1, thickness: 1, color: colors.border),
            Padding(
              padding: AppSpacing.cardPadding,
              child: addressChild,
            ),
          ],
        ),
      ),
    );
  }
}

/// Flush-right tabular price row: left-aligned label (`Expanded`) + right-aligned price (`TextAlign.end`).
class ShopeePriceRow extends StatelessWidget {
  const ShopeePriceRow({
    super.key,
    required this.label,
    required this.value,
    this.isBold = false,
    this.isTabular = true,
    this.valueColor,
    this.labelColor,
    this.valueStyle,
    this.labelStyle,
    this.bottomPadding = AppSpacing.xs,
  });

  final String label;
  final String value;
  final bool isBold;
  final bool isTabular;
  final Color? valueColor;
  final Color? labelColor;
  final TextStyle? valueStyle;
  final TextStyle? labelStyle;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final resolvedLabelStyle =
        labelStyle ??
        (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary).copyWith(
          color: labelColor ??
              (isBold ? colors.textPrimary : colors.textSecondary),
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
        );

    final baseValueStyle =
        valueStyle ??
        (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary).copyWith(
          color: valueColor ?? colors.textPrimary,
          fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
        );

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.start,
              style: resolvedLabelStyle,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 168),
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: isTabular ? 1 : 2,
              overflow: TextOverflow.ellipsis,
              style: isTabular
                  ? AppTypography.tabularStyle(baseValueStyle)
                  : baseValueStyle,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom CTA bar wrapper for [FocusedPageScaffold.bottomBar] supporting 1–2 actions.
class StickyBottomActionBar extends StatelessWidget {
  const StickyBottomActionBar({
    super.key,
    this.primaryLabel,
    this.primaryIcon,
    this.onPrimaryPressed,
    this.isPrimaryLoading = false,
    this.useBrandGradient = false,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondaryPressed,
    this.isSecondaryLoading = false,
  });

  final String? primaryLabel;
  final IconData? primaryIcon;
  final VoidCallback? onPrimaryPressed;
  final bool isPrimaryLoading;
  final bool useBrandGradient;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondaryPressed;
  final bool isSecondaryLoading;

  @override
  Widget build(BuildContext context) {
    final hasPrimary = primaryLabel != null && primaryLabel!.isNotEmpty;
    final hasSecondary = secondaryLabel != null && secondaryLabel!.isNotEmpty;

    if (!hasPrimary && !hasSecondary) {
      return const SizedBox.shrink();
    }

    final primaryButton = hasPrimary
        ? ServioButton.primary(
            label: primaryLabel!,
            icon: primaryIcon,
            onPressed: onPrimaryPressed,
            isLoading: isPrimaryLoading,
            useBrandGradient: useBrandGradient,
          )
        : null;

    final secondaryButton = hasSecondary
        ? ServioButton.outline(
            label: secondaryLabel!,
            icon: secondaryIcon,
            onPressed: onSecondaryPressed,
            isLoading: isSecondaryLoading,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: (primaryButton != null && secondaryButton != null)
          ? Row(
              children: [
                Expanded(child: secondaryButton),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: primaryButton),
              ],
            )
          : (primaryButton ?? secondaryButton!),
    );
  }
}
