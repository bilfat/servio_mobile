import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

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
    this.urlLauncher,
  });

  final ServiceOrderModel? job;
  final bool isOnline;
  final ValueChanged<String> onAcceptAssignment;
  final ValueChanged<String> onStartTrip;
  final ValueChanged<String> onArriveAtLocation;
  final ValueChanged<String> onOpenJobDetail;
  final Future<bool> Function(Uri uri)? urlLauncher;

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
                if (current.delayMinutes != null && current.delayMinutes! > 0)
                  StatusBadge(
                    label: 'Terlambat +${current.delayMinutes} mnt',
                    icon: PhosphorIconsFill.clockCountdown,
                    tone: StatusBadgeTone.warning,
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
            children: [
              Icon(
                PhosphorIconsRegular.user,
                size: 16,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${current.customerName ?? 'Pelanggan Servio'} · ${current.customerPhone ?? '0812-0000-0000'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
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
                onPressed: () => _openContactDialog(
                  context,
                  current,
                  isWhatsApp: false,
                ),
              ),
              ServioButton.outline(
                label: 'WhatsApp',
                icon: PhosphorIconsRegular.whatsappLogo,
                isExpanded: false,
                onPressed: () => _openContactDialog(
                  context,
                  current,
                  isWhatsApp: true,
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
                      : 'Buka Detail Tugas',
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
        label: 'MULAI PERJALANAN',
        icon: PhosphorIconsBold.navigationArrow,
        tone: WorkerButtonTone.primary,
      ),
      ServiceOrderSubStatus.workerOtw => (
        label: 'SAYA SUDAH TIBA DI LOKASI',
        icon: PhosphorIconsBold.mapPin,
        tone: WorkerButtonTone.warning,
      ),
      _ => (
        label: 'BUKA DETAIL TUGAS',
        icon: PhosphorIconsBold.clipboardText,
        tone: WorkerButtonTone.primary,
      ),
    };
  }

  Future<void> _openContactDialog(
    BuildContext context,
    ServiceOrderModel order, {
    required bool isWhatsApp,
  }) async {
    final customerName = order.customerName ?? 'Pelanggan Servio';
    final phone = order.customerPhone ?? '0812-8899-0011';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: Text(
          isWhatsApp ? 'Koordinasi WhatsApp Pelanggan' : 'Panggilan Telepon',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pelanggan: $customerName'),
              const SizedBox(height: AppSpacing.xs),
              Text('Nomor Kontak: $phone'),
              if (isWhatsApp) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Template: "Halo $customerName, saya teknisi Servio untuk order ${order.orderNumber} (${order.serviceTitle})."',
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dlgCtx).pop(true),
            child: Text(isWhatsApp ? 'Kirim via WhatsApp' : 'Hubungi Sekarang'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
      final waPhone = cleaned.startsWith('0')
          ? '62${cleaned.substring(1)}'
          : cleaned.replaceFirst('+', '');
      final uri = isWhatsApp
          ? Uri.parse('https://wa.me/$waPhone')
          : Uri(scheme: 'tel', path: cleaned);
      var launched = false;
      if (cleaned.isNotEmpty) {
        try {
          launched = await (urlLauncher ??
              (u) => launchUrl(u, mode: LaunchMode.externalApplication))(uri);
        } catch (_) {
          launched = false;
        }
      }
      if (!context.mounted) return;
      FloatingToast.show(
        context,
        message: launched
            ? (isWhatsApp
                ? 'Membuka WhatsApp dengan $customerName ($phone).'
                : 'Menghubungi $customerName ($phone) untuk ${order.orderNumber}.')
            : 'Tidak dapat membuka aplikasi ${isWhatsApp ? 'WhatsApp' : 'telepon'} ($phone).',
        type: launched ? ToastType.info : ToastType.warning,
      );
    }
  }
}

