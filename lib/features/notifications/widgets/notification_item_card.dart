import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/notification_models.dart';

/// Individual notification card with unread indicator dot & category icon (`CUST-22`).
class NotificationItemCard extends StatelessWidget {
  const NotificationItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  final CustomerNotificationItem item;
  final VoidCallback onTap;

  IconData get _icon => switch (item.category) {
    NotificationCategory.orderUpdate => PhosphorIconsFill.wrench,
    NotificationCategory.warrantySpay => PhosphorIconsFill.shieldCheck,
    NotificationCategory.maintenancePromo => PhosphorIconsFill.sparkle,
  };

  StatusBadgeTone get _tone => switch (item.category) {
    NotificationCategory.orderUpdate => StatusBadgeTone.primary,
    NotificationCategory.warrantySpay => StatusBadgeTone.warning,
    NotificationCategory.maintenancePromo => StatusBadgeTone.info,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, _tone);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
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
              ),
              alignment: Alignment.center,
              child: Icon(_icon, size: 20, color: palette.foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          style: textTheme.bodyPrimary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: item.isRead
                                ? FontWeight.w500
                                : FontWeight.w700,
                          ),
                        ),
                      ),
                      if (!item.isRead) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colors.secondary,
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.summary,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          item.timestampLabel,
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        if (item.badgeLabel != null)
                          StatusBadge(
                            label: item.badgeLabel!,
                            tone: _tone,
                            compact: true,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
