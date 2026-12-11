import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Warning banner rendered when GPS telemetry is stale (`TRACKING_STALE`).
class StaleTelemetryBanner extends StatelessWidget {
  const StaleTelemetryBanner({
    super.key,
    required this.lastUpdatedLabel,
    this.onRefresh,
  });

  final String lastUpdatedLabel;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.wifiSlash,
                size: 20,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sinyal GPS Terhenti (TRACKING_STALE)',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Lokasi teknisi belum diperbarui sejak $lastUpdatedLabel. Tekan Refresh untuk sinkronisasi ulang.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (onRefresh != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Refresh Lokasi Sekarang',
              icon: PhosphorIconsRegular.arrowsClockwise,
              onPressed: onRefresh,
            ),
          ],
        ],
      ),
    );
  }
}

/// Warning banner displayed when live tracking telemetry is inactive or ended.
class InactiveTelemetryBanner extends StatelessWidget {
  const InactiveTelemetryBanner({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(PhosphorIconsFill.warning, size: 20, color: colors.warning),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pelacakan Belum Aktif',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  order.subStatus.isTerminal
                      ? 'Sesi pelacakan telah berakhir karena status pesanan "${order.subStatus.labelId}".'
                      : 'Telemetri teknisi aktif otomatis saat teknisi berangkat menuju lokasi Anda.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 3-step live journey indicator (`OTW -> Dekat Lokasi -> Tiba`).
class TrackingStageProgressionCard extends StatelessWidget {
  const TrackingStageProgressionCard({super.key, required this.status});

  final TrackingStatus status;

  int get _activeStep => switch (status) {
    TrackingStatus.inactive => -1,
    TrackingStatus.departed => 0,
    TrackingStatus.nearby => 1,
    TrackingStatus.arrived => 2,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    const labels = <String>['OTW', 'Dekat Lokasi', 'Tiba'];

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Progres Perjalanan',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                Expanded(
                  child: _StageStepTile(
                    label: labels[i],
                    reached: _activeStep >= i,
                    current: _activeStep == i,
                  ),
                ),
                if (i < labels.length - 1) const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _StageStepTile extends StatelessWidget {
  const _StageStepTile({
    required this.label,
    required this.reached,
    required this.current,
  });

  final String label;
  final bool reached;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final bg = current
        ? colors.skyLight
        : reached
        ? colors.successSubtle
        : colors.surfaceSoft;
    final fg = current
        ? colors.primaryBright
        : reached
        ? colors.success
        : colors.textMuted;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.inputAll,
        border: Border.all(
          color: current ? colors.primaryBright : colors.border,
          width: current ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Icon(
            reached
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsRegular.circle,
            size: 18,
            color: fg,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.microLabel.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}

/// Summary card showing assigned technician and scheduled time slot.
class TrackingWorkerSummaryCard extends StatelessWidget {
  const TrackingWorkerSummaryCard({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.pillAll,
              border: Border.all(color: colors.border),
            ),
            alignment: Alignment.center,
            child: Icon(
              PhosphorIconsFill.userCheck,
              size: 22,
              color: colors.primaryBright,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.workerName ?? 'Menunggu Penugasan Teknisi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.providerName} · ${order.scheduledTimeLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (order.trackingDistanceKm > 0 ||
                    (order.delayMinutes != null && order.delayMinutes! > 0)) ...[
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (order.trackingDistanceKm > 0)
                        'Jarak ${order.trackingDistanceKm.toStringAsFixed(1)} km · ETA ${order.trackingEtaMinutes} menit',
                      if (order.delayMinutes != null && order.delayMinutes! > 0)
                        'Terlambat +${order.delayMinutes} menit',
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tabularStyle(
                      textTheme.microLabel.copyWith(
                        color:
                            (order.delayMinutes != null &&
                                order.delayMinutes! > 0)
                            ? colors.warning
                            : colors.primaryBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
