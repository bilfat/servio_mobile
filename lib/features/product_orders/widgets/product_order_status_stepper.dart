import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';

/// Canonical `05A` timeline stepper with 6h unpaid timer, 48h auto-complete timer, and refund banner (`CUST-19`).
class ProductOrderStatusStepper extends StatefulWidget {
  const ProductOrderStatusStepper({super.key, required this.order});

  final ProductOrderModel order;

  @override
  State<ProductOrderStatusStepper> createState() =>
      _ProductOrderStatusStepperState();
}

class _ProductOrderStatusStepperState extends State<ProductOrderStatusStepper> {
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _isUnpaidExpired = false;

  static const List<CanonicalOrderStatus> _canonicalFlow = [
    CanonicalOrderStatus.created,
    CanonicalOrderStatus.paymentPending,
    CanonicalOrderStatus.confirmed,
    CanonicalOrderStatus.processing,
    CanonicalOrderStatus.packed,
    CanonicalOrderStatus.delivering,
    CanonicalOrderStatus.delivered,
    CanonicalOrderStatus.completed,
  ];

  @override
  void initState() {
    super.initState();
    _syncTimerState();
  }

  @override
  void didUpdateWidget(covariant ProductOrderStatusStepper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.canonicalStatus != widget.order.canonicalStatus ||
        oldWidget.order.paymentDeadline != widget.order.paymentDeadline ||
        oldWidget.order.deliveredAt != widget.order.deliveredAt) {
      _syncTimerState();
    }
  }

  @override
  void dispose() {
    _stopTimer();
    super.dispose();
  }

  DateTime? _resolveTargetDeadline() {
    final order = widget.order;
    if (order.canonicalStatus.isUnpaid) {
      return order.paymentDeadline ??
          order.createdAt.add(const Duration(hours: 6));
    }
    if (order.canonicalStatus == CanonicalOrderStatus.delivered &&
        order.deliveredAt != null) {
      return order.deliveredAt!.add(const Duration(hours: 48));
    }
    return null;
  }

  void _syncTimerState() {
    final target = _resolveTargetDeadline();
    if (target == null) {
      _stopTimer();
      _remainingSeconds = 0;
      _isUnpaidExpired = false;
      return;
    }

    final diff = target.difference(DateTime.now()).inSeconds;
    _isUnpaidExpired = widget.order.canonicalStatus.isUnpaid && diff <= 0;
    _remainingSeconds = diff > 0 ? diff : 0;

    if (_remainingSeconds > 0 && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), _onTick);
    } else if (_remainingSeconds == 0) {
      _stopTimer();
    }
  }

  void _onTick(Timer timer) {
    if (!mounted) {
      timer.cancel();
      return;
    }
    final target = _resolveTargetDeadline();
    if (target == null) {
      _stopTimer();
      return;
    }
    final next = target.difference(DateTime.now()).inSeconds;
    if (next <= 0) {
      setState(() {
        _remainingSeconds = 0;
        _isUnpaidExpired = widget.order.canonicalStatus.isUnpaid;
      });
      _stopTimer();
      return;
    }
    setState(() => _remainingSeconds = next);
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final order = widget.order;
    final isCancelled = order.canonicalStatus == CanonicalOrderStatus.cancelled;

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
                Text(
                  'Status Siklus Order 05A',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: _isUnpaidExpired
                      ? 'EXPIRED / DIBATALKAN'
                      : order.canonicalStatus.labelId,
                  tone: _resolveTone(),
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (order.canonicalStatus.isUnpaid) ...[
            _buildUnpaidDeadlineBanner(context),
            const SizedBox(height: AppSpacing.md),
          ] else if (order.canonicalStatus == CanonicalOrderStatus.delivered &&
              _remainingSeconds > 0) ...[
            CountdownTimerPill(
              remainingSeconds: _remainingSeconds,
              prefixLabel: 'Auto-selesai dalam',
              tone: StatusBadgeTone.info,
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (order.cancellationRequestPending) ...[
            _InfoCalloutBanner(
              icon: PhosphorIconsFill.clockCountdown,
              tone: StatusBadgeTone.warning,
              title: 'Pengajuan Pembatalan Dikirim',
              subtitle:
                  order.cancellationSlaNote ??
                  'Menunggu persetujuan toko (maks 12 jam operasional).',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (isCancelled)
            _CancelledBranchBanner(order: order)
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < _canonicalFlow.length; i++)
                    _StepNode(
                      status: _canonicalFlow[i],
                      currentStepIndex: order.canonicalStatus.stepIndex,
                      isLast: i == _canonicalFlow.length - 1,
                    ),
                ],
              ),
            ),
          if (order.refundStatus != null || order.refundAmount != null) ...[
            const SizedBox(height: AppSpacing.md),
            _RefundStatusBanner(order: order),
          ],
        ],
      ),
    );
  }

  Widget _buildUnpaidDeadlineBanner(BuildContext context) {
    if (_isUnpaidExpired) {
      return const _InfoCalloutBanner(
        icon: PhosphorIconsFill.warningOctagon,
        tone: StatusBadgeTone.error,
        title: 'EXPIRED / DIBATALKAN',
        subtitle:
            'Batas pembayaran 6 jam telah berakhir. Pesanan otomatis dibatalkan.',
      );
    }
    return CountdownTimerPill(
      remainingSeconds: _remainingSeconds,
      prefixLabel: 'Batas bayar 6 jam:',
      tone: StatusBadgeTone.warning,
    );
  }

  StatusBadgeTone _resolveTone() {
    if (_isUnpaidExpired) return StatusBadgeTone.error;
    return switch (widget.order.canonicalStatus) {
      CanonicalOrderStatus.created ||
      CanonicalOrderStatus.paymentPending => StatusBadgeTone.warning,
      CanonicalOrderStatus.confirmed ||
      CanonicalOrderStatus.processing ||
      CanonicalOrderStatus.packed => StatusBadgeTone.primary,
      CanonicalOrderStatus.delivering => StatusBadgeTone.info,
      CanonicalOrderStatus.delivered ||
      CanonicalOrderStatus.completed => StatusBadgeTone.success,
      CanonicalOrderStatus.cancelled => StatusBadgeTone.error,
    };
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.status,
    required this.currentStepIndex,
    required this.isLast,
  });

  final CanonicalOrderStatus status;
  final int currentStepIndex;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final idx = status.stepIndex;
    final isDone = idx < currentStepIndex;
    final isActive = idx == currentStepIndex;

    final nodeBg = isDone
        ? colors.success
        : isActive
        ? colors.primary
        : colors.surfaceSoft;
    final nodeFg = (isDone || isActive)
        ? colors.contrastOn(nodeBg)
        : colors.textMuted;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 78,
          child: Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: nodeBg,
                  borderRadius: AppRadius.pillAll,
                  border: Border.all(
                    color: isActive
                        ? colors.primaryBright
                        : isDone
                        ? colors.success
                        : colors.border,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  isDone
                      ? PhosphorIconsBold.check
                      : isActive
                      ? PhosphorIconsFill.circle
                      : PhosphorIconsRegular.circle,
                  size: isDone ? 14 : 10,
                  color: nodeFg,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                status.labelId,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(
                  color: isActive
                      ? colors.primaryBright
                      : isDone
                      ? colors.textPrimary
                      : colors.textMuted,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(top: 13),
            child: Container(
              width: 18,
              height: 2,
              color: isDone ? colors.success : colors.border,
            ),
          ),
      ],
    );
  }
}

class _CancelledBranchBanner extends StatelessWidget {
  const _CancelledBranchBanner({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final reason = order.cancelReason?.trim();
    return _InfoCalloutBanner(
      icon: PhosphorIconsFill.xCircle,
      tone: StatusBadgeTone.error,
      title: 'Pesanan Dibatalkan (${order.canonicalStatus.code})',
      subtitle: (reason != null && reason.isNotEmpty)
          ? 'Alasan: $reason'
          : 'Pesanan dibatalkan sesuai ketentuan layanan 05A.',
    );
  }
}

class _RefundStatusBanner extends StatelessWidget {
  const _RefundStatusBanner({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final status = order.refundStatus ?? 'PENDING';
    final amountText = order.refundAmount != null
        ? CurrencyFormatter.formatIdr(order.refundAmount!)
        : '-';
    final isSucceeded = status == 'SUCCEEDED';

    return _InfoCalloutBanner(
      icon: isSucceeded
          ? PhosphorIconsFill.wallet
          : PhosphorIconsFill.hourglassMedium,
      tone: isSucceeded ? StatusBadgeTone.success : StatusBadgeTone.info,
      title: 'Status Refund: $status',
      subtitle: isSucceeded
          ? 'Dana $amountText telah dikembalikan ke Dompet Refund S-Pay.'
          : 'Pengajuan refund sebesar $amountText sedang diproses ke S-Pay.',
    );
  }
}

class _InfoCalloutBanner extends StatelessWidget {
  const _InfoCalloutBanner({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final StatusBadgeTone tone;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, tone);

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: palette.foreground.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: palette.foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(color: colors.textPrimary),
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
