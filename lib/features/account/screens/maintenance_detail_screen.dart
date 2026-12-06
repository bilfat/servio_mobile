import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';
import '../models/account_feature_models.dart';

/// Periodic maintenance asset plan detail (`/maintenance/:planId`, `CUST-27`).
class MaintenanceDetailScreen extends StatefulWidget {
  const MaintenanceDetailScreen({
    super.key,
    required this.planId,
    this.controller,
  });

  final String planId;
  final AccountHubController? controller;

  @override
  State<MaintenanceDetailScreen> createState() =>
      _MaintenanceDetailScreenState();
}

class _MaintenanceDetailScreenState extends State<MaintenanceDetailScreen> {
  static const List<int> _frequencies = [1, 3, 6, 12];
  AccountHubController? _ownedController;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final plan = _controller.findMaintenancePlan(widget.planId);
        if (plan == null) {
          return FocusedPageScaffold(
            title: 'Detail Perawatan',
            body: Center(
              child: EmptyStateView(
                title: 'Rencana Perawatan Tidak Ditemukan',
                message: 'Aset perawatan tidak tersedia.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final textTheme = context.servioText;

        return FocusedPageScaffold(
          title: 'Detail Perawatan Aset',
          subtitle: plan.assetName,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: plan.status.labelId,
                          tone: switch (plan.status) {
                            MaintenanceStatus.overdue => StatusBadgeTone.error,
                            MaintenanceStatus.snoozed => StatusBadgeTone.warning,
                            MaintenanceStatus.healthy => StatusBadgeTone.success,
                          },
                        ),
                        StatusBadge(
                          label: 'ID Aset: ${plan.effectiveAssetId}',
                          tone: StatusBadgeTone.neutral,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      plan.assetName,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Lokasi: ${plan.locationLabel} · Layanan: ${plan.linkedServiceTitle}',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Jadwal berikutnya: ${plan.nextDueLabel}',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (plan.snoozeUntilLabel != null) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Ditunda s/d: ${plan.snoozeUntilLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
                    Text(
                      'Interval Pengingat Servis',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final months in _frequencies)
                          InkWell(
                            onTap: () => _controller.updateMaintenanceFrequency(
                              plan.id,
                              months,
                            ),
                            borderRadius: AppRadius.pillAll,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                                vertical: AppSpacing.sm,
                              ),
                              decoration: BoxDecoration(
                                color: plan.frequencyMonths == months
                                    ? colors.primary
                                    : colors.surfaceSoft,
                                borderRadius: AppRadius.pillAll,
                                border: Border.all(
                                  color: plan.frequencyMonths == months
                                      ? colors.primary
                                      : colors.border,
                                ),
                              ),
                              child: Text(
                                '$months Bulan',
                                style: textTheme.caption.copyWith(
                                  color: plan.frequencyMonths == months
                                      ? ServioColorTokens.onPrimary
                                      : colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      value: plan.notificationEnabled,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Aktifkan Notifikasi Pengingat'),
                      onChanged: (_) =>
                          _controller.toggleMaintenanceNotification(plan.id),
                    ),
                    SwitchListTile(
                      value: plan.whatsappReminderEnabled,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pengingat via WhatsApp'),
                      onChanged: (val) => _controller.toggleMaintenanceChannel(
                        plan.id,
                        whatsapp: val,
                      ),
                    ),
                    SwitchListTile(
                      value: plan.emailReminderEnabled,
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Pengingat via Email'),
                      onChanged: (val) => _controller.toggleMaintenanceChannel(
                        plan.id,
                        email: val,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ServioButton.primary(
                label: 'Order Servis Sekarang',
                icon: PhosphorIconsBold.wrench,
                onPressed: () => Navigator.of(context).pushNamed(
                  RouteNames.bookingsNewWith(serviceId: plan.linkedServiceId),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: 'Tunda 14 Hari',
                onPressed: () {
                  _controller.snoozeMaintenance(plan.id, days: 14);
                  FloatingToast.show(
                    context,
                    message: 'Jadwal perawatan ditunda 14 hari.',
                    type: ToastType.info,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                key: const ValueKey('maintenance_custom_snooze_btn'),
                label: 'Tunda s/d Tanggal',
                icon: PhosphorIconsRegular.calendar,
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: DateTime(2026, 12, 20),
                    firstDate: DateTime(2026, 1, 1),
                    lastDate: DateTime(2028, 12, 31),
                  );
                  if (picked == null || !context.mounted) return;
                  final m = picked.month.toString().padLeft(2, '0');
                  final d = picked.day.toString().padLeft(2, '0');
                  final formatted = '${picked.year}-$m-$d';
                  _controller.snoozeMaintenanceUntil(
                    plan.id,
                    untilLabel: formatted,
                  );
                  FloatingToast.show(
                    context,
                    message: 'Pengingat aset ditunda sampai $formatted.',
                    type: ToastType.info,
                  );
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              ServioButton.secondary(
                label: 'Tandai Selesai Servis Mandiri',
                icon: PhosphorIconsBold.checkCircle,
                onPressed: () {
                  _controller.completeSelfMaintenance(plan.id);
                  FloatingToast.show(
                    context,
                    message: 'Status aset diperbarui ke Terkontrol Baik.',
                    type: ToastType.success,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
