import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../widgets/servio_count_badge.dart';
import '../widgets/servio_photo_preview_art.dart';

/// Drawer navigation destination item matching Web `RoleSidebar`.
class WorkerDrawerNavItem {
  const WorkerDrawerNavItem({
    required this.index,
    required this.sectionTitle,
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });

  final int index;
  final String sectionTitle;
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;
}

/// Persistent shell scaffold for Worker Portal using clean Topbar + 3-line Hamburger Sidebar Drawer
/// (`servio_web_13` `RoleSidebar` parity, zero bottom bar).
class WorkerShellScaffold extends StatelessWidget {
  const WorkerShellScaffold({
    super.key,
    required this.body,
    required this.currentIndex,
    required this.onTabTap,
    this.topHeader,
    this.navItems,
    this.workerName = 'Ahmad Teknisi',
    this.orgName = 'PT Servio Mandiri Teknik',
    this.employeeId = 'WRK-001',
    this.isOnline = true,
    this.avatarLabel,
    this.avatarUrl,
    this.onToggleOnline,
    this.onLogout,
    this.floatingActionButton,
  });

  final Widget body;
  final int currentIndex;
  final ValueChanged<int> onTabTap;
  final Widget? topHeader;
  final List<WorkerDrawerNavItem>? navItems;
  final String workerName;
  final String orgName;
  final String employeeId;
  final bool isOnline;
  final String? avatarLabel;
  final String? avatarUrl;
  final VoidCallback? onToggleOnline;
  final VoidCallback? onLogout;
  final Widget? floatingActionButton;

  /// Canonical 5 Worker destinations matching Web `CANONICAL_NAVIGATION_SECTIONS.WORKER_TECHNICIAN`.
  static List<WorkerDrawerNavItem> defaultDrawerItems({
    int jobsBadgeCount = 0,
    int unreadChatCount = 0,
  }) {
    return [
      const WorkerDrawerNavItem(
        index: 0,
        sectionTitle: 'DASHBOARD',
        label: 'Dashboard',
        icon: PhosphorIconsRegular.house,
        activeIcon: PhosphorIconsFill.house,
      ),
      WorkerDrawerNavItem(
        index: 1,
        sectionTitle: 'PEKERJAAN',
        label: 'Pekerjaan Saya',
        icon: PhosphorIconsRegular.wrench,
        activeIcon: PhosphorIconsFill.wrench,
        badgeCount: jobsBadgeCount,
      ),
      WorkerDrawerNavItem(
        index: 2,
        sectionTitle: 'PEKERJAAN',
        label: 'Chat Pelanggan',
        icon: PhosphorIconsRegular.chatCircleText,
        activeIcon: PhosphorIconsFill.chatCircleText,
        badgeCount: unreadChatCount,
      ),
      const WorkerDrawerNavItem(
        index: 3,
        sectionTitle: 'BANTUAN',
        label: 'Bantuan & SOP',
        icon: PhosphorIconsRegular.question,
        activeIcon: PhosphorIconsFill.question,
      ),
      const WorkerDrawerNavItem(
        index: 4,
        sectionTitle: 'PROFIL',
        label: 'Profil & Portofolio',
        icon: PhosphorIconsRegular.user,
        activeIcon: PhosphorIconsFill.user,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final items = navItems ?? defaultDrawerItems();

    return Scaffold(
      backgroundColor: context.servioColors.background,
      floatingActionButton: floatingActionButton,
      drawer: _WorkerSidebarDrawer(
        items: items,
        currentIndex: currentIndex,
        onSelect: onTabTap,
        workerName: workerName,
        orgName: orgName,
        employeeId: employeeId,
        isOnline: isOnline,
        avatarLabel: avatarLabel,
        avatarUrl: avatarUrl,
        onToggleOnline: onToggleOnline,
        onLogout: onLogout,
      ),
      body: Column(
        children: [
          if (topHeader != null) topHeader!,
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _WorkerSidebarDrawer extends StatelessWidget {
  const _WorkerSidebarDrawer({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    required this.workerName,
    required this.orgName,
    required this.employeeId,
    required this.isOnline,
    this.avatarLabel,
    this.avatarUrl,
    this.onToggleOnline,
    this.onLogout,
  });

  final List<WorkerDrawerNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final String workerName;
  final String orgName;
  final String employeeId;
  final bool isOnline;
  final String? avatarLabel;
  final String? avatarUrl;
  final VoidCallback? onToggleOnline;
  final VoidCallback? onLogout;

  Widget _buildDrawerAvatar(
    ServioColorTokens colors, {
    required String initial,
    required bool hasCustomAvatar,
    required TextTheme textTheme,
  }) {
    final fallbackCircle = hasCustomAvatar
        ? ClipOval(
            child: SizedBox(
              width: 40,
              height: 40,
              child: ServioPhotoPreviewArt(
                label: avatarLabel!,
                kind: ServioPhotoArtKind.pod,
                height: 40,
              ),
            ),
          )
        : CircleAvatar(
            radius: 20,
            backgroundColor: colors.skyLight,
            child: Text(
              initial,
              style: textTheme.h3.copyWith(color: colors.primaryBright),
            ),
          );

    final resolvedUrl = ApiConfig.resolveMediaUrl(
      avatarUrl,
      baseUrl: ApiConfig.identityBaseUrl,
    );
    final hasRemoteAvatar =
        resolvedUrl != null &&
        (resolvedUrl.startsWith('http://') ||
            resolvedUrl.startsWith('https://') ||
            resolvedUrl.startsWith('/'));

    if (!hasRemoteAvatar) return fallbackCircle;

    return ClipOval(
      child: SizedBox(
        width: 40,
        height: 40,
        child: Image.network(
          resolvedUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallbackCircle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final trimmed = workerName.trim();
    final initial = trimmed.isEmpty ? 'W' : trimmed[0].toUpperCase();
    final hasCustomAvatar =
        avatarLabel != null && avatarLabel!.trim().isNotEmpty;
    final dotColor = isOnline ? colors.success : colors.warning;

    return Drawer(
      backgroundColor: colors.surfaceCard,
      width: 300,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(
            bottom: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                border: Border(bottom: BorderSide(color: colors.border)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: AppRadius.xsAll,
                        ),
                        alignment: Alignment.center,
                        child: const Icon(
                          PhosphorIconsFill.wrench,
                          size: 18,
                          color: ServioColorTokens.onPrimary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Servio Teknisi',
                          style: textTheme.h3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        tooltip: 'Tutup Navigasi',
                        icon: Icon(
                          PhosphorIconsRegular.x,
                          size: 20,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          _buildDrawerAvatar(
                            colors,
                            initial: initial,
                            hasCustomAvatar: hasCustomAvatar,
                            textTheme: textTheme,
                          ),
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.surfaceSoft,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              workerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyPrimary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Naungan: $orgName',
                              key: const Key('worker_drawer_org_name'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.primaryBright,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'ID: $employeeId',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.microLabel.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (onToggleOnline != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    InkWell(
                      onTap: onToggleOnline,
                      borderRadius: AppRadius.inputAll,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: isOnline
                              ? colors.successSubtle
                              : colors.warningSubtle,
                          borderRadius: AppRadius.inputAll,
                          border: Border.all(
                            color: (isOnline ? colors.success : colors.warning)
                                .withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                isOnline
                                    ? 'Status: Siap Bertugas'
                                    : 'Status: Istirahat',
                                style: textTheme.caption.copyWith(
                                  color: dotColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              'Ubah',
                              style: textTheme.microLabel.copyWith(
                                color: dotColor,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              children: _buildDrawerChildren(context, colors: colors),
            ),
          ),
          if (onLogout != null)
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: colors.border)),
                ),
                child: InkWell(
                  onTap: () {
                    Navigator.of(context).pop();
                    onLogout!();
                  },
                  borderRadius: AppRadius.inputAll,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: colors.errorSubtle,
                      borderRadius: AppRadius.inputAll,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.signOut,
                          size: 20,
                          color: colors.error,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            'Keluar Akun',
                            style: textTheme.bodyPrimary.copyWith(
                              color: colors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _buildDrawerChildren(
    BuildContext context, {
    required ServioColorTokens colors,
  }) {
    final textTheme = context.servioText;
    final children = <Widget>[];
    String? lastSection;
    for (final item in items) {
      if (item.sectionTitle != lastSection) {
        if (lastSection != null) {
          children.add(const SizedBox(height: AppSpacing.sm));
        }
        lastSection = item.sectionTitle;
        children.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
            ),
            child: Text(
              item.sectionTitle,
              style: textTheme.microLabel.copyWith(
                color: colors.textMuted,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }
      final active = item.index == currentIndex;
      children.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: InkWell(
            onTap: () {
              Navigator.of(context).pop();
              onSelect(item.index);
            },
            borderRadius: AppRadius.inputAll,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: active ? colors.primary : Colors.transparent,
                borderRadius: AppRadius.inputAll,
              ),
              child: Row(
                children: [
                  Icon(
                    active ? item.activeIcon : item.icon,
                    size: 20,
                    color: active
                        ? ServioColorTokens.onPrimary
                        : colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyPrimary.copyWith(
                        color: active
                            ? ServioColorTokens.onPrimary
                            : colors.textPrimary,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (item.badgeCount > 0) ...[
                    const SizedBox(width: AppSpacing.xs),
                    ServioCountBadge(count: item.badgeCount),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return children;
  }
}
