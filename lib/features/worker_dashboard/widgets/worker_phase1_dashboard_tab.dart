import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Phase 1 Worker Dashboard tab preview with KPIs, hero active task, and SOP shortcut.
class WorkerPhase1DashboardTab extends StatelessWidget {
  const WorkerPhase1DashboardTab({
    super.key,
    required this.isOnline,
    required this.onOpenJobsTab,
  });

  final bool isOnline;
  final VoidCallback onOpenJobsTab;

  static const _kpis = <(String, String, StatusBadgeTone)>[
    ('Sedang Berlangsung', '1', StatusBadgeTone.primary),
    ('Tugas Hari Ini', '3', StatusBadgeTone.warning),
    ('Terjadwal', '2', StatusBadgeTone.info),
    ('Selesai Bulan Ini', '18', StatusBadgeTone.success),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.bottomNavClearance(context),
      ),
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _kpis.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            mainAxisExtent: 124,
          ),
          itemBuilder: (context, index) {
            final item = _kpis[index];
            return GlassContainer(
              tier: GlassTier.solid,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.servioText.caption.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.$2,
                    style: AppTypography.tabularStyle(
                      context.servioText.displayHero.copyWith(
                        color: StatusBadge.resolveToneColors(
                          colors,
                          item.$3,
                        ).foreground,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: isOnline
                          ? 'Tugas Aktif #SRV-2026-081'
                          : 'Mode Istirahat',
                      icon: PhosphorIconsFill.wrench,
                      tone: isOnline
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.warning,
                    ),
                    Text(
                      '10:00 WIB',
                      style: AppTypography.tabularStyle(
                        context.servioText.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Servis AC Split Tidak Dingin',
                style: context.servioText.h2.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Pelanggan: Rina · Kec. Kebayoran Baru, Jakarta Selatan',
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.workerHighContrast(
                label: 'Buka Daftar Pekerjaan',
                icon: PhosphorIconsBold.arrowRight,
                onPressed: onOpenJobsTab,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              PhosphorIconsFill.bookOpenText,
              size: 26,
              color: colors.primaryBright,
            ),
            title: Text(
              'Buku Saku Panduan SOP (8 Langkah)',
              style: context.servioText.h3.copyWith(color: colors.textPrimary),
            ),
            subtitle: Text(
              'Checklist APD K3, aturan diagnosis & garansi rework.',
              style: context.servioText.caption.copyWith(
                color: colors.textSecondary,
              ),
            ),
            trailing: Icon(
              PhosphorIconsRegular.caretRight,
              color: colors.textMuted,
            ),
            onTap: () => FloatingToast.show(
              context,
              message: 'Buku Saku Panduan SOP lengkap tersedia pada Phase 6.',
              type: ToastType.info,
            ),
          ),
        ),
      ],
    );
  }
}
