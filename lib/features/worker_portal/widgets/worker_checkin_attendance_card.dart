import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_operational_models.dart';

/// Non-blocking GPS Shift Check-In banner, status card & monthly punctuality recap (`WORK-01`).
class WorkerCheckinAttendanceCard extends StatelessWidget {
  const WorkerCheckinAttendanceCard({
    super.key,
    required this.controller,
    this.onRefreshRecap,
  });

  final WorkerPortalController controller;
  final Future<void> Function()? onRefreshRecap;

  Future<void> _handleCheckIn(BuildContext context) async {
    final res = await controller.submitDailyCheckIn();
    if (!context.mounted) return;
    FloatingToast.show(
      context,
      message: res.message,
      type: res.success ? ToastType.success : ToastType.error,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final overview = controller.checkInOverview;
    final today = overview?.todayCheckIn;
    final isCheckedIn = today != null || controller.isCheckedIn;
    final rule =
        overview?.scheduleRule ??
        const WorkerCheckInRule(
          expectedTime: '08:30',
          graceMinutes: 15,
          timezone: 'Asia/Jakarta',
        );
    final summary =
        overview?.summary ??
        WorkerCheckInSummary(
          totalDays: isCheckedIn ? 1 : 0,
          onTimeCount: isCheckedIn ? 1 : 0,
          lateCount: 0,
          punctualityRatePercent: isCheckedIn ? 100 : 0,
        );
    final orgName = controller.providerOrganizationName;
    final recentItems = overview?.items.take(3).toList(growable: false) ??
        const <WorkerCheckInRecord>[];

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
                size: 18,
                color: isCheckedIn ? colors.success : colors.warning,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Absensi Check-In Shift',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    if (orgName != null && orgName.isNotEmpty)
                      Text(
                        'Naungan: $orgName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.microLabel.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('worker_checkin_refresh_btn'),
                tooltip: 'Muat Ulang Rekap Absensi',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: controller.isSyncing
                    ? null
                    : () => (onRefreshRecap ?? controller.loadCheckInRecap)(),
                icon: Icon(
                  PhosphorIconsRegular.arrowsClockwise,
                  size: 18,
                  color: colors.primaryBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!isCheckedIn)
            _PendingCheckInBanner(
              rule: rule,
              isSubmitting: controller.isSubmitting,
              onSubmit: () => _handleCheckIn(context),
            )
          else
            _CheckedInBanner(
              today: today,
              fallbackLabel: controller.lastCheckInLabel,
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Ringkasan Ketepatan Waktu Bulan Ini',
            style: textTheme.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _RecapTile(
                  label: 'Total Hadir',
                  value: '${summary.totalDays}',
                  toneColor: colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _RecapTile(
                  label: 'Tepat Waktu',
                  value: '${summary.onTimeCount}',
                  toneColor: colors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _RecapTile(
                  label: 'Terlambat',
                  value: '${summary.lateCount}',
                  toneColor: colors.warning,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: _RecapTile(
                  label: 'Ketepatan',
                  value: '${summary.punctualityRatePercent}%',
                  toneColor: summary.punctualityRatePercent >= 80
                      ? colors.success
                      : colors.warning,
                ),
              ),
            ],
          ),
          if (recentItems.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Riwayat Check-In Terakhir',
              style: textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final item in recentItems)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: _CheckInHistoryRow(item: item),
              ),
          ],
        ],
      ),
    );
  }
}

class _PendingCheckInBanner extends StatelessWidget {
  const _PendingCheckInBanner({
    required this.rule,
    required this.isSubmitting,
    required this.onSubmit,
  });

  final WorkerCheckInRule rule;
  final bool isSubmitting;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      key: const Key('worker_checkin_reminder_banner'),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const StatusBadge(
                label: 'Belum Check-In Hari Ini',
                icon: PhosphorIconsFill.warningCircle,
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
              Text(
                'Jam Wajib: ${rule.expectedTime} WIB · Toleransi ${rule.graceMinutes} mnt',
                style: AppTypography.tabularStyle(
                  textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Catat kehadiran shift dengan GPS aktif sebelum memulai kunjungan lapangan. Fitur tugas tetap dapat diakses.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.workerHighContrast(
            key: const Key('worker_checkin_gps_btn'),
            label: isSubmitting
                ? 'Mengambil Lokasi GPS...'
                : 'Check-In Shift (Wajib GPS)',
            icon: PhosphorIconsBold.mapPin,
            workerTone: WorkerButtonTone.warning,
            onPressed: isSubmitting ? null : onSubmit,
          ),
        ],
      ),
    );
  }
}

class _CheckedInBanner extends StatelessWidget {
  const _CheckedInBanner({
    required this.today,
    required this.fallbackLabel,
  });

  final WorkerCheckInRecord? today;
  final String? fallbackLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isLate = today != null && !today!.isOnTime;
    final toneColor = isLate ? colors.warning : colors.success;
    final bgColor = isLate ? colors.warningSubtle : colors.successSubtle;
    final statusText = today != null
        ? (today!.isOnTime
            ? 'Tepat Waktu'
            : 'Terlambat ${today!.lateMinutes} menit')
        : 'Check-In Tercatat';
    final locText = today != null
        ? (today!.locationLabel?.trim().isNotEmpty == true
            ? today!.locationLabel!.trim()
            : '${today!.latitude.toStringAsFixed(5)}, ${today!.longitude.toStringAsFixed(5)}')
        : (fallbackLabel ?? 'Shift Aktif Hari Ini');

    return Container(
      key: const Key('worker_checkin_completed_banner'),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: toneColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: statusText,
                icon: isLate
                    ? PhosphorIconsFill.clockCountdown
                    : PhosphorIconsFill.checkCircle,
                tone: isLate ? StatusBadgeTone.warning : StatusBadgeTone.success,
                compact: true,
              ),
              if (today?.checkedInAt != null)
                Text(
                  '${WorkerPortalRemoteSync.formatWibTime(today!.checkedInAt!)} WIB',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            locText,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (today != null)
            Text(
              'GPS: ${today!.latitude.toStringAsFixed(5)}, ${today!.longitude.toStringAsFixed(5)}',
              style: AppTypography.tabularStyle(
                textTheme.microLabel.copyWith(color: colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecapTile extends StatelessWidget {
  const _RecapTile({
    required this.label,
    required this.value,
    required this.toneColor,
  });

  final String label;
  final String value;
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabularStyle(
              textTheme.h3.copyWith(color: toneColor),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _CheckInHistoryRow extends StatelessWidget {
  const _CheckInHistoryRow({required this.item});

  final WorkerCheckInRecord item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final locLabel = item.locationLabel?.trim().isNotEmpty == true
        ? item.locationLabel!.trim()
        : '${item.latitude.toStringAsFixed(4)}, ${item.longitude.toStringAsFixed(4)}';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.workDate.isNotEmpty ? item.workDate : 'Hari ini',
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                locLabel,
                style: textTheme.microLabel.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
          StatusBadge(
            label: item.isOnTime
                ? 'Tepat Waktu'
                : 'Terlambat ${item.lateMinutes} mnt',
            tone: item.isOnTime
                ? StatusBadgeTone.success
                : StatusBadgeTone.warning,
            compact: true,
          ),
        ],
      ),
    );
  }
}
