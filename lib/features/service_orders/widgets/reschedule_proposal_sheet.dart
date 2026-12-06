import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Opens the interactive Customer Accept / Reject Reschedule modal (`RESCHEDULE_PROPOSED`).
Future<void> showRescheduleProposalSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Usulan Jadwal Ulang Kunjungan',
    subtitle: '${order.orderNumber} · ${order.providerName}',
    child: RescheduleProposalSheet(controller: controller, order: order),
  );
}

/// Interactive banner card shown on `ServiceOrderDetailScreen` when `RESCHEDULE_PROPOSED` is active.
class RescheduleProposalCard extends StatelessWidget {
  const RescheduleProposalCard({
    super.key,
    required this.order,
    required this.onRespond,
  });

  final ServiceOrderModel order;
  final VoidCallback onRespond;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final proposedDate = order.proposedDateLabel ?? 'Besok';
    final proposedTime = order.proposedTimeLabel ?? '13:00 WIB';
    final reason =
        order.rescheduleReason ??
        'Penyesuaian rute teknisi agar pengerjaan tetap tepat waktu.';

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.calendarDots,
                    size: 20,
                    color: colors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'Usulan Jadwal Baru',
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
              const StatusBadge(
                label: 'RESCHEDULE_PROPOSED',
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal Diusulkan: $proposedDate · $proposedTime',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Alasan mitra: $reason',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Tanggapi Usulan Jadwal',
            icon: PhosphorIconsRegular.calendarCheck,
            onPressed: onRespond,
          ),
        ],
      ),
    );
  }
}

/// Interactive Customer Accept / Reject Reschedule form inside [ServioBottomSheet].
class RescheduleProposalSheet extends StatefulWidget {
  const RescheduleProposalSheet({
    super.key,
    required this.controller,
    required this.order,
  });

  final ServiceOrderController controller;
  final ServiceOrderModel order;

  @override
  State<RescheduleProposalSheet> createState() =>
      _RescheduleProposalSheetState();
}

class _RescheduleProposalSheetState extends State<RescheduleProposalSheet> {
  final TextEditingController _rejectReasonController = TextEditingController();
  bool _showRejectForm = false;
  String? _errorText;

  @override
  void dispose() {
    _rejectReasonController.dispose();
    super.dispose();
  }

  void _accept() {
    AppMotion.mediumHaptic();
    final updated = widget.controller.acceptReschedule(widget.order.id);
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Jadwal ulang tidak dapat disetujui pada status ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Jadwal baru disetujui (${updated.scheduledDateLabel} · ${updated.scheduledTimeLabel}).',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  void _reject() {
    final trimmed = _rejectReasonController.text.trim();
    if (trimmed.length < 5) {
      setState(() => _errorText = 'Alasan penolakan minimal 5 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    final updated = widget.controller.rejectReschedule(
      widget.order.id,
      reason: trimmed,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Gagal menolak usulan jadwal ulang.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Usulan jadwal ditolak dan pesanan dibatalkan.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final proposedDate = widget.order.proposedDateLabel ?? 'Besok';
    final proposedTime = widget.order.proposedTimeLabel ?? '13:00 WIB';
    final reason =
        widget.order.rescheduleReason ??
        'Penyesuaian slot teknisi dari penyedia jasa.';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwal Semula',
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
              Text(
                '${widget.order.scheduledDateLabel} · ${widget.order.scheduledTimeLabel}',
                style: AppTypography.tabularStyle(
                  textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Usulan Jadwal Baru',
                style: textTheme.caption.copyWith(color: colors.primaryBright),
              ),
              Text(
                '$proposedDate · $proposedTime',
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Alasan: $reason',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (!_showRejectForm) ...[
          ServioButton.primary(
            label: 'Terima Jadwal Baru',
            icon: PhosphorIconsRegular.checkCircle,
            onPressed: _accept,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Tolak Jadwal Ulang',
            icon: PhosphorIconsRegular.xCircle,
            onPressed: () => setState(() => _showRejectForm = true),
          ),
        ] else ...[
          ServioTextField(
            controller: _rejectReasonController,
            label: 'Alasan Penolakan Jadwal',
            hint: 'Contoh: Saya hanya bisa hadir pada jadwal pagi sebelumnya.',
            maxLines: 2,
            errorText: _errorText,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.secondary(
            label: 'Tolak & Batalkan Pesanan',
            icon: PhosphorIconsRegular.xCircle,
            onPressed: _reject,
          ),
          const SizedBox(height: AppSpacing.xs),
          ServioButton.outline(
            label: 'Kembali',
            onPressed: () => setState(() => _showRejectForm = false),
          ),
        ],
      ],
    );
  }
}
