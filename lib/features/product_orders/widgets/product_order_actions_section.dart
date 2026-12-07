import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import 'product_order_action_sheets.dart';

/// Card 4 (`05A`): Secondary after-sales & digital document actions (`Aktivitas & Layanan Purnajual`).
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

  /// Returns `true` when there is at least one active record or secondary action to render.
  static bool hasContent(
    ProductOrderModel order, {
    AfterSalesController? afterSalesController,
  }) {
    final status = order.canonicalStatus;
    final linkedDispute = afterSalesController?.findDisputeByOrderId(order.id);
    final hasRecords =
        order.isReviewed ||
        order.returnRecord != null ||
        order.warrantyClaimId != null ||
        linkedDispute != null;
    final hasSecondaryActions =
        order.paymentStatus == CheckoutPaymentStatus.paid ||
        (status != CanonicalOrderStatus.cancelled && !status.isUnpaid) ||
        status == CanonicalOrderStatus.delivered ||
        status == CanonicalOrderStatus.completed;
    return hasRecords || hasSecondaryActions;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAfterSales =
        afterSalesController ?? controller.afterSalesController;
    if (!hasContent(order, afterSalesController: resolvedAfterSales)) {
      return const SizedBox.shrink();
    }

    final colors = context.servioColors;
    final textTheme = context.servioText;
    final status = order.canonicalStatus;
    final linkedDispute = resolvedAfterSales?.findDisputeByOrderId(order.id);
    final buttons = _buildSecondaryButtons(context, status);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.lifebuoy,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Aktivitas & Layanan Purnajual',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (order.isReviewed) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.star,
              tone: StatusBadgeTone.warning,
              title: 'Ulasan Anda: ${order.customerRating}/5 ★',
              subtitle:
                  order.customerReview ?? 'Terima kasih atas ulasan Anda.',
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (order.returnRecord != null) ...[
            _AfterSalesNoteBox(
              icon: PhosphorIconsFill.arrowCounterClockwise,
              tone: StatusBadgeTone.info,
              title:
                  'Retur Diajukan (${order.returnRecord!.chosenSolution}) · ${order.returnRecord!.id}',
              subtitle:
                  '${order.returnRecord!.returnQuantity} barang · ${order.returnRecord!.reason}',
              actionLabel: 'Pantau Retur',
              onActionTap: () => Navigator.of(
                context,
              ).pushNamed(RouteNames.returnDetail(order.returnRecord!.id)),
            ),
            const SizedBox(height: AppSpacing.sm),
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
            if (buttons.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          ],
          ...buttons,
        ],
      ),
    );
  }

  List<Widget> _buildSecondaryButtons(
    BuildContext context,
    CanonicalOrderStatus status,
  ) {
    final actions = <Widget>[];

    void addAction(Widget button) {
      if (actions.isNotEmpty) {
        actions.add(const SizedBox(height: AppSpacing.sm));
      }
      actions.add(button);
    }

    if (order.paymentStatus == CheckoutPaymentStatus.paid) {
      addAction(
        ServioButton.outline(
          label: 'Lihat Struk Digital',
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
      addAction(
        ServioButton.outline(
          label: 'Lacak Manifest',
          icon: PhosphorIconsRegular.truck,
          onPressed: () => showTrackingModal(context, order: order),
        ),
      );
    }

    if (status == CanonicalOrderStatus.completed) {
      addAction(
        ServioButton.outline(
          label: 'Halaman Ulasan Lengkap',
          icon: PhosphorIconsRegular.starHalf,
          onPressed: () =>
              Navigator.of(context).pushNamed(RouteNames.orderReview(order.id)),
        ),
      );
    }

    if (status == CanonicalOrderStatus.delivered ||
        status == CanonicalOrderStatus.completed) {
      if (order.returnRecord == null) {
        addAction(
          ServioButton.outline(
            label: 'Ajukan Retur Barang',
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
        addAction(
          ServioButton.outline(
            label: 'Ajukan Klaim Garansi',
            icon: PhosphorIconsRegular.shieldCheck,
            onPressed: () => showWarrantyClaimModal(
              context,
              controller: controller,
              order: order,
            ),
          ),
        );
      } else {
        addAction(
          ServioButton.outline(
            label: 'Pusat Garansi',
            icon: PhosphorIconsRegular.shieldCheck,
            onPressed: () =>
                Navigator.of(context).pushNamed(RouteNames.warranties),
          ),
        );
      }
      addAction(
        ServioButton.outline(
          label: 'Cek Kelayakan Retur / Garansi',
          icon: PhosphorIconsRegular.clipboardText,
          onPressed: () => Navigator.of(
            context,
          ).pushNamed('${RouteNames.returnsNew}?orderId=${order.id}'),
        ),
      );
    }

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
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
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
