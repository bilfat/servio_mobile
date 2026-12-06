import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Opens the chronological audit log & upcoming milestones sheet (`OrderActivityHistoryModal`).
Future<void> showOrderActivityHistorySheet(
  BuildContext context, {
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Riwayat Aktivitas Order',
    subtitle: '${order.orderNumber} · Tahap ${order.currentStage.number} dari 14',
    child: OrderActivityHistorySheet(order: order),
  );
}

/// Opens the cancellation confirmation & reason input sheet.
Future<bool?> showCancelOrderSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required String orderId,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Konfirmasi Pembatalan',
    subtitle: 'Masukkan alasan pembatalan sesuai ketentuan layanan',
    child: CancelOrderSheet(controller: controller, orderId: orderId),
  );
}

/// Chronological audit trail plus upcoming lifecycle milestones.
class OrderActivityHistorySheet extends StatelessWidget {
  const OrderActivityHistorySheet({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final upcomingStages = order.subStatus.isTerminal
        ? const <ServiceOrderStage>[]
        : ServiceOrderStage.allStages
              .where((stage) => stage.number > order.currentStage.number)
              .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Log Aktivitas Terverifikasi (${order.timeline.length})',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (order.timeline.isEmpty)
          Text(
            'Belum ada aktivitas tercatat.',
            style: textTheme.bodySecondary.copyWith(color: colors.textMuted),
          )
        else
          for (final event in order.timeline)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: event.actor,
                          tone: StatusBadgeTone.primary,
                          compact: true,
                        ),
                        Text(
                          event.timestampLabel,
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(color: colors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    event.title,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.description,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Langkah Mendatang',
          style: textTheme.caption.copyWith(
            color: colors.textMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (upcomingStages.isEmpty)
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              order.mainStatus == ServiceOrderMainStatus.completed
                  ? 'Seluruh tahapan layanan telah selesai dengan perlindungan garansi.'
                  : 'Siklus pesanan dihentikan pada status ${order.subStatus.labelId}.',
              style: textTheme.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
          )
        else
          for (final stage in upcomingStages.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.circleDashed,
                    size: 16,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Tahap ${stage.number}: ${stage.title}',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Interactive cancellation sheet requiring a non-empty reason (`>= 5` chars).
class CancelOrderSheet extends StatefulWidget {
  const CancelOrderSheet({
    super.key,
    required this.controller,
    required this.orderId,
  });

  final ServiceOrderController controller;
  final String orderId;

  @override
  State<CancelOrderSheet> createState() => _CancelOrderSheetState();
}

class _CancelOrderSheetState extends State<CancelOrderSheet> {
  final TextEditingController _reasonController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _submitCancel() {
    final reason = _reasonController.text.trim();
    if (reason.length < 5) {
      setState(() => _errorText = 'Alasan pembatalan minimal 5 karakter.');
      return;
    }

    AppMotion.mediumHaptic();
    final updated = widget.controller.cancelOrder(
      widget.orderId,
      reason: reason,
    );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Pesanan ini tidak dapat dibatalkan pada status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Pesanan ${updated.orderNumber} berhasil dibatalkan.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.controller.findOrderById(widget.orderId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                PhosphorIconsFill.warning,
                size: 20,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  order?.isSurveyPaid == true
                      ? 'Pembatalan sebelum teknisi OTW akan memproses pengembalian dana sesuai ketentuan ke S-Pay.'
                      : 'Pesanan yang dibatalkan sebelum pembayaran tidak dikenakan biaya apa pun.',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          controller: _reasonController,
          label: 'Alasan Pembatalan',
          hint: 'Contoh: Ingin menjadwalkan ulang atau salah pilih layanan',
          errorText: _errorText,
          maxLines: 3,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.secondary(
          label: 'Batalkan Pesanan',
          icon: PhosphorIconsRegular.xCircle,
          onPressed: _submitCancel,
        ),
      ],
    );
  }
}
