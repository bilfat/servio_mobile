import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';

/// Dashboard Tab 2 (`Papan Jadwal & Antrean`, `WORK-01`).
class WorkerScheduleTab extends StatefulWidget {
  const WorkerScheduleTab({
    super.key,
    required this.controller,
    required this.onOpenJobDetail,
  });

  final WorkerPortalController controller;
  final ValueChanged<String> onOpenJobDetail;

  @override
  State<WorkerScheduleTab> createState() => _WorkerScheduleTabState();
}

class _WorkerScheduleTabState extends State<WorkerScheduleTab> {
  final TextEditingController _searchController = TextEditingController();
  WorkerScheduleFilter _filter = WorkerScheduleFilter.all;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final jobs = widget.controller.filteredSchedule(
      _filter,
      query: _searchController.text,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Antrean Jadwal Tugas (${jobs.length})',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            ServioButton.outline(
              label: 'Sinkron Data',
              icon: PhosphorIconsRegular.arrowsClockwise,
              isExpanded: false,
              onPressed: () => FloatingToast.show(
                context,
                message: 'Data jadwal teknisi disinkronkan (${jobs.length} tugas).',
                type: ToastType.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('worker_schedule_search_field'),
          controller: _searchController,
          hint: 'Cari #order, layanan, kota, atau alamat...',
          prefixIcon: PhosphorIconsRegular.magnifyingGlass,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final pill in WorkerScheduleFilter.values) ...[
                _ScheduleFilterChip(
                  label: pill.labelId,
                  selected: _filter == pill,
                  onTap: () => setState(() => _filter = pill),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (jobs.isEmpty)
          const EmptyStateView(
            title: 'Jadwal Tidak Ditemukan',
            message: 'Coba ubah filter atau kata kunci pencarian tugas.',
            icon: PhosphorIconsRegular.calendarBlank,
          )
        else
          for (final job in jobs) ...[
            InkWell(
              onTap: () => widget.onOpenJobDetail(job.id),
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
                            label: job.subStatus.labelId,
                            tone: StatusBadgeTone.primary,
                            compact: true,
                          ),
                          Text(
                            job.orderNumber,
                            style: AppTypography.tabularStyle(
                              textTheme.microLabel.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      job.serviceTitle,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${job.scheduledDateLabel} · ${job.scheduledTimeLabel} · ${job.cityLabel}',
                      style: textTheme.caption.copyWith(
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
    );
  }
}

class _ScheduleFilterChip extends StatelessWidget {
  const _ScheduleFilterChip({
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
        constraints: const BoxConstraints(minHeight: 40),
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

