import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/telegram_bottom_bar.dart';

/// Persistent shell scaffold for the 4-tab Worker experience (`navigasi-menu.md` Section 2).
class WorkerShellScaffold extends StatelessWidget {
  const WorkerShellScaffold({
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

  /// Default 4 Worker tabs matching `navigasi-menu.md` Section 2.2.
  static List<TelegramNavItem> defaultNavItems({
    int jobsBadgeCount = 0,
    int unreadChatCount = 0,
  }) {
    return [
      const TelegramNavItem(
        label: 'Dashboard',
        icon: PhosphorIconsRegular.house,
        activeIcon: PhosphorIconsFill.house,
      ),
      TelegramNavItem(
        label: 'Pekerjaan',
        icon: PhosphorIconsRegular.wrench,
        activeIcon: PhosphorIconsFill.wrench,
        badgeCount: jobsBadgeCount,
      ),
      TelegramNavItem(
        label: 'Chat',
        icon: PhosphorIconsRegular.chatCircleText,
        activeIcon: PhosphorIconsFill.chatCircleText,
        badgeCount: unreadChatCount,
      ),
      const TelegramNavItem(
        label: 'Profil',
        icon: PhosphorIconsRegular.userCircle,
        activeIcon: PhosphorIconsFill.userCircle,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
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
      backgroundColor: context.servioColors.background,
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
