import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/telegram_bottom_bar.dart';

/// Persistent shell scaffold for the 5-tab Customer experience (`navigasi-menu.md` Section 1).
class CustomerShellScaffold extends StatelessWidget {
  const CustomerShellScaffold({
    super.key,
    required this.body,
    required this.currentIndex,
    required this.onTabTap,
    this.topHeader,
    this.navItems,
    this.showBottomBar = true,
    this.floatingActionButton,
  });

  final Widget body;
  final int currentIndex;
  final ValueChanged<int> onTabTap;
  final Widget? topHeader;
  final List<TelegramNavItem>? navItems;
  final bool showBottomBar;
  final Widget? floatingActionButton;

  /// Default 5 Customer tabs matching `navigasi-menu.md` Section 1.2.
  static List<TelegramNavItem> defaultNavItems({
    int activeOrdersCount = 0,
    int unreadNotifCount = 0,
    bool accountActionDot = false,
  }) {
    return [
      const TelegramNavItem(
        label: 'Beranda',
        icon: PhosphorIconsRegular.house,
        activeIcon: PhosphorIconsFill.house,
      ),
      const TelegramNavItem(
        label: 'Tanya AI',
        icon: PhosphorIconsRegular.sparkle,
        activeIcon: PhosphorIconsFill.sparkle,
      ),
      TelegramNavItem(
        label: 'Pesanan',
        icon: PhosphorIconsRegular.receipt,
        activeIcon: PhosphorIconsFill.receipt,
        badgeCount: activeOrdersCount,
      ),
      TelegramNavItem(
        label: 'Notif',
        icon: PhosphorIconsRegular.bell,
        activeIcon: PhosphorIconsFill.bell,
        badgeCount: unreadNotifCount,
      ),
      TelegramNavItem(
        label: 'Akun',
        icon: PhosphorIconsRegular.userCircle,
        activeIcon: PhosphorIconsFill.userCircle,
        showDot: accountActionDot,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final items = navItems ?? defaultNavItems();
    final resolvedFab = floatingActionButton == null
        ? null
        : (showBottomBar
              ? Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppSpacing.floatingBarHeight + AppSpacing.sm,
                  ),
                  child: floatingActionButton,
                )
              : floatingActionButton);

    return Scaffold(
      backgroundColor: colors.pageCanvas(context.isDarkMode),
      floatingActionButton: resolvedFab,
      body: Stack(
        children: [
          Column(
            children: [
              if (topHeader != null) topHeader!,
              Expanded(child: body),
            ],
          ),
          if (showBottomBar)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TelegramBottomBar(
                items: items,
                currentIndex: currentIndex,
                onTap: onTabTap,
              ),
            ),
        ],
      ),
    );
  }
}
