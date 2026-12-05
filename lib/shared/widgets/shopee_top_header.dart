import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Shopee-style Customer top bar: Search (+ AI Camera), Cart badge, Chat badge, GPS location row.
class ShopeeTopHeader extends StatelessWidget {
  const ShopeeTopHeader({
    super.key,
    required this.locationLabel,
    required this.cartCount,
    required this.chatUnreadCount,
    required this.onSearchTap,
    required this.onAiCameraTap,
    required this.onCartTap,
    required this.onChatTap,
    required this.onLocationTap,
    this.searchPlaceholder = 'Cari servis AC, sparepart...',
  });

  final String locationLabel;
  final int cartCount;
  final int chatUnreadCount;
  final VoidCallback onSearchTap;
  final VoidCallback onAiCameraTap;
  final VoidCallback onCartTap;
  final VoidCallback onChatTap;
  final VoidCallback onLocationTap;
  final String searchPlaceholder;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Material(
      color: colors.background,
      child: Container(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.border)),
        ),
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _SearchPill(
                        placeholder: searchPlaceholder,
                        onSearchTap: onSearchTap,
                        onAiCameraTap: onAiCameraTap,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _HeaderBadgeIconButton(
                      icon: PhosphorIconsRegular.shoppingCartSimple,
                      count: cartCount,
                      tooltip: 'Keranjang',
                      onTap: onCartTap,
                    ),
                    _HeaderBadgeIconButton(
                      icon: PhosphorIconsRegular.chatCircleText,
                      count: chatUnreadCount,
                      tooltip: 'Chat',
                      onTap: onChatTap,
                    ),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: InkWell(
                    onTap: onLocationTap,
                    borderRadius: AppRadius.xsAll,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1.0,
                      heightFactor: 1.0,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs + 2,
                          horizontal: AppSpacing.xs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              PhosphorIconsFill.mapPin,
                              size: 14,
                              color: colors.primaryBright,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                locationLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.servioText.caption.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              PhosphorIconsRegular.caretDown,
                              size: 14,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchPill extends StatelessWidget {
  const _SearchPill({
    required this.placeholder,
    required this.onSearchTap,
    required this.onAiCameraTap,
  });

  final String placeholder;
  final VoidCallback onSearchTap;
  final VoidCallback onAiCameraTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onSearchTap,
              borderRadius: AppRadius.pillAll,
              child: Padding(
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: Row(
                  children: [
                    Icon(PhosphorIconsRegular.magnifyingGlass, size: 18, color: colors.textMuted),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        placeholder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.servioText.bodySecondary.copyWith(color: colors.textMuted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: onAiCameraTap,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            tooltip: 'Diagnosa Kamera AI',
            icon: Icon(PhosphorIconsRegular.camera, size: 20, color: colors.primaryBright),
          ),
        ],
      ),
    );
  }
}

class _HeaderBadgeIconButton extends StatelessWidget {
  const _HeaderBadgeIconButton({
    required this.icon,
    required this.count,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return IconButton(
      onPressed: onTap,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      tooltip: tooltip,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon, size: 22, color: colors.textPrimary),
          if (count > 0)
            Positioned(
              top: -6,
              right: -8,
              child: Container(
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
              ),
            ),
        ],
      ),
    );
  }
}
