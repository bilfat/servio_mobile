import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Vertical 8-step lifecycle stepper + collapsible chronological audit log (`CUST-13`).
class ServiceTimelineCard extends StatefulWidget {
  const ServiceTimelineCard({
    super.key,
    required this.order,
    this.onOpenHistory,
    this.initiallyExpanded = false,
  });

  final ServiceOrderModel order;
  final VoidCallback? onOpenHistory;
  final bool initiallyExpanded;

  @override
  State<ServiceTimelineCard> createState() => _ServiceTimelineCardState();
}

class _ServiceTimelineCardState extends State<ServiceTimelineCard> {
  late bool _auditExpanded;

  static const List<({String title, int minStage, int maxStage})> _steps = [
    (title: 'Pesanan Dibuat', minStage: 1, maxStage: 1),
    (title: 'Penugasan Teknisi', minStage: 2, maxStage: 3),
    (title: 'Teknisi Menuju Lokasi', minStage: 4, maxStage: 5),
    (title: 'Diagnosa & Temuan', minStage: 6, maxStage: 6),
    (title: 'Persetujuan & Pembayaran', minStage: 7, maxStage: 9),
    (title: 'Pengerjaan Perbaikan', minStage: 10, maxStage: 10),
    (title: 'Bukti & Uji Hasil', minStage: 11, maxStage: 13),
    (title: 'Selesai & Garansi', minStage: 14, maxStage: 14),
  ];

  @override
  void initState() {
    super.initState();
    _auditExpanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant ServiceTimelineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _auditExpanded = widget.initiallyExpanded;
    }
  }

  void _toggleAuditLog() {
    AppMotion.selectionHaptic();
    setState(() => _auditExpanded = !_auditExpanded);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final currentStageNum = widget.order.currentStage.number;
    final isCompleted =
        widget.order.mainStatus == ServiceOrderMainStatus.completed;
    final isCancelled =
        widget.order.mainStatus == ServiceOrderMainStatus.cancelled;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.listChecks,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Timeline Layanan',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < _steps.length; i++)
            _VerticalTimelineStep(
              title: _steps[i].title,
              state: _resolveStepState(
                step: _steps[i],
                currentStageNum: currentStageNum,
                isCompleted: isCompleted,
                isCancelled: isCancelled,
              ),
              isLast: i == _steps.length - 1,
            ),
          Divider(height: AppSpacing.xl, color: colors.border),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.inputAll,
              child: InkWell(
                onTap: _toggleAuditLog,
                borderRadius: AppRadius.inputAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.clockCounterClockwise,
                        size: 18,
                        color: colors.primaryBright,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Log Aktivitas (${widget.order.timeline.length})',
                          style: textTheme.bodyPrimary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Icon(
                        _auditExpanded
                            ? PhosphorIconsRegular.caretUp
                            : PhosphorIconsRegular.caretDown,
                        size: 18,
                        color: colors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: widget.order.timeline.isEmpty
                  ? Text(
                      'Belum ada catatan aktivitas tambahan.',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textMuted,
                      ),
                    )
                  : Column(
                      children: [
                        for (final event in widget.order.timeline)
                          _AuditLogRow(event: event),
                      ],
                    ),
            ),
            crossFadeState: _auditExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppMotion.resolveDuration(
              context,
              AppMotion.defaultDuration,
            ),
            sizeCurve: AppMotion.easeDefault,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.outline(
            label: 'Lihat Riwayat Lengkap',
            icon: PhosphorIconsRegular.clockClockwise,
            onPressed: widget.onOpenHistory ?? _toggleAuditLog,
          ),
        ],
      ),
    );
  }

  _TimelineStepState _resolveStepState({
    required ({String title, int minStage, int maxStage}) step,
    required int currentStageNum,
    required bool isCompleted,
    required bool isCancelled,
  }) {
    if (isCompleted) return _TimelineStepState.completed;
    if (currentStageNum > step.maxStage) return _TimelineStepState.completed;
    if (currentStageNum >= step.minStage && currentStageNum <= step.maxStage) {
      return isCancelled
          ? _TimelineStepState.cancelled
          : _TimelineStepState.active;
    }
    return _TimelineStepState.upcoming;
  }
}

enum _TimelineStepState { completed, active, cancelled, upcoming }

class _VerticalTimelineStep extends StatelessWidget {
  const _VerticalTimelineStep({
    required this.title,
    required this.state,
    required this.isLast,
  });

  final String title;
  final _TimelineStepState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final (Color dotColor, String stateLabel) = switch (state) {
      _TimelineStepState.completed => (colors.success, 'Selesai'),
      _TimelineStepState.active => (colors.primaryBright, 'Berlangsung'),
      _TimelineStepState.cancelled => (colors.error, 'Dihentikan'),
      _TimelineStepState.upcoming => (colors.border, 'Menunggu'),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: state == _TimelineStepState.upcoming
                        ? colors.surfaceSoft
                        : dotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: dotColor),
                  ),
                  alignment: Alignment.center,
                  child: switch (state) {
                    _TimelineStepState.completed => const Icon(
                      PhosphorIconsBold.check,
                      size: 11,
                      color: ServioColorTokens.onPrimary,
                    ),
                    _TimelineStepState.cancelled => const Icon(
                      PhosphorIconsBold.x,
                      size: 11,
                      color: ServioColorTokens.onPrimary,
                    ),
                    _TimelineStepState.active => Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: ServioColorTokens.onPrimary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    _TimelineStepState.upcoming => null,
                  },
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: state == _TimelineStepState.completed
                          ? colors.success.withValues(alpha: 0.5)
                          : colors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.bodySecondary.copyWith(
                        color: state == _TimelineStepState.upcoming
                            ? colors.textMuted
                            : colors.textPrimary,
                        fontWeight: state == _TimelineStepState.active
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    stateLabel,
                    style: textTheme.microLabel.copyWith(
                      color: state == _TimelineStepState.upcoming
                          ? colors.textMuted
                          : dotColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditLogRow extends StatelessWidget {
  const _AuditLogRow({required this.event});

  final ServiceOrderTimelineEvent event;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  event.actor,
                  style: textTheme.microLabel.copyWith(
                    color: colors.primaryBright,
                  ),
                ),
                Text(
                  event.timestampLabel,
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            event.title,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            event.description,
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
