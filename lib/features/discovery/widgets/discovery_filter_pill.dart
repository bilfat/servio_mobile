import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Reusable 48dp+ filter/tab pill with vertically centered label and theme tokens.
class DiscoveryFilterPill extends StatelessWidget {
  const DiscoveryFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingBadge,
    this.domainId,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final String? trailingBadge;
  final String? domainId;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final domainPalette = domainId != null
        ? ServioDomainPalette.resolve(colors, domainId!)
        : null;

    final bgColor = selected
        ? (domainPalette?.background ?? colors.sky)
        : colors.surfaceCard;
    final fgColor = selected
        ? (domainPalette?.foreground ?? colors.primaryBright)
        : colors.textPrimary;
    final iconColor = selected
        ? fgColor
        : (domainPalette?.foreground ?? colors.textPrimary);
    final borderColor = selected
        ? (domainPalette?.foreground.withValues(alpha: 0.45) ??
            colors.primaryBright.withValues(alpha: 0.45))
        : (domainPalette?.border ?? colors.border);
    final badgeBg = selected
        ? (domainPalette?.foreground.withValues(alpha: 0.14) ??
            colors.primaryBright.withValues(alpha: 0.14))
        : colors.surfaceSoft;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        widthFactor: 1.0,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.pillAll,
          child: Ink(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: borderColor),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadius.pillAll,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Center(
                    widthFactor: 1.0,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, size: 15, color: iconColor),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: fgColor,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        if (trailingBadge != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs + 2,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeBg,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              trailingBadge!,
                              style: AppTypography.tabularStyle(
                                textTheme.microLabel.copyWith(color: fgColor),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
