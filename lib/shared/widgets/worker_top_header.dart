import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'servio_count_badge.dart';

/// Clean 1-row Worker Topbar matching Web `Navbar`:
/// 3-line sidebar menu toggle (`≡`), active page title, 1-tap readiness toggle, and notification bell.
class WorkerTopHeader extends StatelessWidget {
  const WorkerTopHeader({
    super.key,
    this.pageTitle = 'Dashboard',
    required this.isOnline,
    required this.notifCount,
    required this.onToggleOnline,
    required this.onNotifTap,
    this.onMenuTap,
    this.isBusy = false,
  });

  final String pageTitle;
  final bool isOnline;
  final int notifCount;
  final VoidCallback onToggleOnline;
  final VoidCallback onNotifTap;
  final VoidCallback? onMenuTap;
  final bool isBusy;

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
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: Row(
              children: [
                IconButton(
                  key: const ValueKey('worker_sidebar_menu_btn'),
                  onPressed:
                      onMenuTap ?? () => Scaffold.maybeOf(context)?.openDrawer(),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  tooltip: 'Buka Menu Navigasi',
                  icon: Icon(
                    PhosphorIconsBold.list,
                    size: 22,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    pageTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.servioText.h3.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _ReadinessPill(
                  isOnline: isOnline,
                  isBusy: isBusy,
                  onTap: () {
                    AppMotion.lightHaptic();
                    onToggleOnline();
                  },
                ),
                _WorkerNotifButton(count: notifCount, onTap: onNotifTap),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReadinessPill extends StatelessWidget {
  const _ReadinessPill({
    required this.isOnline,
    required this.onTap,
    this.isBusy = false,
  });

  final bool isOnline;
  final VoidCallback onTap;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final statusColor = isOnline ? colors.success : colors.warning;
    final bgColor = isOnline ? colors.successSubtle : colors.warningSubtle;
    final label = isOnline ? 'Siap Bertugas' : 'Istirahat';

    return Semantics(
      button: true,
      toggled: isOnline,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: isBusy ? null : onTap,
          borderRadius: AppRadius.pillAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Opacity(
                opacity: isBusy ? 0.72 : 1.0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs + 2,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isBusy)
                        SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.8,
                            color: statusColor,
                          ),
                        )
                      else
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      const SizedBox(width: AppSpacing.xs + 2),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: context.servioText.microLabel.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkerNotifButton extends StatelessWidget {
  const _WorkerNotifButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return IconButton(
      onPressed: onTap,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      tooltip: 'Notifikasi',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(PhosphorIconsRegular.bell, size: 22, color: colors.textPrimary),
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
