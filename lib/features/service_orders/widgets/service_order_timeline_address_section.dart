import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'order_status_hero_config.dart';

/// Top extra status strip for Card 1 (`Countdown`, `Cancelled + S-Pay 100% Refund`, `Reschedule`, `Follow-Up`).
class ServiceOrderStatusExtras extends StatelessWidget {
  const ServiceOrderStatusExtras({
    super.key,
    required this.order,
    required this.config,
    required this.onAction,
  });

  final ServiceOrderModel order;
  final OrderStatusHeroConfig config;
  final ValueChanged<OrderStatusActionType> onAction;

  /// Returns whether Card 1 should render a status extra strip above the divider.
  static bool hasExtras(ServiceOrderModel order, OrderStatusHeroConfig config) {
    final hasCountdown = config.showCountdown && order.paymentDeadline != null;
    final hasDelay = order.delayMinutes != null && order.delayMinutes! > 0;
    final isCancelledOrRejected =
        order.mainStatus == ServiceOrderMainStatus.cancelled ||
        order.providerDecisionStatus == 'REJECTED';
    final isReschedule =
        order.subStatus == ServiceOrderSubStatus.rescheduleProposed;
    final hasFollowUp = order.followUpDraft != null;
    return hasCountdown ||
        hasDelay ||
        isCancelledOrRejected ||
        isReschedule ||
        hasFollowUp;
  }

  @override
  Widget build(BuildContext context) {
    if (!hasExtras(order, config)) {
      return const SizedBox.shrink();
    }
    final hasCountdown = config.showCountdown && order.paymentDeadline != null;
    final hasDelay = order.delayMinutes != null && order.delayMinutes! > 0;
    final isCancelledOrRejected =
        order.mainStatus == ServiceOrderMainStatus.cancelled ||
        order.providerDecisionStatus == 'REJECTED';
    final isReschedule =
        order.subStatus == ServiceOrderSubStatus.rescheduleProposed;
    final hasFollowUp = order.followUpDraft != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasCountdown)
          _LiveOrderCountdown(
            deadline: order.paymentDeadline!,
            prefixLabel: config.countdownPrefix,
            tone: config.tone == StatusBadgeTone.error
                ? StatusBadgeTone.error
                : StatusBadgeTone.warning,
          ),
        if (hasDelay) ...[
          if (hasCountdown) const SizedBox(height: AppSpacing.sm),
          _OrderDelayAlertBox(order: order),
        ],
        if (isCancelledOrRejected) ...[
          if (hasCountdown || hasDelay) const SizedBox(height: AppSpacing.sm),
          _CancelledRefundAlertBox(
            order: order,
            onOpenSpay: () => onAction(OrderStatusActionType.viewSpayRefund),
          ),
        ],
        if (isReschedule) ...[
          if (hasCountdown || hasDelay || isCancelledOrRejected)
            const SizedBox(height: AppSpacing.sm),
          _InlineRescheduleNotice(
            order: order,
            onRespond: () => onAction(OrderStatusActionType.respondReschedule),
          ),
        ],
        if (hasFollowUp) ...[
          if (hasCountdown || hasDelay || isCancelledOrRejected || isReschedule)
            const SizedBox(height: AppSpacing.sm),
          _FollowUpDraftNotice(
            order: order,
            onFollowUp: () => onAction(OrderStatusActionType.rebookSurveyFree),
          ),
        ],
      ],
    );
  }
}

/// Bottom half of Card 1: Customer recipient, street address, notes & scheduled visit slot (`05B`).
class ServiceOrderAddressSection extends StatelessWidget {
  const ServiceOrderAddressSection({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final recipient = (order.customerName?.trim().isNotEmpty ?? false)
        ? order.customerName!.trim()
        : 'Pelanggan';
    final phone = order.customerPhone?.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(PhosphorIconsFill.mapPin, size: 18, color: colors.secondary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Alamat Pelanggan & Jadwal Kunjungan',
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              recipient,
              style: textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (phone.isNotEmpty)
              Text(
                phone,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${order.addressStreet}, ${order.cityLabel}',
          style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
        ),
        if (order.addressNotes.trim().isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.xsAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Catatan Akses: ${order.addressNotes}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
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
                    PhosphorIconsRegular.calendarBlank,
                    size: 16,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              StatusBadge(
                label: order.scheduleMode,
                tone: StatusBadgeTone.neutral,
                compact: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LiveOrderCountdown extends StatefulWidget {
  const _LiveOrderCountdown({
    required this.deadline,
    required this.tone,
    this.prefixLabel,
  });

  final DateTime deadline;
  final StatusBadgeTone tone;
  final String? prefixLabel;

  @override
  State<_LiveOrderCountdown> createState() => _LiveOrderCountdownState();
}

class _LiveOrderCountdownState extends State<_LiveOrderCountdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant _LiveOrderCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadline != widget.deadline) {
      _timer?.cancel();
      _start();
    }
  }

  void _start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remainingSeconds = widget.deadline
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 86400 * 30);
    return Align(
      alignment: Alignment.centerLeft,
      child: CountdownTimerPill(
        remainingSeconds: remainingSeconds,
        prefixLabel: widget.prefixLabel,
        tone: widget.tone,
      ),
    );
  }
}

class _CancelledRefundAlertBox extends StatelessWidget {
  const _CancelledRefundAlertBox({
    required this.order,
    required this.onOpenSpay,
  });

  final ServiceOrderModel order;
  final VoidCallback onOpenSpay;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isRejected =
        order.providerDecisionStatus == 'REJECTED' ||
        order.subStatus == ServiceOrderSubStatus.cancelledProviderRejected;
    final showRefund =
        order.isSurveyPaid || order.refundAmountIdr != null || isRejected;
    final refundAmount =
        order.refundAmountIdr ?? (order.surveyFee > 0 ? order.surveyFee : 50000);
    final reason = order.cancelReason?.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.errorSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.error.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(PhosphorIconsFill.xCircle, size: 18, color: colors.error),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      isRejected
                          ? 'Pesanan Ditolak oleh Mitra Toko'
                          : 'Pesanan Telah Dibatalkan',
                      style: textTheme.caption.copyWith(
                        color: colors.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              if (order.cancelledByName != null ||
                  order.cancelledAtLabel != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  [
                    if (order.cancelledByName != null)
                      'Oleh: ${order.cancelledByName}',
                    if (order.cancelledAtLabel != null) order.cancelledAtLabel!,
                  ].join(' · '),
                  style: textTheme.microLabel.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              if (reason.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '"$reason"',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showRefund) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.successSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.success.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIconsFill.shieldCheck,
                          size: 16,
                          color: colors.success,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Jaminan S-Pay 100% Refund',
                            style: textTheme.caption.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const StatusBadge(
                      label: 'Refund Sukses 100%',
                      tone: StatusBadgeTone.success,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ShopeePriceRow(
                  label: 'Nominal Pengembalian S-Pay',
                  value: CurrencyFormatter.formatIdr(refundAmount),
                  valueColor: colors.success,
                  isBold: true,
                  bottomPadding: AppSpacing.xs,
                ),
                Text(
                  'Dana dikembalikan penuh tanpa potongan ke saldo dompet S-Pay.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () {
                        AppMotion.lightHaptic();
                        onOpenSpay();
                      },
                      borderRadius: AppRadius.xsAll,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                          horizontal: AppSpacing.xs,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Cek Saldo Dompet S-Pay',
                                style: textTheme.caption.copyWith(
                                  color: colors.success,
                                  fontWeight: FontWeight.w700,
                                  decoration: TextDecoration.underline,
                                  decorationColor: colors.success,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Icon(
                              PhosphorIconsBold.arrowRight,
                              size: 13,
                              color: colors.success,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _InlineRescheduleNotice extends StatelessWidget {
  const _InlineRescheduleNotice({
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

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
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
                    size: 18,
                    color: colors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'Usulan Jadwal Baru',
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
          const SizedBox(height: AppSpacing.xs),
          Text(
            '$proposedDate · $proposedTime',
            style: AppTypography.tabularStyle(
              textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Alasan mitra: $reason',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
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

class _OrderDelayAlertBox extends StatelessWidget {
  const _OrderDelayAlertBox({required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final reason = order.delayReason?.trim().isNotEmpty == true
        ? order.delayReason!.trim()
        : 'Kendala perjalanan';

    return Container(
      key: const Key('order_detail_delay_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.clockCountdown,
            size: 18,
            color: colors.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Teknisi terlambat +${order.delayMinutes} menit — Alasan: $reason',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (order.delayedAtLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Dilaporkan: ${order.delayedAtLabel}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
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

class _FollowUpDraftNotice extends StatelessWidget {
  const _FollowUpDraftNotice({
    required this.order,
    required this.onFollowUp,
  });

  final ServiceOrderModel order;
  final VoidCallback onFollowUp;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final draft = order.followUpDraft!;
    final draftStatus = (draft.status ?? 'DRAFT').toUpperCase();
    final isDraft = draftStatus == 'DRAFT';
    final isActivated = draftStatus == 'ACTIVATED';
    final isExpired = draftStatus == 'EXPIRED';
    final hasNotes = draft.notes?.trim().isNotEmpty == true;
    final hasDate = draft.recommendedDate?.trim().isNotEmpty == true;
    final hasSlot = draft.recommendedSlot?.trim().isNotEmpty == true;
    final hasActivatedId = draft.activatedOrderId?.trim().isNotEmpty == true;
    final partsCount = draft.requiredSpareparts.length;

    final Color bgColor = isActivated
        ? colors.successSubtle
        : isExpired
            ? colors.surfaceSubtle
            : colors.warningSubtle;
    final Color borderColor = isActivated
        ? colors.success.withValues(alpha: 0.35)
        : isExpired
            ? colors.border
            : colors.warning.withValues(alpha: 0.35);
    final Color iconColor = isActivated
        ? colors.success
        : isExpired
            ? colors.textSecondary
            : colors.warning;
    final IconData iconData = isActivated
        ? PhosphorIconsFill.checkCircle
        : isExpired
            ? PhosphorIconsRegular.clockCountdown
            : PhosphorIconsFill.arrowClockwise;
    final String titleText = isActivated
        ? 'Order Lanjutan Aktif'
        : isExpired
            ? 'Draft Follow-Up Kedaluwarsa'
            : 'Tersedia Opsi Lanjutkan Perbaikan (Rp 0 Survei)';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(iconData, size: 18, color: iconColor),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  titleText,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isActivated || isExpired)
                StatusBadge(
                  label: isActivated
                      ? (hasActivatedId
                            ? '#${draft.activatedOrderId!.trim()}'
                            : 'AKTIF')
                      : 'KEDALUWARSA',
                  tone: isActivated
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isActivated
                ? 'Order lanjutan bebas biaya survei (Rp 0) telah aktif${hasActivatedId ? ' dengan ID #${draft.activatedOrderId!.trim()}' : ''}.'
                : isExpired
                    ? 'Masa berlaku draft kunjungan lanjutan ini telah berakhir.'
                    : (hasNotes ? draft.notes!.trim() : draft.diagnosisSummary),
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (isDraft) ...[
            if (hasDate || hasSlot) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Rekomendasi Jadwal: ${draft.recommendedDate ?? '-'}'
                '${hasSlot ? ' · ${draft.recommendedSlot}' : ''}',
                style: textTheme.microLabel.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (partsCount > 0) ...[
              const SizedBox(height: 2),
              Text(
                'Sparepart dibutuhkan: $partsCount item',
                style: textTheme.microLabel.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            ServioButton.primary(
              label: 'Konfirmasi Follow-Up (Rp 0)',
              icon: PhosphorIconsRegular.arrowClockwise,
              onPressed: onFollowUp,
            ),
          ],
        ],
      ),
    );
  }
}
