import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import 'simulated_route_painter.dart';

/// Vector route-map card driven purely by `ServioColorTokens` & [TrackingStatus] (`CUST-14`).
class SimulatedRouteMapCard extends StatelessWidget {
  const SimulatedRouteMapCard({
    super.key,
    required this.trackingStatus,
    required this.etaMinutes,
    required this.distanceKm,
    required this.originLabel,
    required this.destinationLabel,
    this.workerName,
    this.latitude = -6.2615,
    this.longitude = 106.8106,
    this.lastUpdatedLabel = 'Baru saja',
    this.isTelemetryStale = false,
  });

  final TrackingStatus trackingStatus;
  final int etaMinutes;
  final double distanceKm;
  final String originLabel;
  final String destinationLabel;
  final String? workerName;
  final double latitude;
  final double longitude;
  final String lastUpdatedLabel;
  final bool isTelemetryStale;

  StatusBadgeTone _resolveTone() {
    return switch (trackingStatus) {
      TrackingStatus.departed => StatusBadgeTone.primary,
      TrackingStatus.nearby => StatusBadgeTone.warning,
      TrackingStatus.arrived => StatusBadgeTone.success,
      TrackingStatus.inactive => StatusBadgeTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final etaText = trackingStatus == TrackingStatus.inactive && etaMinutes <= 0
        ? '-'
        : '$etaMinutes menit';
    final distanceText =
        trackingStatus == TrackingStatus.inactive && distanceKm <= 0
        ? '-'
        : '${distanceKm.toStringAsFixed(1)} km';

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.mapTrifold,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Peta Rute Teknisi',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  label: trackingStatus.labelId,
                  tone: _resolveTone(),
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadius.inputAll,
            child: Container(
              height: 176,
              width: double.infinity,
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                border: Border.all(color: colors.border),
                borderRadius: AppRadius.inputAll,
              ),
              child: CustomPaint(
                painter: SimulatedRoutePainter(
                  colors: colors,
                  trackingStatus: trackingStatus,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            _MapPinChip(
                              icon: PhosphorIconsFill.wrench,
                              label: 'Bengkel',
                              color: colors.primaryBright,
                            ),
                            _MapPinChip(
                              icon: PhosphorIconsFill.house,
                              label: 'Lokasi Anda',
                              color: colors.success,
                            ),
                          ],
                        ),
                      ),
                      if (workerName != null && workerName!.trim().isNotEmpty)
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              _MapPinChip(
                                icon: PhosphorIconsFill.navigationArrow,
                                label: workerName!,
                                color: colors.secondary,
                              ),
                              _MapPinChip(
                                icon: PhosphorIconsFill.crosshair,
                                label:
                                    'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}',
                                color: colors.primaryBright,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isTelemetryStale ? colors.warningSubtle : colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: isTelemetryStale
                    ? colors.warning.withValues(alpha: 0.4)
                    : colors.border,
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Lat: ${latitude.toStringAsFixed(4)}, Lng: ${longitude.toStringAsFixed(4)}',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  'Diperbarui: $lastUpdatedLabel',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(
                      color: isTelemetryStale
                          ? colors.warning
                          : colors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: PhosphorIconsRegular.timer,
                  label: 'Estimasi Tiba',
                  value: etaText,
                  valueColor: colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _MetricTile(
                  icon: PhosphorIconsRegular.path,
                  label: 'Jarak Tersisa',
                  value: distanceText,
                  valueColor: colors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _EndpointLegend(
            originLabel: originLabel,
            destinationLabel: destinationLabel,
          ),
        ],
      ),
    );
  }
}

class _MapPinChip extends StatelessWidget {
  const _MapPinChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard.withValues(alpha: 0.92),
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.microLabel.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: colors.textMuted),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabularStyle(
              textTheme.h3.copyWith(color: valueColor),
            ),
          ),
        ],
      ),
    );
  }
}

class _EndpointLegend extends StatelessWidget {
  const _EndpointLegend({
    required this.originLabel,
    required this.destinationLabel,
  });

  final String originLabel;
  final String destinationLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Asal: $originLabel',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: 2),
          Text(
            'Tujuan: $destinationLabel',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
