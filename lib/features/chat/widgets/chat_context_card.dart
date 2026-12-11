import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/widgets/catalog_hero_visual.dart';
import '../models/chat_models.dart';

/// Interactive context card supporting 6 Servio domains (`CUST-23` / `WORK-04`).
class ChatContextCard extends StatelessWidget {
  const ChatContextCard({
    super.key,
    required this.payload,
    this.isFloatingBar = false,
    this.onViewTarget,
    this.onSendContext,
    this.onDismiss,
  });

  final ChatContextPayload payload;
  final bool isFloatingBar;
  final VoidCallback? onViewTarget;
  final VoidCallback? onSendContext;
  final VoidCallback? onDismiss;

  IconData get _icon => switch (payload.type) {
    ChatContextType.catalogBarang => PhosphorIconsFill.package,
    ChatContextType.catalogJasa => PhosphorIconsFill.wrench,
    ChatContextType.orderBarang => PhosphorIconsFill.shoppingBag,
    ChatContextType.orderJasa => PhosphorIconsFill.clipboardText,
    ChatContextType.warrantyBarang ||
    ChatContextType.warrantyJasa => PhosphorIconsFill.shieldCheck,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: isFloatingBar ? colors.skyLight : colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: isFloatingBar
              ? colors.primaryBright.withValues(alpha: 0.4)
              : colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icon, size: 18, color: colors.primaryBright),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        payload.type.badgeLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (payload.statusLabel != null)
                      Flexible(
                        child: StatusBadge(
                          label: payload.statusLabel!,
                          tone: StatusBadgeTone.info,
                          compact: true,
                        ),
                      ),
                    if (isFloatingBar && onDismiss != null)
                      IconButton(
                        onPressed: onDismiss,
                        tooltip: 'Tutup Konteks',
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                        icon: Icon(
                          PhosphorIconsBold.x,
                          size: 16,
                          color: colors.textMuted,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: (payload.thumbnailUrl != null &&
                        CatalogHeroVisual.isImageUrl(payload.thumbnailUrl!))
                    ? ClipRRect(
                        borderRadius: AppRadius.inputAll,
                        child: Image.network(
                          payload.thumbnailUrl!.trim(),
                          width: 52,
                          height: 52,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => ServioPhotoPreviewArt(
                            label: payload.title,
                            kind: switch (payload.type) {
                              ChatContextType.warrantyBarang ||
                              ChatContextType.warrantyJasa =>
                                ServioPhotoArtKind.damage,
                              ChatContextType.catalogJasa ||
                              ChatContextType.orderJasa =>
                                ServioPhotoArtKind.after,
                              ChatContextType.catalogBarang ||
                              ChatContextType.orderBarang =>
                                ServioPhotoArtKind.before,
                            },
                            height: 52,
                          ),
                        ),
                      )
                    : ServioPhotoPreviewArt(
                        label: payload.title,
                        kind: switch (payload.type) {
                          ChatContextType.warrantyBarang ||
                          ChatContextType.warrantyJasa =>
                            ServioPhotoArtKind.damage,
                          ChatContextType.catalogJasa ||
                          ChatContextType.orderJasa => ServioPhotoArtKind.after,
                          ChatContextType.catalogBarang ||
                          ChatContextType.orderBarang =>
                            ServioPhotoArtKind.before,
                        },
                        height: 52,
                      ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payload.title,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payload.subtitle,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      payload.type.defaultSummary,
                      style: textTheme.microLabel.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                    if (payload.priceLabel != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        payload.priceLabel!,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                if (onViewTarget != null)
                  isFloatingBar
                      ? ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 120),
                          child: ServioButton.outline(
                            label: payload.type.defaultCtaLabel,
                            isExpanded: false,
                            onPressed: onViewTarget,
                          ),
                        )
                      : SizedBox(
                          width: double.infinity,
                          child: ServioButton.outline(
                            label: payload.type.defaultCtaLabel,
                            onPressed: onViewTarget,
                          ),
                        ),
                if (isFloatingBar && onSendContext != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 165),
                    child: ServioButton.primary(
                      label: 'Kirim Kartu Ini',
                      isExpanded: false,
                      onPressed: onSendContext,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
