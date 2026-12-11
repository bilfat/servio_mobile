import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';
import '../widgets/worker_active_job_hero.dart';
import '../widgets/worker_checkin_attendance_card.dart';
import '../widgets/worker_k3_checklist_tab.dart';
import '../widgets/worker_kpi_grid.dart';
import '../widgets/worker_schedule_tab.dart';

/// Complete 3-Tab Worker Dashboard (`Operasional`, `Papan Jadwal`, `Performa & SOP`, `WORK-01`).
class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({
    super.key,
    this.controller,
    this.onOpenJobsTab,
    this.onOpenGuide,
    this.onOpenJobDetail,
  });

  final WorkerPortalController? controller;
  final VoidCallback? onOpenJobsTab;
  final VoidCallback? onOpenGuide;
  final ValueChanged<String>? onOpenJobDetail;

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  WorkerPortalController? _ownedController;
  WorkerDashboardTab _selectedTab = WorkerDashboardTab.operational;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _openJob(String jobId) {
    if (widget.onOpenJobDetail != null) {
      widget.onOpenJobDetail!(jobId);
      return;
    }
    Navigator.of(context).pushNamed(RouteNames.workerJobDetail(jobId));
  }

  void _openGuide() {
    if (widget.onOpenGuide != null) {
      widget.onOpenGuide!();
      return;
    }
    Navigator.of(context).pushNamed(RouteNames.workerGuide);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xs,
              ),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xs),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(color: colors.border),
                ),
                child: Row(
                  children: [
                    for (final tab in WorkerDashboardTab.values)
                      Expanded(
                        child: InkWell(
                          onTap: () => setState(() => _selectedTab = tab),
                          borderRadius: AppRadius.pillAll,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48),
                            child: Container(
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: _selectedTab == tab
                                    ? colors.skyLight
                                    : Colors.transparent,
                                borderRadius: AppRadius.pillAll,
                                border: _selectedTab == tab
                                    ? Border.all(
                                        color: colors.primaryBright.withValues(
                                          alpha: 0.45,
                                        ),
                                      )
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    switch (tab) {
                                      WorkerDashboardTab.operational =>
                                        PhosphorIconsRegular.wrench,
                                      WorkerDashboardTab.schedule =>
                                        PhosphorIconsRegular.calendarBlank,
                                      WorkerDashboardTab.performanceSop =>
                                        PhosphorIconsRegular.shieldCheck,
                                    },
                                    size: 13,
                                    color: _selectedTab == tab
                                        ? colors.primaryBright
                                        : colors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Flexible(
                                    child: Text(
                                      tab.labelId,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.microLabel.copyWith(
                                        color: _selectedTab == tab
                                            ? colors.primaryBright
                                            : colors.textSecondary,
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
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _controller.syncRemote,
                color: colors.primaryBright,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.xxl,
                  ),
                  children: [
                    switch (_selectedTab) {
                      WorkerDashboardTab.operational => _OperationalView(
                        controller: _controller,
                        onOpenJobsTab: widget.onOpenJobsTab,
                        onSwitchToSchedule: () => setState(
                          () => _selectedTab = WorkerDashboardTab.schedule,
                        ),
                        onOpenJob: _openJob,
                      ),
                      WorkerDashboardTab.schedule => WorkerScheduleTab(
                        controller: _controller,
                        onOpenJobDetail: _openJob,
                      ),
                      WorkerDashboardTab.performanceSop => WorkerK3ChecklistTab(
                        controller: _controller,
                        onOpenSopGuide: _openGuide,
                      ),
                    },
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _OperationalView extends StatelessWidget {
  const _OperationalView({
    required this.controller,
    required this.onOpenJobsTab,
    required this.onSwitchToSchedule,
    required this.onOpenJob,
  });

  final WorkerPortalController controller;
  final VoidCallback? onOpenJobsTab;
  final VoidCallback onSwitchToSchedule;
  final ValueChanged<String> onOpenJob;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final todayQueue = controller.todayOrders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WorkerCheckinAttendanceCard(controller: controller),
        const SizedBox(height: AppSpacing.md),
        WorkerKpiGrid(controller: controller),
        const SizedBox(height: AppSpacing.md),
        _OperationalFieldPanel(controller: controller),
        const SizedBox(height: AppSpacing.lg),
        WorkerActiveJobHero(
          job: controller.heroActiveJob,
          isOnline: controller.isOnline,
          onAcceptAssignment: (id) {
            unawaited(() async {
              final updated = await controller.respondAssignmentAsync(
                id,
                decision: 'ACCEPT',
              );
              if (!context.mounted) return;
              if (updated == null) {
                FloatingToast.show(
                  context,
                  message:
                      controller.actionErrorMessage ??
                      'Gagal menerima penugasan.',
                  type: ToastType.error,
                );
                return;
              }
              FloatingToast.show(
                context,
                message: 'Penugasan diterima! Siap berangkat sesuai jadwal.',
                type: ToastType.success,
              );
            }());
          },
          onStartTrip: (id) {
            unawaited(() async {
              final started = await controller.triggerVisitActionAsync(
                id,
                action: 'OTW',
              );
              if (!context.mounted) return;
              if (started == null) {
                FloatingToast.show(
                  context,
                  message:
                      controller.actionErrorMessage ??
                      'Gagal memulai perjalanan.',
                  type: ToastType.error,
                );
                return;
              }
              FloatingToast.show(
                context,
                message: 'Perjalanan menuju lokasi dimulai.',
                type: ToastType.success,
              );
            }());
          },
          onArriveAtLocation: (id) {
            unawaited(() async {
              final arrived = await controller.triggerVisitActionAsync(
                id,
                action: 'ARRIVED',
              );
              if (!context.mounted) return;
              if (arrived == null) {
                FloatingToast.show(
                  context,
                  message:
                      controller.actionErrorMessage ??
                      'Gagal mencatat kedatangan di lokasi.',
                  type: ToastType.error,
                );
                return;
              }
              FloatingToast.show(
                context,
                message: 'Check-in tiba di lokasi tercatat.',
                type: ToastType.success,
              );
            }());
          },
          onOpenJobDetail: onOpenJob,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'Antrean Tugas Hari Ini (${todayQueue.length})',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            TextButton(
              onPressed: onSwitchToSchedule,
              child: Text(
                'Buka Papan Jadwal',
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (todayQueue.isEmpty)
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada antrean terjadwal hari ini.',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (onOpenJobsTab != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.outline(
                    label: 'Lihat Semua Pekerjaan',
                    icon: PhosphorIconsRegular.wrench,
                    isExpanded: false,
                    onPressed: onOpenJobsTab,
                  ),
                ],
              ],
            ),
          )
        else
          for (final order in todayQueue) ...[
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => onOpenJob(order.id),
                title: Text(
                  order.serviceTitle,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                subtitle: Text(
                  '${order.orderNumber} · ${order.scheduledTimeLabel} · ${order.cityLabel}',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
                trailing: Icon(
                  PhosphorIconsRegular.caretRight,
                  color: colors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _OperationalFieldPanel extends StatelessWidget {
  const _OperationalFieldPanel({required this.controller});

  final WorkerPortalController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Operasional Shift',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              StatusBadge(
                label: controller.isOnline ? 'Siap Bertugas' : 'Istirahat',
                tone: controller.isOnline
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Sinkron terakhir: ${controller.lastSyncLabel}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              ServioButton.outline(
                key: const Key('dashboard_sync_button'),
                label: controller.isSyncing ? 'Menyinkron...' : 'Sinkronkan',
                icon: PhosphorIconsRegular.arrowsClockwise,
                isExpanded: false,
                onPressed: controller.isSyncing
                    ? null
                    : () => unawaited(controller.syncRemote()),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
