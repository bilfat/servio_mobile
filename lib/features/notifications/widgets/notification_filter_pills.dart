import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/notification_models.dart';

/// Four horizontal filter pills for `CustomerNotificationsScreen` (`CUST-22`).
class NotificationFilterPills extends StatelessWidget {
  const NotificationFilterPills({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final NotificationCategory? selected;
  final ValueChanged<NotificationCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    final items = <(NotificationCategory?, String)>[
      (null, 'Semua'),
      for (final cat in NotificationCategory.values) (cat, cat.labelId),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _FilterPill(
              label: items[i].$2,
              isSelected: selected == items[i].$1,
              onTap: () => onSelected(items[i].$1),
            ),
            if (i < items.length - 1) const SizedBox(width: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surfaceCard,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isSelected ? colors.primary : colors.border,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          style: textTheme.caption.copyWith(
            color: isSelected ? ServioColorTokens.onPrimary : colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
