import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';

/// Top Card 1 status extras for `05A` (6h unpaid timer, 12h cancel SLA, courier/resi, 48h POD, refund).
class ProductOrderStatusExtras extends StatelessWidget {
  const ProductOrderStatusExtras({
    super.key,
    required this.order,
    required this.isUnpaidExpired,
    this.onCountdownExpired,
  });

  final ProductOrderModel order;
  final bool isUnpaidExpired;
  final VoidCallback? onCountdownExpired;

  /// Returns `false` when no extra block is needed so [OrderTimelineAddressCard] omits empty spacing.
  static bool hasExtras(ProductOrderModel order, bool isUnpaidExpired) {
    final status = order.canonicalStatus;
    if (status.isUnpaid) return true;
    if (status == CanonicalOrderStatus.processing &&
        order.cancellationRequestPending) {
      return true;
    }
    if (status == CanonicalOrderStatus.packed ||
        status == CanonicalOrderStatus.delivering ||
        status == CanonicalOrderStatus.delivered ||
        status == CanonicalOrderStatus.cancelled) {
      return true;
    }
    if (order.failedAttempts.isNotEmpty) return true;
    return isUnpaidExpired;
  }

  @override
  Widget build(BuildContext context) {
    if (!hasExtras(order, isUnpaidExpired)) {
      return const SizedBox.shrink();
    }

    final status = order.canonicalStatus;
    final children = <Widget>[];

    void addChild(Widget child) {
      if (children.isNotEmpty) {
        children.add(const SizedBox(height: AppSpacing.sm));
      }
      children.add(child);
    }

    if (status.isUnpaid) {
      if (isUnpaidExpired) {
        addChild(
          const _StatusCalloutBox(
            icon: PhosphorIconsFill.warningOctagon,
            tone: StatusBadgeTone.error,
            title: 'EXPIRED / DIBATALKAN',
            subtitle:
                'Batas pembayaran 6 jam telah berakhir. Pesanan otomatis dibatalkan.',
          ),
        );
      } else {
        final deadline =
            order.paymentDeadline ??
            order.createdAt.add(const Duration(hours: 6));
        addChild(
          _LiveProductCountdown(
            deadline: deadline,
            prefixLabel: 'Batas bayar 6 jam:',
            tone: StatusBadgeTone.warning,
            onExpired: onCountdownExpired,
          ),
        );
      }
    }

    if (status == CanonicalOrderStatus.processing &&
        order.cancellationRequestPending) {
      final slaDeadline = DateFormatter.addOperatingHours(order.createdAt, 12);
      final slaLabel = DateFormatter.formatDateTimeWib(slaDeadline);
      addChild(
        _StatusCalloutBox(
          icon: PhosphorIconsFill.clockCountdown,
          tone: StatusBadgeTone.warning,
          title: 'Pengajuan Pembatalan Ditinjau Toko',
          subtitle:
              'Batas respon toko (12 jam operasional Sen–Sab 09:00–17:00): $slaLabel',
        ),
      );
    }

    if (status == CanonicalOrderStatus.packed ||
        status == CanonicalOrderStatus.delivering) {
      addChild(_CourierTrackingExtraBox(order: order));
    }

    if (status == CanonicalOrderStatus.delivered) {
      addChild(_DeliveredPodExtraBox(order: order));
    }

    if (order.failedAttempts.isNotEmpty &&
        status != CanonicalOrderStatus.cancelled) {
      final latest = order.failedAttempts.last;
      addChild(
        _StatusCalloutBox(
          icon: PhosphorIconsFill.warningCircle,
          tone: StatusBadgeTone.warning,
          title:
              'Catatan Kurir (${order.failedAttempts.length}x Percobaan Gagal)',
          subtitle: '${latest.dateLabel} · ${latest.reason}',
        ),
      );
    }

    if (status == CanonicalOrderStatus.cancelled) {
      addChild(_CancelledRefundExtraBox(order: order));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// Bottom half of Card 1: Shipping recipient, structured address, & landmark notes (`05A`).
class ProductOrderAddressSection extends StatelessWidget {
  const ProductOrderAddressSection({super.key, required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final note = order.merchantNote?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                  PhosphorIconsFill.mapPin,
                  size: 18,
                  color: colors.secondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    'Alamat Pengiriman',
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const StatusBadge(
              label: 'Rumah',
              tone: StatusBadgeTone.neutral,
              compact: true,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          '${order.recipientName} · ${order.recipientPhone}',
          style: AppTypography.tabularStyle(
            textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${order.addressStreet}, ${order.cityLabel}',
          style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
        ),
        if (note != null && note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
            ),
            child: Text(
              'Patokan / Catatan Alamat: $note',
              style: textTheme.caption.copyWith(color: colors.textPrimary),
            ),
          ),
        ],
      ],
    );
  }
}

class _LiveProductCountdown extends StatefulWidget {
  const _LiveProductCountdown({
    required this.deadline,
    required this.prefixLabel,
    required this.tone,
    this.onExpired,
    this.alignLeft = true,
  });

  final DateTime deadline;
  final String prefixLabel;
  final StatusBadgeTone tone;
  final VoidCallback? onExpired;
  final bool alignLeft;

  @override
  State<_LiveProductCountdown> createState() => _LiveProductCountdownState();
}

class _LiveProductCountdownState extends State<_LiveProductCountdown> {
  Timer? _timer;
  bool _notifiedExpired = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(covariant _LiveProductCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.deadline != widget.deadline) {
      _notifiedExpired = false;
      _timer?.cancel();
      _start();
    }
  }

  void _start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final remaining = widget.deadline.difference(DateTime.now()).inSeconds;
      if (remaining <= 0 && !_notifiedExpired) {
        _notifiedExpired = true;
        _timer?.cancel();
        widget.onExpired?.call();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.deadline
        .difference(DateTime.now())
        .inSeconds
        .clamp(0, 86400 * 30);
    final pill = CountdownTimerPill(
      remainingSeconds: remaining,
      prefixLabel: widget.prefixLabel,
      tone: widget.tone,
    );
    if (!widget.alignLeft) return pill;
    return Align(alignment: Alignment.centerLeft, child: pill);
  }
}

class _CourierTrackingExtraBox extends StatelessWidget {
  const _CourierTrackingExtraBox({required this.order});

  final ProductOrderModel order;

  Future<void> _copyText(
    BuildContext context, {
    required String text,
    required String toastMessage,
  }) async {
    AppMotion.selectionHaptic();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    FloatingToast.show(context, message: toastMessage, type: ToastType.success);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isGosend = order.courier == DeliveryCourierOption.gosend;
    final driverPhone = order.courierDriverPhone?.trim();
    final hasDriverPhone = driverPhone != null && driverPhone.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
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
              StatusBadge(
                label: isGosend ? 'GoSend' : 'Kurir Toko',
                icon: PhosphorIconsFill.truck,
                tone: StatusBadgeTone.info,
                compact: true,
              ),
              Text(
                order.courier.etaLabel,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nomor Resi · ${order.courier.label}',
                      style: textTheme.microLabel.copyWith(
                        color: colors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      order.trackingCode,
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => _copyText(
                  context,
                  text: order.trackingCode,
                  toastMessage: 'Resi ${order.trackingCode} disalin',
                ),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Salin Nomor Resi',
                icon: Icon(
                  PhosphorIconsRegular.copy,
                  size: 18,
                  color: colors.primaryBright,
                ),
              ),
            ],
          ),
          if (order.courierDriverName != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              hasDriverPhone
                  ? 'Kurir: ${order.courierDriverName} · $driverPhone'
                  : 'Kurir: ${order.courierDriverName}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (!isGosend && hasDriverPhone) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: ServioButton.outline(
                    label: 'Telepon',
                    icon: PhosphorIconsRegular.phone,
                    onPressed: () => _copyText(
                      context,
                      text: driverPhone,
                      toastMessage: 'Nomor driver $driverPhone disalin.',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ServioButton.outline(
                    label: 'WA Kurir',
                    icon: PhosphorIconsRegular.whatsappLogo,
                    onPressed: () => _copyText(
                      context,
                      text: driverPhone,
                      toastMessage: 'Nomor WA kurir $driverPhone disalin.',
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              isGosend
                  ? (order.hasValidTrackingUrl
                        ? 'Tautan GoSend tersedia di halaman Lacak Pengiriman.'
                        : 'GoSend dipesan manual oleh toko (tanpa tautan eksternal).')
                  : 'Diantar langsung oleh armada toko tanpa live GPS.',
              style: textTheme.microLabel.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Pembatalan ditutup — paket sudah dikemas atau dalam pengiriman.',
            style: textTheme.microLabel.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveredPodExtraBox extends StatelessWidget {
  const _DeliveredPodExtraBox({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final deliveredAt = order.deliveredAt;
    final autoCompleteDeadline = deliveredAt?.add(const Duration(hours: 48));
    final remainingSeconds = autoCompleteDeadline != null
        ? autoCompleteDeadline.difference(DateTime.now()).inSeconds
        : 0;
    final pod = order.pod;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const StatusBadge(
              label: 'Auto-Selesai 48 Jam',
              icon: PhosphorIconsFill.clockCountdown,
              tone: StatusBadgeTone.info,
              compact: true,
            ),
            if (autoCompleteDeadline != null && remainingSeconds > 0)
              _LiveProductCountdown(
                deadline: autoCompleteDeadline,
                prefixLabel: 'Auto-selesai dalam',
                tone: StatusBadgeTone.info,
                alignLeft: false,
              ),
          ],
        ),
        if (pod != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.successSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.success.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsFill.camera,
                  size: 16,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'POD diterima oleh ${pod.recipientName} · ${pod.photos.take(4).length} foto bukti tersedia di bawah',
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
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

class _CancelledRefundExtraBox extends StatelessWidget {
  const _CancelledRefundExtraBox({required this.order});

  final ProductOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final reason = order.cancelReason?.trim();
    final hasRefund = order.refundStatus != null || order.refundAmount != null;
    final refundStatus = order.refundStatus ?? 'PENDING';
    final isSucceeded = refundStatus == 'SUCCEEDED';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _StatusCalloutBox(
          icon: PhosphorIconsFill.xCircle,
          tone: StatusBadgeTone.error,
          title: 'Pesanan Dibatalkan (${order.canonicalStatus.code})',
          subtitle: (reason != null && reason.isNotEmpty)
              ? 'Alasan: $reason · Oleh: Pelanggan / Sistem'
              : 'Pesanan dibatalkan sesuai ketentuan layanan 05A.',
        ),
        if (hasRefund) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: AppSpacing.cardPadding,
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
                          PhosphorIconsFill.wallet,
                          size: 16,
                          color: colors.success,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Refund Finance 06',
                            style: textTheme.caption.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    StatusBadge(
                      label: refundStatus,
                      tone: isSucceeded
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.info,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ShopeePriceRow(
                  label: 'Nominal Refund',
                  value: order.refundAmount != null
                      ? CurrencyFormatter.formatIdr(order.refundAmount!)
                      : '-',
                  isBold: true,
                  valueColor: colors.success,
                ),
                const ShopeePriceRow(
                  label: 'Tujuan',
                  value: 'Saldo Customer S-Pay',
                  isTabular: false,
                  bottomPadding: 0,
                ),
                const SizedBox(height: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      onTap: () {
                        AppMotion.lightHaptic();
                        Navigator.of(context).pushNamed(RouteNames.spay);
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
                                'Cek Saldo S-Pay',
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

class _StatusCalloutBox extends StatelessWidget {
  const _StatusCalloutBox({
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
          Icon(icon, size: 18, color: palette.foreground),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(color: colors.textSecondary),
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
