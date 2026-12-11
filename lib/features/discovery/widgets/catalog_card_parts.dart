import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Card title — Sora so the listing name separates from body copy at a glance.
class CatalogCardTitle extends StatelessWidget {
  const CatalogCardTitle({super.key, required this.text, this.maxLines = 2});

  final String text;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: context.servioText.h3.copyWith(
        color: context.servioColors.textPrimary,
        fontWeight: FontWeight.w600,
        height: 1.3,
      ),
    );
  }
}

/// Small tinted identity strip: verified provider or merchant behind the listing.
class CatalogCardIdentity extends StatelessWidget {
  const CatalogCardIdentity({
    super.key,
    required this.name,
    required this.icon,
    this.trailingText,
    this.onTap,
    this.verified = true,
  });

  final String name;
  final IconData icon;

  /// Optional muted detail shown after the name (city, category, etc.).
  final String? trailingText;
  final VoidCallback? onTap;

  /// Shows the seal-check glyph that marks a Servio-verified partner.
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final accent = isDark ? colors.primaryBright : colors.primary;
    final tint = accent.withValues(alpha: isDark ? 0.16 : 0.08);

    final content = Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
          child: Icon(icon, size: 12, color: accent),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.servioText.caption.copyWith(
              color: onTap != null ? accent : colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (verified) ...[
          const SizedBox(width: 3),
          Icon(PhosphorIconsFill.sealCheck, size: 12, color: accent),
        ],
        if (trailingText != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              trailingText!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.servioText.caption.copyWith(
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ],
    );

    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.xsAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: content,
      ),
    );
  }
}

/// Rating + social proof line, kept on its own row so it never competes with the
/// title for attention.
class CatalogCardRating extends StatelessWidget {
  const CatalogCardRating({
    super.key,
    required this.rating,
    required this.reviewCount,
    this.emptyLabel = 'Belum ada ulasan',
    this.suffixIcon,
    this.suffixText,
  });

  final double rating;
  final int reviewCount;
  final String emptyLabel;

  /// Optional trailing detail icon (clock, distance pin, ...).
  final IconData? suffixIcon;

  /// Optional trailing detail label.
  final String? suffixText;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final hasRating = rating > 0;

    return Row(
      children: [
        Icon(
          PhosphorIconsFill.star,
          size: 13,
          color: hasRating ? colors.warning : colors.textDisabled,
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            hasRating ? rating.toStringAsFixed(1) : '—',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabularStyle(
              context.servioText.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            hasRating ? '($reviewCount ulasan)' : emptyLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.servioText.caption.copyWith(
              color: colors.textMuted,
            ),
          ),
        ),
        if (suffixText != null) ...[
          const SizedBox(width: AppSpacing.xs),
          if (suffixIcon != null)
            Icon(suffixIcon, size: 11, color: colors.textMuted),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              suffixText!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.servioText.caption.copyWith(
                color: colors.textMuted,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Hairline divider that separates metadata from the price footer.
class CatalogCardDivider extends StatelessWidget {
  const CatalogCardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      color: context.servioColors.border,
    );
  }
}

/// Price footer with the optional add-to-cart action on the trailing edge.
class CatalogCardPriceFooter extends StatelessWidget {
  const CatalogCardPriceFooter({
    super.key,
    required this.priceLabel,
    this.priceCaption,
    this.action,
  });

  final String priceLabel;

  /// Small label above the price (e.g. `Mulai dari`).
  final String? priceCaption;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (priceCaption != null)
                Text(
                  priceCaption!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.servioText.microLabel.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.2,
                  ),
                ),
              Text(
                priceLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tabularStyle(
                  context.servioText.bodyPrimary.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: AppSpacing.xs),
          action!,
        ],
      ],
    );
  }
}
