import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import 'product_order_action_sheets.dart';

/// Contextual `05A` action buttons and after-sales summary section (`CUST-19`).
class ProductOrderActionsSection extends StatelessWidget {
  const ProductOrderActionsSection({
    super.key,
    required this.controller,
    required this.order,
    required this.checkout,
    this.afterSalesController,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;
  final CheckoutGroupModel? checkout;
  final AfterSalesController? afterSalesController;

  bool get _isUnpaidExpired {
    if (!order.canonicalStatus.isUnpaid || order.paymentDeadline == null) {
      return false;
    }
    return !order.paymentDeadline!.isAfter(DateTime.now());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final status = order.canonicalStatus;
    final isCancelClosed =
        status == CanonicalOrderStatus.packed ||
        status == CanonicalOrderStatus.delivering;
    final slaDeadline = DateFormatter.addOperatingHours(order.createdAt, 12);
    final slaDeadlineLabel = DateFormatter.formatDateTimeWib(slaDeadline);
    final resolvedAfterSales =
        afterSalesController ?? controller.afterSalesController;
    final linkedDispute = resolvedAfterSales?.findDisputeByOrderId(order.id);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Aksi Pesanan',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (status == CanonicalOrderStatus.processing &&
              order.cancellationRequestPending) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.clockCountdown,
              tone: StatusBadgeTone.warning,
              title: 'Pengajuan Pembatalan Ditinjau Toko',
              subtitle:
                  'Batas respon toko (12 jam operasional Sen–Sab 09:00–17:00): $slaDeadlineLabel',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (isCancelClosed) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.lockKey,
              tone: StatusBadgeTone.neutral,
              title: 'Pembatalan ditutup',
              subtitle:
                  'Paket sudah dikemas atau dalam pengiriman sehingga tidak dapat dibatalkan.',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (order.isReviewed) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.star,
              tone: StatusBadgeTone.warning,
              title: 'Ulasan Anda: ${order.customerRating}/5 ★',
              subtitle: order.customerReview ?? 'Terima kasih atas ulasan Anda.',
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (order.returnRecord != null) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.arrowCounterClockwise,
              tone: StatusBadgeTone.info,
              title:
                  'Retur Diajukan (${order.returnRecord!.chosenSolution}) · ${order.returnRecord!.id}',
              subtitle:
                  '${order.returnRecord!.returnQuantity} barang · ${order.returnRecord!.reason}',
              actionLabel: 'Lihat Detail Retur',
              onActionTap: () => Navigator.of(
                context,
              ).pushNamed(RouteNames.returnDetail(order.returnRecord!.id)),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (linkedDispute != null ||
              order.warrantyClaimId != null ||
              order.returnRecord != null) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.scales,
              tone: StatusBadgeTone.info,
              title: linkedDispute != null
                  ? 'Mediasi / Komplain Aktif (${linkedDispute.id})'
                  : order.warrantyClaimId != null
                  ? 'Klaim Garansi & Mediasi (${order.warrantyClaimId})'
                  : 'Eskalasi Mediasi Retur (${order.returnRecord!.id})',
              subtitle: linkedDispute != null
                  ? 'Status: ${linkedDispute.status.labelId}. Pantau penyelesaian sengketa bersama CS SERVIO.'
                  : 'Pantau perkembangan klaim & mediasi Anda di halaman komplain.',
              actionLabel: 'Buka Kasus Mediasi',
              onActionTap: () => Navigator.of(context).pushNamed(
                RouteNames.complaintDetail(linkedDispute?.id ?? 'disp-901'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          ..._buildButtons(context, status),
        ],
      ),
    );
  }

  List<Widget> _buildButtons(
    BuildContext context,
    CanonicalOrderStatus status,
  ) {
    final actions = <Widget>[];

    void addSpacer() {
      if (actions.isNotEmpty) {
        actions.add(const SizedBox(height: AppSpacing.sm));
      }
    }

    if (status.isUnpaid && !_isUnpaidExpired) {
      actions.add(
        ServioButton.primary(
          label: 'Bayar Sekarang',
          icon: PhosphorIconsRegular.creditCard,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.productPayment(order.checkoutGroupId)),
        ),
      );
      addSpacer();
      actions.add(
        ServioButton.secondary(
          label: 'Batalkan Checkout',
          icon: PhosphorIconsRegular.xCircle,
          onPressed: () => showCancelUnpaidCheckoutModal(
            context,
            controller: controller,
            order: order,
          ),
        ),
      );
      return actions;
    }

    if (status == CanonicalOrderStatus.confirmed) {
      actions.add(
        ServioButton.secondary(
          label: 'Batalkan Pesanan (Refund 100%)',
          icon: PhosphorIconsRegular.xCircle,
          onPressed: () => showCancelConfirmedModal(
            context,
            controller: controller,
            order: order,
          ),
        ),
      );
    }

    if (status == CanonicalOrderStatus.processing &&
        !order.cancellationRequestPending) {
      addSpacer();
      actions.add(
        ServioButton.secondary(
          label: 'Ajukan Pembatalan',
          icon: PhosphorIconsRegular.clockCountdown,
          onPressed: () => showRequestCancellationModal(
            context,
            controller: controller,
            order: order,
          ),
        ),
      );
    }

    if (status == CanonicalOrderStatus.delivered) {
      addSpacer();
      actions.add(
        ServioButton.primary(
          label: 'Konfirmasi Pesanan Diterima',
          icon: PhosphorIconsRegular.checkCircle,
          onPressed: () => showConfirmDeliveredModal(
            context,
            controller: controller,
            order: order,
          ),
        ),
      );
    }

    if (status == CanonicalOrderStatus.completed) {
      addSpacer();
      actions.add(
        ServioButton.primary(
          label: order.isReviewed ? 'Lihat Ulasan Saya' : 'Beri Ulasan',
          icon: PhosphorIconsRegular.star,
          onPressed: () => showOrderReviewModal(
            context,
            controller: controller,
            order: order,
          ),
        ),
      );
      addSpacer();
      actions.add(
        ServioButton.outline(
          label: 'Halaman Ulasan Lengkap',
          icon: PhosphorIconsRegular.starHalf,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.orderReview(order.id)),
        ),
      );
    }

    if (order.returnRecord != null) {
      addSpacer();
      actions.add(
        ServioButton.primary(
          label: 'Pantau Retur',
          icon: PhosphorIconsRegular.package,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.returnDetail(order.returnRecord!.id)),
        ),
      );
    }

    if (order.returnRecord != null || order.warrantyClaimId != null) {
      final resolvedAfterSales =
          afterSalesController ?? controller.afterSalesController;
      final disputeId =
          resolvedAfterSales?.findDisputeByOrderId(order.id)?.id ?? 'disp-901';
      addSpacer();
      actions.add(
        ServioButton.outline(
          label: 'Buka Mediasi',
          icon: PhosphorIconsRegular.scales,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.complaintDetail(disputeId)),
        ),
      );
    }

    if (status == CanonicalOrderStatus.delivered ||
        status == CanonicalOrderStatus.completed) {
      if (order.returnRecord == null) {
        addSpacer();
        actions.add(
          ServioButton.outline(
            label: 'Ajukan Retur',
            icon: PhosphorIconsRegular.arrowCounterClockwise,
            onPressed: () => showProductReturnModal(
              context,
              controller: controller,
              order: order,
            ),
          ),
        );
      }
      if (order.warrantyClaimId == null) {
        addSpacer();
        actions.add(
          ServioButton.outline(
            label: 'Klaim Garansi',
            icon: PhosphorIconsRegular.shieldCheck,
            onPressed: () => showWarrantyClaimModal(
              context,
              controller: controller,
              order: order,
            ),
          ),
        );
      }
      addSpacer();
      actions.add(
        ServioButton.outline(
          label: 'Cek Kelayakan Retur / Garansi',
          icon: PhosphorIconsRegular.clipboardText,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed('${RouteNames.returnsNew}?orderId=${order.id}'),
        ),
      );
    }

    if (order.paymentStatus == CheckoutPaymentStatus.paid) {
      addSpacer();
      actions.add(
        ServioButton.outline(
          label: 'Lihat Kwitansi',
          icon: PhosphorIconsRegular.receipt,
          onPressed: () => showReceiptModal(
            context,
            order: order,
            checkout: checkout,
          ),
        ),
      );
    }

    if (status != CanonicalOrderStatus.cancelled && !status.isUnpaid) {
      addSpacer();
      actions.add(
        ServioButton.outline(
          label: 'Lacak Pengiriman',
          icon: PhosphorIconsRegular.truck,
          onPressed: () => showTrackingModal(context, order: order),
        ),
      );
    }

    if (status == CanonicalOrderStatus.cancelled &&
        order.refundStatus != null) {
      addSpacer();
      actions.add(
        ServioButton.primary(
          label: 'Buka Dompet Refund S-Pay',
          icon: PhosphorIconsRegular.wallet,
          onPressed: () => Navigator.of(context).pushNamed(RouteNames.spay),
        ),
      );
    }

    addSpacer();
    actions.add(
      ServioButton.outline(
        label: 'Chat Toko',
        icon: PhosphorIconsRegular.chatDots,
        onPressed: () => Navigator.of(context).pushNamed(
          RouteNames.chat,
          arguments: {
            'orderId': order.id,
            'target': order.merchantName,
            'partnerId': order.merchantId,
          },
        ),
      ),
    );

    return actions;
  }
}

class _AfterSalesNoteBox extends StatelessWidget {
  const _AfterSalesNoteBox({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onActionTap,
  });

  final IconData icon;
  final StatusBadgeTone tone;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = StatusBadge.resolveToneColors(colors, tone);

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: palette.foreground.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
                      style: textTheme.bodySecondary.copyWith(
                        color: palette.foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.caption.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actionLabel != null && onActionTap != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: actionLabel!,
              icon: PhosphorIconsRegular.arrowRight,
              onPressed: onActionTap,
            ),
          ],
        ],
      ),
    );
  }
}
