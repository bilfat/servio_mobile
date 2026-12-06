import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';
import '../models/account_feature_models.dart';
import 'maintenance_detail_screen.dart';

/// Periodic maintenance asset plans list (`/maintenance`, `CUST-27`).
class MaintenanceListScreen extends StatefulWidget {
  const MaintenanceListScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<MaintenanceListScreen> createState() => _MaintenanceListScreenState();
}

class _MaintenanceListScreenState extends State<MaintenanceListScreen> {
  AccountHubController? _ownedController;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  StatusBadgeTone _toneFor(MaintenanceStatus status) => switch (status) {
    MaintenanceStatus.overdue => StatusBadgeTone.error,
    MaintenanceStatus.snoozed => StatusBadgeTone.warning,
    MaintenanceStatus.healthy => StatusBadgeTone.success,
  };

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Perawatan Berkala',
      subtitle: 'Pantau jadwal servis aset rumah & kendaraan Anda',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final plans = _controller.maintenancePlans;
          final overdueCount = _controller.overdueMaintenanceCount;

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              if (overdueCount > 0) ...[
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: colors.errorSubtle,
                    borderRadius: AppRadius.cardAll,
                    border: Border.all(
                      color: colors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        PhosphorIconsFill.warningCircle,
                        color: colors.error,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Text(
                          '$overdueCount aset Anda sudah melewati jadwal servis rutin.',
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              for (final plan in plans) ...[
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            Text(
                              plan.locationLabel,
                              style: textTheme.microLabel.copyWith(
                                color: colors.textMuted,
                              ),
                            ),
                            StatusBadge(
                              label: plan.status.labelId,
                              tone: _toneFor(plan.status),
                              compact: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        plan.assetName,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Jadwal berikutnya: ${plan.nextDueLabel} · Terakhir: ${plan.lastServiceLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          ServioButton.primary(
                            label: 'Panggil Teknisi Sekarang',
                            isExpanded: false,
                            onPressed: () => Navigator.of(context).pushNamed(
                              RouteNames.bookingsNewWith(
                                serviceId: plan.linkedServiceId,
                              ),
                            ),
                          ),
                          ServioButton.outline(
                            label: 'Tunda 7 Hari',
                            isExpanded: false,
                            onPressed: () {
                              _controller.snoozeMaintenance(plan.id, days: 7);
                              FloatingToast.show(
                                context,
                                message:
                                    'Pengingat ${plan.assetName} ditunda 7 hari.',
                                type: ToastType.info,
                              );
                            },
                          ),
                          ServioButton.outline(
                            label: 'Detail →',
                            isExpanded: false,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => MaintenanceDetailScreen(
                                  planId: plan.id,
                                  controller: _controller,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          );
        },
      ),
    );
  }
}
