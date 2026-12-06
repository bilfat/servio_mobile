import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_glass.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'order_mini_progress_bar.dart';

/// Order summary card for `Pesanan Jasa` (`05B`) in `OrdersHubTab` (`CUST-12`).
class ServiceOrderCard extends StatelessWidget {
  const ServiceOrderCard({
    super.key,
    required this.order,
    this.onTap,
    this.onQuickAction,
    this.quickActionLabel,
    this.quickActionIcon,
  });

  final ServiceOrderModel order;
  final VoidCallback? onTap;
  final VoidCallback? onQuickAction;
  final String? quickActionLabel;
  final IconData? quickActionIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final textTheme = context.servioText;
    final tone = _resolveTone();
    final palette = StatusBadge.resolveToneColors(colors, tone);
    final cta = _resolveQuickAction(context);
    final priceInfo = _resolvePriceInfo();

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.22),
          width: AppGlass.borderWidth,
        ),
        boxShadow: AppShadows.card(isDark),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap:
              onTap ??
              () => Navigator.of(
                context,
              ).pushNamed(RouteNames.orderDetail(order.id)),
          borderRadius: AppRadius.cardAll,
          child: Padding(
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
                        order.orderNumber,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: order.subStatus.labelId,
                        tone: _resolveTone(),
                        icon: _resolveStatusIcon(),
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: palette.background,
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(
                          color: palette.foreground.withValues(alpha: 0.24),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsFill.wrench,
                        size: 22,
                        color: palette.foreground,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.serviceTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            _providerAndWorkerLabel(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySecondary.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                          if (order.partnerReviewReply != null &&
                              order.partnerReviewReply!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.xs),
                            const StatusBadge(
                              label: 'Ada Balasan Penyedia',
                              tone: StatusBadgeTone.info,
                              icon: PhosphorIconsFill.chatCircleText,
                              compact: true,
                            ),
                          ],
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              Icon(
                                PhosphorIconsRegular.calendarBlank,
                                size: 14,
                                color: colors.textMuted,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.caption.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                OrderMiniProgressBar(
                  key: ValueKey('order_mini_progress_${order.id}'),
                  currentStep: _resolveProgressStep(),
                  labels: const ['Order', 'Teknisi', 'Proses', 'Tuntas'],
                  accentColor: palette.foreground,
                  isCancelled:
                      order.mainStatus == ServiceOrderMainStatus.cancelled,
                ),
                Divider(height: AppSpacing.lg, color: colors.border),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            priceInfo.label,
                            style: textTheme.microLabel.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            priceInfo.valueText,
                            style: AppTypography.tabularStyle(
                              textTheme.h3.copyWith(
                                color: colors.primaryBright,
                              ),
                            ),
                          ),
                        ],
                      ),
                      _CardQuickActionButton(
                        label: quickActionLabel ?? cta.label,
                        icon: quickActionIcon ?? cta.icon,
                        isPrimary: cta.isPrimary,
                        onPressed: onQuickAction ?? cta.onTap,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _providerAndWorkerLabel() {
    final worker = order.workerName?.trim();
    if (worker == null || worker.isEmpty) {
      return order.providerName;
    }
    return '${order.providerName} · $worker';
  }

  ({String label, String valueText}) _resolvePriceInfo() {
    if (order.subStatus == ServiceOrderSubStatus.executionPending ||
        (order.subStatus == ServiceOrderSubStatus.paymentOverdue &&
            order.diagnosis != null &&
            !order.isExecutionPaid)) {
      return (
        label: 'Sisa Pelunasan',
        valueText: CurrencyFormatter.formatIdr(order.remainingExecutionPayable),
      );
    }
    if (order.diagnosis != null) {
      return (
        label: 'Total Biaya',
        valueText: CurrencyFormatter.formatIdr(order.grandTotal),
      );
    }
    if (order.surveyFee > 0) {
      return (
        label: 'Biaya Survei',
        valueText: CurrencyFormatter.formatIdr(order.surveyFee),
      );
    }
    return (label: 'Biaya Survei', valueText: 'Gratis Survei');
  }

  int _resolveProgressStep() => switch (order.mainStatus) {
    ServiceOrderMainStatus.pendingPayment => 1,
    ServiceOrderMainStatus.scheduled => 2,
    ServiceOrderMainStatus.inProgress => 3,
    ServiceOrderMainStatus.completed => 4,
    ServiceOrderMainStatus.cancelled => 1,
  };

  StatusBadgeTone _resolveTone() => switch (order.mainStatus) {
    ServiceOrderMainStatus.pendingPayment => StatusBadgeTone.warning,
    ServiceOrderMainStatus.scheduled => StatusBadgeTone.primary,
    ServiceOrderMainStatus.inProgress =>
      order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent
          ? StatusBadgeTone.warning
          : order.subStatus == ServiceOrderSubStatus.awaitingCustomerConfirmation
          ? StatusBadgeTone.success
          : StatusBadgeTone.info,
    ServiceOrderMainStatus.completed => StatusBadgeTone.success,
    ServiceOrderMainStatus.cancelled => StatusBadgeTone.error,
  };

  IconData _resolveStatusIcon() => switch (order.mainStatus) {
    ServiceOrderMainStatus.pendingPayment => PhosphorIconsFill.creditCard,
    ServiceOrderMainStatus.scheduled => PhosphorIconsFill.calendarCheck,
    ServiceOrderMainStatus.inProgress =>
      order.subStatus == ServiceOrderSubStatus.workerOtw
          ? PhosphorIconsFill.navigationArrow
          : PhosphorIconsFill.wrench,
    ServiceOrderMainStatus.completed => PhosphorIconsFill.checkCircle,
    ServiceOrderMainStatus.cancelled => PhosphorIconsFill.xCircle,
  };

  ({String label, IconData icon, bool isPrimary, VoidCallback onTap})
  _resolveQuickAction(BuildContext context) {
    final navigator = Navigator.of(context);
    if (order.mainStatus == ServiceOrderMainStatus.pendingPayment) {
      return (
        label: 'Bayar Sekarang',
        icon: PhosphorIconsRegular.creditCard,
        isPrimary: true,
        onTap: () => navigator.pushNamed(RouteNames.servicePayment(order.id)),
      );
    }
    if (order.subStatus == ServiceOrderSubStatus.workerOtw ||
        order.trackingActive) {
      return (
        label: 'Lacak Teknisi',
        icon: PhosphorIconsRegular.navigationArrow,
        isPrimary: true,
        onTap: () => navigator.pushNamed(RouteNames.trackingService(order.id)),
      );
    }
    if (order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent ||
        order.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded) {
      return (
        label: 'Tinjau Diagnosa',
        icon: PhosphorIconsRegular.fileText,
        isPrimary: true,
        onTap: () => navigator.pushNamed(RouteNames.orderDetail(order.id)),
      );
    }
    if (order.subStatus ==
            ServiceOrderSubStatus.awaitingCustomerConfirmation ||
        order.subStatus == ServiceOrderSubStatus.workFinished ||
        order.subStatus == ServiceOrderSubStatus.visitClosed) {
      return (
        label: 'Konfirmasi Selesai',
        icon: PhosphorIconsRegular.checkCircle,
        isPrimary: true,
        onTap: () => navigator.pushNamed(RouteNames.orderDetail(order.id)),
      );
    }
    if (order.mainStatus == ServiceOrderMainStatus.completed &&
        !order.isReviewed) {
      return (
        label: 'Beri Ulasan',
        icon: PhosphorIconsRegular.star,
        isPrimary: true,
        onTap: () => navigator.pushNamed(RouteNames.orderDetail(order.id)),
      );
    }
    return (
      label: 'Detail Pesanan',
      icon: PhosphorIconsRegular.caretRight,
      isPrimary: false,
      onTap: () => navigator.pushNamed(RouteNames.orderDetail(order.id)),
    );
  }
}

class _CardQuickActionButton extends StatelessWidget {
  const _CardQuickActionButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final background = isPrimary ? colors.primary : colors.surfaceSoft;
    final foreground = isPrimary
        ? ServioColorTokens.onPrimary
        : colors.primaryBright;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadius.inputAll,
            border: isPrimary ? null : Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: onPressed,
            borderRadius: AppRadius.inputAll,
            child: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      label,
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
