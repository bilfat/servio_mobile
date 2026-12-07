import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_stage.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';

/// Dashboard Tab 3 (`Performa Bulan Ini`, `Checklist APD K3 6-Item`, `14 Tahap SOP`, `WORK-01`).
class WorkerK3ChecklistTab extends StatelessWidget {
  const WorkerK3ChecklistTab({
    super.key,
    required this.controller,
    required this.onOpenSopGuide,
  });

  final WorkerPortalController controller;
  final VoidCallback onOpenSopGuide;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final totalK3 = controller.k3Checklist.length;
    final checkedK3 = controller.k3CheckedCount;
    final totalAssigned =
        controller.completedMonthCount +
        controller.ongoingOrders.length +
        controller.todayOrders.length +
        controller.futureOrders.length;
    final rate = totalAssigned == 0
        ? 0
        : ((controller.completedMonthCount / totalAssigned) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ringkasan Produktivitas Bulan Ini',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  StatusBadge(
                    label: '$rate% Penyelesaian',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${controller.completedMonthCount} Total Selesai (${controller.fullRepairCompletedCount} Full Repair · ${controller.diagnosisOnlyCompletedCount} Selesai Tahap Diagnosis)',
                style: AppTypography.tabularStyle(
                  textTheme.bodySecondary.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Checklist APD & Peralatan K3',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  StatusBadge(
                    label: '$checkedK3/$totalK3 Siap',
                    tone: checkedK3 == totalK3
                        ? StatusBadgeTone.success
                        : StatusBadgeTone.warning,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              for (final item in controller.k3Checklist)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: item.isChecked,
                  onChanged: (_) => controller.toggleK3Item(item.id),
                  title: Text(
                    item.label,
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    item.subtitle,
                    style: textTheme.caption.copyWith(color: colors.textMuted),
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.workerHighContrast(
                label: 'Buka Buku Saku SOP Lengkap',
                icon: PhosphorIconsBold.bookOpenText,
                onPressed: onOpenSopGuide,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Alur Layanan Teknisi & Pelanggan',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final stage in ServiceOrderStage.allStages)
                    StatusBadge(
                      label: '${stage.number}. ${stage.shortLabel}',
                      tone: StatusBadgeTone.neutral,
                      compact: true,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

