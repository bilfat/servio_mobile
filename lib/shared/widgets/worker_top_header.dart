import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'servio_count_badge.dart';

/// High-contrast Worker top header with identity, 1-tap readiness toggle, and notification bell.
class WorkerTopHeader extends StatelessWidget {
  const WorkerTopHeader({
    super.key,
    required this.workerName,
    required this.orgName,
    required this.employeeId,
    required this.isOnline,
    required this.notifCount,
    required this.onToggleOnline,
    required this.onNotifTap,
    this.avatarUrl,
    this.avatarLabel,
  });

  final String workerName;
  final String orgName;
  final String employeeId;
  final bool isOnline;
  final int notifCount;
  final VoidCallback onToggleOnline;
  final VoidCallback onNotifTap;
  final String? avatarUrl;
  final String? avatarLabel;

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
              AppSpacing.xs,
              AppSpacing.sm,
            ),
            child: Row(
              children: [
                _WorkerAvatar(
                  name: workerName,
                  avatarUrl: avatarUrl,
                  avatarLabel: avatarLabel,
                  isOnline: isOnline,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        workerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.servioText.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$orgName · $employeeId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.servioText.caption.copyWith(color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                _ReadinessPill(
                  isOnline: isOnline,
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

class _WorkerAvatar extends StatelessWidget {
  const _WorkerAvatar({
    required this.name,
    required this.isOnline,
    this.avatarUrl,
    this.avatarLabel,
  });

  final String name;
  final bool isOnline;
  final String? avatarUrl;
  final String? avatarLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final trimmed = name.trim();
    final hasCustomAvatar = avatarLabel != null && avatarLabel!.trim().isNotEmpty;
    final initial = trimmed.isEmpty ? 'W' : trimmed[0].toUpperCase();
    final dotColor = isOnline ? colors.success : colors.warning;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: hasCustomAvatar ? colors.successSubtle : colors.sky,
          child: hasCustomAvatar
              ? Icon(
                  PhosphorIconsFill.userCircleCheck,
                  color: colors.success,
                  size: 22,
                )
              : Text(
                  initial,
                  style: context.servioText.h3.copyWith(
                    color: colors.primaryBright,
                  ),
                ),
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
              border: Border.all(color: colors.background, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadinessPill extends StatelessWidget {
  const _ReadinessPill({required this.isOnline, required this.onTap});

  final bool isOnline;
  final VoidCallback onTap;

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
          onTap: onTap,
          borderRadius: AppRadius.pillAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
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
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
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
