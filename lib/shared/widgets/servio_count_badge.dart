import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Telegram-style notification count pill or indicator dot (`design.md` 7).
class ServioCountBadge extends StatelessWidget {
  const ServioCountBadge({
    super.key,
    required this.count,
    this.showDot = false,
  });

  final int count;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    if (count > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
        decoration: BoxDecoration(
          color: ServioColorTokens.badgeAlert,
          borderRadius: AppRadius.pillAll,
        ),
        alignment: Alignment.center,
        child: Text(
          count > 99 ? '99+' : '$count',
          maxLines: 1,
          style: context.servioText.microLabel.copyWith(
            color: ServioColorTokens.onPrimary,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      );
    }

    if (showDot) {
      return const DecoratedBox(
        decoration: BoxDecoration(
          color: ServioColorTokens.badgeAlert,
          shape: BoxShape.circle,
        ),
        child: SizedBox(width: 8, height: 8),
      );
    }

    return const SizedBox.shrink();
  }
}
