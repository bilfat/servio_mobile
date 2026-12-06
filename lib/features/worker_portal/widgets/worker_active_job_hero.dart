import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Priority Active Task Hero card with high-contrast outdoor CTA (`WORK-01`).
class WorkerActiveJobHero extends StatelessWidget {
  const WorkerActiveJobHero({
    super.key,
    required this.job,
    required this.isOnline,
    required this.onAcceptAssignment,
    required this.onStartTrip,
    required this.onArriveAtLocation,
    required this.onOpenJobDetail,
  });

  final ServiceOrderModel? job;
  final bool isOnline;
  final ValueChanged<String> onAcceptAssignment;
  final ValueChanged<String> onStartTrip;
  final ValueChanged<String> onArriveAtLocation;
  final ValueChanged<String> onOpenJobDetail;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (job == null) {
      return GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.heroAll,
        padding: AppSpacing.heroPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusBadge(
              label: 'STANDBY LAPANGAN',
              icon: PhosphorIconsFill.checkCircle,
              tone: StatusBadgeTone.success,
              compact: true,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Tidak Ada Pekerjaan Sedang Berlangsung',
              style: textTheme.h2.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Pantau Papan Jadwal atau Tab Pekerjaan untuk penugasan masuk.',
              style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      );
    }

    final current = job!;
    final actionSpec = _resolveHeroAction(current.subStatus);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.heroAll,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
                      ? current.subStatus.labelId
                      : 'Mode Istirahat · ${current.subStatus.labelId}',
                  icon: PhosphorIconsFill.wrench,
                  tone: isOnline ? StatusBadgeTone.primary : StatusBadgeTone.warning,
                  compact: true,
                ),
                Text(
                  '${current.orderNumber} · ${current.scheduledDateLabel} ${current.scheduledTimeLabel}',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textMuted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            current.serviceTitle,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Unit: ${current.brand} — ${current.issueDetails}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsRegular.mapPin,
                size: 16,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${current.addressStreet}, ${current.cityLabel}',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              ServioButton.outline(
                label: 'Telepon',
                icon: PhosphorIconsRegular.phone,
                isExpanded: false,
                onPressed: () => FloatingToast.show(
                  context,
                  message: 'Menghubungi pelanggan ${current.orderNumber}.',
                  type: ToastType.info,
                ),
              ),
              ServioButton.outline(
                label: 'WhatsApp',
                icon: PhosphorIconsRegular.whatsappLogo,
                isExpanded: false,
                onPressed: () => FloatingToast.show(
                  context,
                  message: 'Membuka koordinasi WhatsApp untuk ${current.orderNumber}.',
                  type: ToastType.info,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.workerHighContrast(
            label: actionSpec.label,
            icon: actionSpec.icon,
            workerTone: actionSpec.tone,
            onPressed: () {
              switch (current.subStatus) {
                case ServiceOrderSubStatus.assignedPending:
                  onAcceptAssignment(current.id);
                case ServiceOrderSubStatus.workerAccepted:
                  onStartTrip(current.id);
                case ServiceOrderSubStatus.workerOtw:
                  onArriveAtLocation(current.id);
                default:
                  onOpenJobDetail(current.id);
              }
            },
          ),
          if (current.subStatus == ServiceOrderSubStatus.workerAccepted ||
              current.subStatus == ServiceOrderSubStatus.workerOtw) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => onOpenJobDetail(current.id),
                child: Text(
                  current.subStatus == ServiceOrderSubStatus.workerAccepted
                      ? 'Lihat Rute & Detail Tugas'
                      : 'Buka Lembar Kerja',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  ({String label, IconData icon, WorkerButtonTone tone}) _resolveHeroAction(
    ServiceOrderSubStatus status,
  ) {
    return switch (status) {
      ServiceOrderSubStatus.assignedPending => (
        label: 'TERIMA PENUGASAN SEKARANG',
        icon: PhosphorIconsBold.check,
        tone: WorkerButtonTone.success,
      ),
      ServiceOrderSubStatus.workerAccepted => (
        label: 'MULAI PERJALANAN (OTW)',
        icon: PhosphorIconsBold.navigationArrow,
        tone: WorkerButtonTone.primary,
      ),
      ServiceOrderSubStatus.workerOtw => (
        label: 'SAYA SUDAH TIBA DI LOKASI',
        icon: PhosphorIconsBold.mapPin,
        tone: WorkerButtonTone.warning,
      ),
      _ => (
        label: 'BUKA LEMBAR KERJA TUGAS & SOP',
        icon: PhosphorIconsBold.clipboardText,
        tone: WorkerButtonTone.primary,
      ),
    };
  }
}

