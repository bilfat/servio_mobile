import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../shared/widgets/shopee_order_detail_cards.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_enums.dart';
import '../models/product_order_models.dart';
import 'product_order_action_sheets.dart';

/// Status-driven sticky bottom CTA bar for `05A` Product Order Detail (`CUST-19`).
class ProductOrderStickyBar extends StatelessWidget {
  const ProductOrderStickyBar({
    super.key,
    required this.controller,
    required this.order,
    this.isUnpaidExpired = false,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;
  final bool isUnpaidExpired;

  void _openChat(BuildContext context) {
    Navigator.of(context).pushNamed(
      RouteNames.chatWith(
        orderId: order.id,
        target: order.merchantName,
        partnerId: order.merchantId,
        partnerName: order.merchantName,
        partnerRole: 'merchant',
        organizationId: order.merchantId,
      ),
    );
  }

  void _openCatalog(BuildContext context) {
    Navigator.of(context).pushNamed(RouteNames.products);
  }

  @override
  Widget build(BuildContext context) {
    final spec = _resolveActions(context);

    return StickyBottomActionBar(
      primaryLabel: spec.primaryLabel,
      primaryIcon: spec.primaryIcon,
      onPrimaryPressed: spec.onPrimary,
      useBrandGradient: spec.useBrandGradient,
      secondaryLabel: spec.secondaryLabel,
      secondaryIcon: spec.secondaryIcon,
      onSecondaryPressed: spec.onSecondary,
    );
  }

  _ProductStickyActionSpec _resolveActions(BuildContext context) {
    final status = order.canonicalStatus;

    if (status.isUnpaid && !isUnpaidExpired) {
      return _ProductStickyActionSpec(
        primaryLabel: 'Bayar Sekarang',
        primaryIcon: PhosphorIconsRegular.creditCard,
        onPrimary: () => Navigator.of(
          context,
        ).pushNamed(RouteNames.productPayment(order.checkoutGroupId)),
        useBrandGradient: true,
        secondaryLabel: 'Batalkan Checkout',
        secondaryIcon: PhosphorIconsRegular.xCircle,
        onSecondary: () => showCancelUnpaidCheckoutModal(
          context,
          controller: controller,
          order: order,
        ),
      );
    }

    if (status.isUnpaid && isUnpaidExpired ||
        status == CanonicalOrderStatus.cancelled) {
      final hasRefund = order.refundAmount != null;
      return _ProductStickyActionSpec(
        primaryLabel: 'Beli Lagi',
        primaryIcon: PhosphorIconsRegular.shoppingBag,
        onPrimary: () => _openCatalog(context),
        secondaryLabel: hasRefund ? 'Cek Saldo S-Pay' : null,
        secondaryIcon: hasRefund ? PhosphorIconsRegular.wallet : null,
        onSecondary: hasRefund
            ? () => Navigator.of(context).pushNamed(RouteNames.spay)
            : null,
      );
    }

    switch (status) {
      case CanonicalOrderStatus.created:
      case CanonicalOrderStatus.paymentPending:
      case CanonicalOrderStatus.cancelled:
        // Handled explicitly above.
        return _ProductStickyActionSpec(
          primaryLabel: 'Beli Lagi',
          primaryIcon: PhosphorIconsRegular.shoppingBag,
          onPrimary: () => _openCatalog(context),
        );

      case CanonicalOrderStatus.confirmed:
        return _ProductStickyActionSpec(
          primaryLabel: 'Chat Toko',
          primaryIcon: PhosphorIconsRegular.chatDots,
          onPrimary: () => _openChat(context),
          secondaryLabel: 'Batalkan Pesanan',
          secondaryIcon: PhosphorIconsRegular.xCircle,
          onSecondary: () => showCancelConfirmedModal(
            context,
            controller: controller,
            order: order,
          ),
        );

      case CanonicalOrderStatus.processing:
        if (order.cancellationRequestPending) {
          return _ProductStickyActionSpec(
            primaryLabel: 'Chat Toko',
            primaryIcon: PhosphorIconsRegular.chatDots,
            onPrimary: () => _openChat(context),
          );
        }
        return _ProductStickyActionSpec(
          primaryLabel: 'Chat Toko',
          primaryIcon: PhosphorIconsRegular.chatDots,
          onPrimary: () => _openChat(context),
          secondaryLabel: 'Ajukan Pembatalan',
          secondaryIcon: PhosphorIconsRegular.clockCountdown,
          onSecondary: () => showRequestCancellationModal(
            context,
            controller: controller,
            order: order,
          ),
        );

      case CanonicalOrderStatus.packed:
        return _ProductStickyActionSpec(
          primaryLabel: 'Lacak Pengiriman',
          primaryIcon: PhosphorIconsRegular.truck,
          onPrimary: () => showTrackingModal(context, order: order),
          secondaryLabel: 'Chat Toko',
          secondaryIcon: PhosphorIconsRegular.chatDots,
          onSecondary: () => _openChat(context),
        );

      case CanonicalOrderStatus.delivering:
        return _ProductStickyActionSpec(
          primaryLabel: 'Lacak Pengiriman',
          primaryIcon: PhosphorIconsRegular.mapPinLine,
          onPrimary: () => Navigator.of(
            context,
          ).pushNamed(RouteNames.shipmentTracking(order.shipmentId)),
          secondaryLabel: 'Chat Toko',
          secondaryIcon: PhosphorIconsRegular.chatDots,
          onSecondary: () => _openChat(context),
        );

      case CanonicalOrderStatus.delivered:
        return _ProductStickyActionSpec(
          primaryLabel: 'Konfirmasi Pesanan Diterima',
          primaryIcon: PhosphorIconsRegular.checkCircle,
          onPrimary: () => showConfirmDeliveredModal(
            context,
            controller: controller,
            order: order,
          ),
          useBrandGradient: true,
          secondaryLabel: 'Komplain / Retur',
          secondaryIcon: PhosphorIconsRegular.arrowCounterClockwise,
          onSecondary: () => showProductReturnModal(
            context,
            controller: controller,
            order: order,
          ),
        );

      case CanonicalOrderStatus.completed:
        return _ProductStickyActionSpec(
          primaryLabel: 'Beli Lagi',
          primaryIcon: PhosphorIconsRegular.shoppingBag,
          onPrimary: () => _openCatalog(context),
          secondaryLabel: order.isReviewed ? 'Lihat Ulasan' : 'Beri Ulasan',
          secondaryIcon: PhosphorIconsRegular.star,
          onSecondary: () => showOrderReviewModal(
            context,
            controller: controller,
            order: order,
          ),
        );
    }
  }
}

class _ProductStickyActionSpec {
  const _ProductStickyActionSpec({
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    this.useBrandGradient = false,
    this.secondaryLabel,
    this.secondaryIcon,
    this.onSecondary,
  });

  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback onPrimary;
  final bool useBrandGradient;
  final String? secondaryLabel;
  final IconData? secondaryIcon;
  final VoidCallback? onSecondary;
}
