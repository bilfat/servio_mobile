import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';

/// Four-card operational KPI grid for Worker Dashboard Tab 1 (`WORK-01`).
class WorkerKpiGrid extends StatelessWidget {
  const WorkerKpiGrid({super.key, required this.controller});

  final WorkerPortalController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final items = [
      (
        label: 'Sedang Berlangsung',
        value: '${controller.ongoingOrders.length}',
        sub: 'Aktif lapangan',
        tone: StatusBadgeTone.primary,
      ),
      (
        label: 'Tugas Hari Ini',
        value: '${controller.todayOrders.length}',
        sub: 'Siap berangkat',
        tone: StatusBadgeTone.warning,
      ),
      (
        label: 'Terjadwal Mendatang',
        value: '${controller.futureOrders.length}',
        sub: 'Jadwal hari-H',
        tone: StatusBadgeTone.info,
      ),
      (
        label: 'Selesai Bulan Ini',
        value: '${controller.completedMonthCount}',
        sub:
            '${controller.fullRepairCompletedCount} Servis · ${controller.diagnosisOnlyCompletedCount} Diagnosa',
        tone: StatusBadgeTone.success,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        mainAxisExtent: 126,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        final toneColor = StatusBadge.resolveToneColors(colors, item.tone);

        return GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                item.value,
                style: AppTypography.tabularStyle(
                  textTheme.displayHero.copyWith(color: toneColor.foreground),
                ),
              ),
              Text(
                item.sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(color: colors.textMuted),
              ),
            ],
          ),
        );
      },
    );
  }
}

