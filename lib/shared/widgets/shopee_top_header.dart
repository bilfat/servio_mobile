import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'servio_count_badge.dart';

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
    this.cartIconKey,
    this.cartBounceListenable,
    this.showSearch = true,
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
  final GlobalKey? cartIconKey;
  final ValueListenable<int>? cartBounceListenable;

  /// When `false` the search pill is dropped and the location line takes the
  /// full header width. Used on Home, where browsing beats searching.
  final bool showSearch;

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
                    if (showSearch) ...[
                      Expanded(
                        child: _SearchPill(
                          placeholder: searchPlaceholder,
                          onSearchTap: onSearchTap,
                          onAiCameraTap: onAiCameraTap,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ] else
                      const Spacer(),
                    _BouncingCartIconButton(
                      iconKey: cartIconKey,
                      bounceListenable: cartBounceListenable,
                      count: cartCount,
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

class _BouncingCartIconButton extends StatefulWidget {
  const _BouncingCartIconButton({
    required this.iconKey,
    required this.bounceListenable,
    required this.count,
    required this.onTap,
  });

  final GlobalKey? iconKey;
  final ValueListenable<int>? bounceListenable;
  final int count;
  final VoidCallback onTap;

  @override
  State<_BouncingCartIconButton> createState() =>
      _BouncingCartIconButtonState();
}

class _BouncingCartIconButtonState extends State<_BouncingCartIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.24)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.24, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 55,
      ),
    ]).animate(_controller);
    widget.bounceListenable?.addListener(_handleBounce);
  }

  @override
  void didUpdateWidget(covariant _BouncingCartIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bounceListenable != widget.bounceListenable) {
      oldWidget.bounceListenable?.removeListener(_handleBounce);
      widget.bounceListenable?.addListener(_handleBounce);
    }
  }

  @override
  void dispose() {
    widget.bounceListenable?.removeListener(_handleBounce);
    _controller.dispose();
    super.dispose();
  }

  void _handleBounce() {
    if (!mounted || AppMotion.shouldReduceMotion(context)) {
      return;
    }
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: KeyedSubtree(
        key: widget.iconKey,
        child: _HeaderBadgeIconButton(
          icon: PhosphorIconsRegular.shoppingCartSimple,
          count: widget.count,
          tooltip: 'Keranjang',
          onTap: widget.onTap,
        ),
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
              child: ServioCountBadge(count: count),
            ),
        ],
      ),
    );
  }
}
