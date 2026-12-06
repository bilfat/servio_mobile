import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_glass.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'servio_count_badge.dart';

/// Descriptor for a single tab inside [TelegramBottomBar].
class TelegramNavItem {
  const TelegramNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
    this.showDot = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
  final bool showDot;
}

/// Telegram-style floating liquid-glass capsule bottom bar (`design.md` Section 7).
class TelegramBottomBar extends StatelessWidget {
  const TelegramBottomBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.spotlightIndex,
  });

  final List<TelegramNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final int? spotlightIndex;

  @override
  Widget build(BuildContext context) {
    assert(items.isNotEmpty, 'TelegramBottomBar requires at least one item.');
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final bottomPadding = math.max(
      AppSpacing.md,
      MediaQuery.paddingOf(context).bottom,
    );
    final clampedIndex = currentIndex.clamp(0, items.length - 1);
    final pillDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, bottomPadding),
      child: Container(
        height: AppSpacing.floatingBarHeight,
        decoration: BoxDecoration(
          borderRadius: AppRadius.pillAll,
          boxShadow: AppShadows.floatingBar(isDark),
        ),
        child: ClipRRect(
          borderRadius: AppRadius.pillAll,
          child: BackdropFilter(
            filter: ImageFilter.blur(
              sigmaX: AppGlass.liquidBlurSigma,
              sigmaY: AppGlass.liquidBlurSigma,
            ),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xs),
              decoration: BoxDecoration(
                color: AppGlass.floatingBarFill(isDark),
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: colors.glassBorder,
                  width: AppGlass.borderWidth,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.glassBorder.withValues(alpha: isDark ? 0.16 : 0.45),
                    AppGlass.floatingBarFill(isDark).withValues(alpha: 0.0),
                  ],
                  stops: const [0.0, 0.35],
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tabWidth = constraints.maxWidth / items.length;
                  final isSpotlightActive =
                      spotlightIndex != null && clampedIndex == spotlightIndex;
                  return Stack(
                    children: [
                      AnimatedPositioned(
                        duration: pillDuration,
                        curve: AppMotion.easeFast,
                        left: tabWidth * clampedIndex,
                        top: 0,
                        bottom: 0,
                        width: tabWidth,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: isSpotlightActive
                                ? Colors.transparent
                                : AppGlass.activePillHighlight(isDark),
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (int i = 0; i < items.length; i++)
                            Expanded(
                              child: _TelegramTabItem(
                                item: items[i],
                                isActive: i == clampedIndex,
                                isSpotlight: spotlightIndex == i,
                                onTap: () {
                                  AppMotion.selectionHaptic();
                                  onTap(i);
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TelegramTabItem extends StatefulWidget {
  const _TelegramTabItem({
    required this.item,
    required this.isActive,
    required this.onTap,
    this.isSpotlight = false,
  });

  final TelegramNavItem item;
  final bool isActive;
  final VoidCallback onTap;
  final bool isSpotlight;

  @override
  State<_TelegramTabItem> createState() => _TelegramTabItemState();
}

class _TelegramTabItemState extends State<_TelegramTabItem> {
  bool _playBounce = false;

  @override
  void didUpdateWidget(covariant _TelegramTabItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _playBounce = true;
    } else if (!widget.isActive && _playBounce) {
      _playBounce = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final foreground = widget.isSpotlight
        ? (widget.isActive ? ServioColorTokens.onPrimary : colors.primaryBright)
        : (widget.isActive ? colors.primaryBright : colors.textSecondary);
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final spotlightDecoration = widget.isSpotlight
        ? (widget.isActive
              ? BoxDecoration(
                  gradient: ServioColorTokens.aiStudioGradient,
                  borderRadius: AppRadius.pillAll,
                  boxShadow: AppShadows.sm(isDark),
                )
              : BoxDecoration(
                  gradient: LinearGradient(
                    begin: ServioColorTokens.aiStudioGradient.begin,
                    end: ServioColorTokens.aiStudioGradient.end,
                    colors: ServioColorTokens.aiStudioGradient.colors
                        .map((c) => c.withValues(alpha: isDark ? 0.26 : 0.14))
                        .toList(growable: false),
                  ),
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: colors.primaryBright.withValues(
                      alpha: isDark ? 0.38 : 0.24,
                    ),
                  ),
                ))
        : null;

    Widget iconWidget = Icon(
      widget.isActive ? widget.item.activeIcon : widget.item.icon,
      size: 22,
      color: foreground,
    );

    if (_playBounce && !reduceMotion) {
      iconWidget = iconWidget
          .animate(key: ValueKey('active_${widget.item.label}'))
          .scale(
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.14, 1.14),
            duration: AppMotion.instantMin,
            curve: AppMotion.easeHero,
          )
          .then()
          .scale(
            begin: const Offset(1.14, 1.14),
            end: const Offset(1.0, 1.0),
            duration: AppMotion.instant,
            curve: AppMotion.easeFast,
          );
    }

    return Semantics(
      button: true,
      selected: widget.isActive,
      label: widget.item.label,
      child: AnimatedContainer(
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
        curve: AppMotion.easeFast,
        decoration: spotlightDecoration,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: AppRadius.pillAll,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        iconWidget,
                        if (widget.item.badgeCount > 0)
                          Positioned(
                            top: -4,
                            right: -10,
                            child: ServioCountBadge(
                              count: widget.item.badgeCount,
                            ),
                          )
                        else if (widget.item.showDot)
                          Positioned(
                            top: -1,
                            right: -3,
                            child: ServioCountBadge(
                              count: widget.item.badgeCount,
                              showDot: true,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.item.label,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis,
                      style: context.servioText.microLabel.copyWith(
                        color: foreground,
                        fontWeight: widget.isActive || widget.isSpotlight
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
