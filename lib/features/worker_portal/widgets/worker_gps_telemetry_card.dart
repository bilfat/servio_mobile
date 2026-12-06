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

/// Worker GPS Telemetry status, permission simulation & session control card (`WORK-05`).
class WorkerGpsTelemetryCard extends StatelessWidget {
  const WorkerGpsTelemetryCard({
    super.key,
    required this.telemetry,
    required this.onToggleTracking,
    this.onSelectPermissionState,
  });

  final WorkerGpsTelemetryState telemetry;
  final VoidCallback onToggleTracking;
  final ValueChanged<String>? onSelectPermissionState;

  static const _permissionStates = <({String code, String label})>[
    (code: 'TRACKING_ACTIVE', label: 'Aktif'),
    (code: 'TRACKING_PENDING_PERMISSION', label: 'Menunggu Izin'),
    (code: 'TRACKING_PERMISSION_DENIED', label: 'Izin Ditolak'),
    (code: 'TRACKING_LOCATION_UNAVAILABLE', label: 'Sinyal Hilang'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isWarningState =
        telemetry.statusCode == 'TRACKING_PERMISSION_DENIED' ||
        telemetry.statusCode == 'TRACKING_LOCATION_UNAVAILABLE';

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.mapPinArea,
                    size: 20,
                    color: telemetry.isActive
                        ? colors.success
                        : colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Pelacakan Lokasi GPS',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              StatusBadge(
                label: telemetry.isActive ? '● Sedang Aktif' : '○ Tidak Aktif',
                tone: telemetry.isActive
                    ? StatusBadgeTone.success
                    : (isWarningState
                          ? StatusBadgeTone.error
                          : StatusBadgeTone.neutral),
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (isWarningState) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.error),
              ),
              child: Text(
                telemetry.statusCode == 'TRACKING_PERMISSION_DENIED'
                    ? 'Izin akses lokasi ditolak oleh perangkat. Pelacakan tidak dapat diaktifkan.'
                    : 'Sinyal GPS tidak tersedia saat ini. Periksa koneksi satelit.',
                style: textTheme.caption.copyWith(color: colors.error),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Container(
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
                  'Tujuan Berbagi Lokasi:',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '• Pemantauan perjalanan teknisi saat menuju lokasi order',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  '• Estimasi kedatangan real-time ke pelanggan tanpa tebak-tebakan',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                Text(
                  '• Tampil di Radar Pelacakan Provider (${telemetry.sharedWithOrgName})',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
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
                  'Status Telemetri Saat Ini:',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Lokasi Terakhir: ${telemetry.lastAddress}',
                  style: textTheme.microLabel.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(
                  'Koordinat: ${telemetry.coordinateLabel}',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textSecondary),
                  ),
                ),
                Text(
                  'Akurasi GPS: ± ${telemetry.accuracyMeters} meter',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textSecondary),
                  ),
                ),
                Text(
                  'Status Sesi: ${telemetry.statusCode} · Diperbarui: ${telemetry.lastUpdatedLabel}',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          if (onSelectPermissionState != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final state in _permissionStates)
                  ChoiceChip(
                    label: Text(state.label),
                    selected: telemetry.statusCode == state.code,
                    onSelected: (_) => onSelectPermissionState!(state.code),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            '* Anda memegang kendali penuh kapan lokasi dibagikan. Lokasi tidak pernah dipaksa saat istirahat.',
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
