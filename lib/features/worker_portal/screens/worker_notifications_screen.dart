import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../notifications/widgets/notification_sync_error_banner.dart';
import '../controllers/worker_notification_controller.dart';
import '../models/worker_portal_enums.dart';

/// Focused Worker Notifications screen (`WORK-06`, `/worker/notifications`).
class WorkerNotificationsScreen extends StatefulWidget {
  const WorkerNotificationsScreen({
    super.key,
    this.controller,
    this.onNavigateJob,
  });

  final WorkerNotificationController? controller;
  final ValueChanged<String>? onNavigateJob;

  @override
  State<WorkerNotificationsScreen> createState() =>
      _WorkerNotificationsScreenState();
}

class _WorkerNotificationsScreenState extends State<WorkerNotificationsScreen> {
  WorkerNotificationController? _ownedController;
  WorkerNotificationCategory? _selectedCategory;
  bool _didInitialSync = false;

  WorkerNotificationController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerNotificationController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeTriggerInitialSync();
    });
  }

  @override
  void didUpdateWidget(covariant WorkerNotificationsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _didInitialSync = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybeTriggerInitialSync();
      });
    }
  }

  void _maybeTriggerInitialSync() {
    if (_didInitialSync) return;
    if (!_controller.hasSyncedRemote && !_controller.isLoading) {
      _didInitialSync = true;
      unawaited(_controller.syncRemote());
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Notifikasi Teknisi',
      subtitle: 'Penugasan baru, persetujuan biaya, pelunasan & rework',
      actions: [
        IconButton(
          onPressed: () {
            _controller.markAllRead();
            FloatingToast.show(
              context,
              message: 'Semua notifikasi ditandai sudah dibaca.',
              type: ToastType.success,
            );
          },
          tooltip: 'Tandai Semua Dibaca',
          icon: Icon(
            PhosphorIconsRegular.checks,
            color: colors.primaryBright,
          ),
        ),
      ],
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final items = _controller.filteredBy(_selectedCategory);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_controller.isLoading)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _controller.syncRemote,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _NotifFilterPill(
                                    label: 'Semua',
                                    selected: _selectedCategory == null,
                                    onTap: () =>
                                        setState(() => _selectedCategory = null),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  for (final cat
                                      in WorkerNotificationCategory.values) ...[
                                    _NotifFilterPill(
                                      label: cat.labelId,
                                      selected: _selectedCategory == cat,
                                      onTap: () =>
                                          setState(() => _selectedCategory = cat),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            _controller.markAllRead();
                            FloatingToast.show(
                              context,
                              message:
                                  'Semua notifikasi ditandai sudah dibaca.',
                              type: ToastType.success,
                            );
                          },
                          icon: Icon(
                            PhosphorIconsRegular.checks,
                            size: 16,
                            color: colors.primaryBright,
                          ),
                          label: Text(
                            'Tandai Semua Dibaca',
                            style: textTheme.caption.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (_controller.errorMessage != null) ...[
                        NotificationSyncErrorBanner(
                          message: _controller.errorMessage!,
                          onRetry: _controller.isLoading
                              ? null
                              : () => unawaited(_controller.syncRemote()),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      if (_controller.isLoading &&
                          items.isEmpty &&
                          !_controller.hasSyncedRemote)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (items.isEmpty)
                        const EmptyStateView(
                          title: 'Belum Ada Notifikasi',
                          message:
                              'Pemberitahuan penugasan dan pelunasan akan muncul di sini.',
                          icon: PhosphorIconsRegular.bellSlash,
                        )
                      else
                        for (final item in items) ...[
                          InkWell(
                            onTap: () {
                              unawaited(_controller.markAsReadRemote(item.id));
                              final jobId = item.targetJobId.trim();
                              if (widget.onNavigateJob != null) {
                                widget.onNavigateJob!(jobId);
                              } else if (jobId.startsWith('/')) {
                                final route = jobId.startsWith('/chat')
                                    ? RouteNames.workerChat
                                    : jobId;
                                Navigator.of(context).pushNamed(route);
                              } else if (jobId.isNotEmpty) {
                                Navigator.of(context).pushNamed(
                                  RouteNames.workerJobDetail(jobId),
                                );
                              } else {
                                Navigator.of(context).pushNamed(
                                  RouteNames.workerJobs,
                                );
                              }
                            },
                            borderRadius: AppRadius.cardAll,
                            child: GlassContainer(
                              tier: GlassTier.solid,
                              borderRadius: AppRadius.cardAll,
                              padding: AppSpacing.cardPadding,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: double.infinity,
                                    child: Wrap(
                                      spacing: AppSpacing.xs,
                                      runSpacing: AppSpacing.xs,
                                      alignment: WrapAlignment.spaceBetween,
                                      children: [
                                        StatusBadge(
                                          label: item.badgeLabel ??
                                              item.category.labelId,
                                          tone: item.isRead
                                              ? StatusBadgeTone.neutral
                                              : StatusBadgeTone.warning,
                                          compact: true,
                                        ),
                                        Text(
                                          item.timestampLabel,
                                          style: textTheme.microLabel.copyWith(
                                            color: colors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    item.title,
                                    style: textTheme.h3.copyWith(
                                      color: colors.textPrimary,
                                      fontWeight: item.isRead
                                          ? FontWeight.w600
                                          : FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.summary,
                                    style: textTheme.bodySecondary.copyWith(
                                      color: colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NotifFilterPill extends StatelessWidget {
  const _NotifFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: Text(
            label,
            style: textTheme.caption.copyWith(
              color: selected ? colors.primaryBright : colors.textSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

