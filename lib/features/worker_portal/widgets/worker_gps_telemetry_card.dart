import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_models.dart';

/// Worker GPS Telemetry status & session control card (`WORK-05`).
class WorkerGpsTelemetryCard extends StatelessWidget {
  const WorkerGpsTelemetryCard({
    super.key,
    required this.telemetry,
    required this.onToggleTracking,
  });

  final WorkerGpsTelemetryState telemetry;
  final VoidCallback onToggleTracking;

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
          Row(
            children: [
              Icon(
                PhosphorIconsFill.mapPinArea,
                size: 20,
                color: telemetry.isActive ? colors.success : colors.textMuted,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Pelacakan Lokasi GPS',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              StatusBadge(
                label: telemetry.isActive ? '● Sedang Aktif' : '○ Tidak Aktif',
                tone: telemetry.isActive
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Dibagikan dengan Bengkel Induk (${telemetry.sharedWithOrgName}) selama sesi kunjungan aktif.',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Koordinat: ${telemetry.coordinateLabel} · Akurasi ±${telemetry.accuracyMeters} m',
            style: AppTypography.tabularStyle(
              textTheme.microLabel.copyWith(color: colors.textPrimary),
            ),
          ),
          Text(
            'Status Sesi: ${telemetry.statusCode} · Diperbarui: ${telemetry.lastUpdatedLabel}',
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.workerHighContrast(
            label: telemetry.isActive
                ? 'Hentikan Pelacakan'
                : 'Aktifkan Pelacakan',
            icon: telemetry.isActive
                ? PhosphorIconsBold.pause
                : PhosphorIconsBold.navigationArrow,
            workerTone: telemetry.isActive
                ? WorkerButtonTone.warning
                : WorkerButtonTone.success,
            onPressed: onToggleTracking,
          ),
        ],
      ),
    );
  }
}

