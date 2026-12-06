import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';

/// Compact active-order live tracker banner shown to Authenticated Customers (`CUST-01`).
class ActiveOrderBanner extends StatelessWidget {
  const ActiveOrderBanner({
    super.key,
    required this.onTap,
    this.orderCode = '#SRV-2026-104',
    this.title = 'Cuci AC Split & Cek Tekanan Freon',
    this.statusLabel = 'Teknisi Sedang OTW · 12 mnt',
    this.providerSubtitle = 'Sejuk Jaya Teknik · Teknisi Hendra',
    this.badgeTone = StatusBadgeTone.info,
    this.badgeIcon = PhosphorIconsFill.navigationArrow,
    this.actionLabel = 'Pantau',
  });

  factory ActiveOrderBanner.fromOrder(
    ServiceOrderModel order, {
    Key? key,
    required VoidCallback onTap,
  }) {
    final worker = order.workerName?.trim();
    final providerSubtitle = (worker != null && worker.isNotEmpty)
        ? '${order.providerName} · $worker'
        : order.providerName;

    final resolved = _resolvePresentation(order);

    return ActiveOrderBanner(
      key: key,
      onTap: onTap,
      orderCode: order.orderNumber,
      title: order.serviceTitle,
      statusLabel: resolved.statusLabel,
      providerSubtitle: providerSubtitle,
      badgeTone: resolved.tone,
      badgeIcon: resolved.icon,
      actionLabel: resolved.actionLabel,
    );
  }

  final VoidCallback onTap;
  final String orderCode;
  final String title;
  final String statusLabel;
  final String providerSubtitle;
  final StatusBadgeTone badgeTone;
  final IconData badgeIcon;
  final String actionLabel;

  static ({
    String statusLabel,
    StatusBadgeTone tone,
    IconData icon,
    String actionLabel,
  })
  _resolvePresentation(ServiceOrderModel order) {
    if (order.subStatus == ServiceOrderSubStatus.workerOtw ||
        order.trackingActive) {
      final eta = order.trackingEtaMinutes > 0
          ? ' · ${order.trackingEtaMinutes} mnt'
          : '';
      return (
        statusLabel: '${order.subStatus.labelId}$eta',
        tone: StatusBadgeTone.info,
        icon: PhosphorIconsFill.navigationArrow,
        actionLabel: 'Lacak',
      );
    }
    if (order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent ||
        order.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded) {
      return (
        statusLabel: order.subStatus.labelId,
        tone: StatusBadgeTone.warning,
        icon: PhosphorIconsFill.fileText,
        actionLabel: 'Tinjau',
      );
    }
    if (order.subStatus ==
            ServiceOrderSubStatus.awaitingCustomerConfirmation ||
        order.subStatus == ServiceOrderSubStatus.workFinished ||
        order.subStatus == ServiceOrderSubStatus.visitClosed) {
      return (
        statusLabel: order.subStatus.labelId,
        tone: StatusBadgeTone.success,
        icon: PhosphorIconsFill.checkCircle,
        actionLabel: 'Konfirmasi',
      );
    }
    if (order.mainStatus == ServiceOrderMainStatus.pendingPayment) {
      return (
        statusLabel: order.subStatus.labelId,
        tone: StatusBadgeTone.warning,
        icon: PhosphorIconsFill.creditCard,
        actionLabel: 'Bayar',
      );
    }
    if (order.mainStatus == ServiceOrderMainStatus.scheduled) {
      return (
        statusLabel: order.subStatus.labelId,
        tone: StatusBadgeTone.primary,
        icon: PhosphorIconsFill.calendarCheck,
        actionLabel: 'Pantau',
      );
    }
    return (
      statusLabel: order.subStatus.labelId,
      tone: StatusBadgeTone.info,
      icon: PhosphorIconsFill.wrench,
      actionLabel: 'Pantau',
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                          label: statusLabel,
                          icon: badgeIcon,
                          tone: badgeTone,
                          compact: true,
                        ),
                        Text(
                          orderCode,
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.h3.copyWith(
                                color: colors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              providerSubtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.skyLight,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(
                            color: colors.primaryBright.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              actionLabel,
                              style: textTheme.microLabel.copyWith(
                                color: colors.primaryBright,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 14,
                              color: colors.primaryBright,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
