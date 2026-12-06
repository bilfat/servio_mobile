import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/data/mock/mock_product_orders_05a.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_enums.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_checkout_builder.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_transitions.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';

/// Deterministic state manager for `05A` Multi-Merchant Checkouts & Product Orders (`CUST-17`..`CUST-20`).
class ProductOrderController extends ChangeNotifier {
  ProductOrderController({
    SPayWalletController? spayWalletController,
    AfterSalesController? afterSalesController,
    List<ProductOrderModel>? initialOrders,
    List<CheckoutGroupModel>? initialCheckouts,
  }) : _spayWalletController = spayWalletController,
       _afterSalesController = afterSalesController,
       _orders = List<ProductOrderModel>.of(
         initialOrders ?? MockProductOrders05a.createInitialOrders(),
       ),
       _checkouts = List<CheckoutGroupModel>.of(
         initialCheckouts ?? MockProductOrders05a.createInitialCheckouts(),
       );

  final SPayWalletController? _spayWalletController;
  final AfterSalesController? _afterSalesController;
  List<ProductOrderModel> _orders;
  List<CheckoutGroupModel> _checkouts;
  int _nextCheckoutSeq = 210;
  int _nextOrderSeq = 210;
  int _nextDocSeq = 300;

  AfterSalesController? get afterSalesController => _afterSalesController;
  List<ProductOrderModel> get orders => UnmodifiableListView(_orders);
  List<CheckoutGroupModel> get checkouts => UnmodifiableListView(_checkouts);

  /// Live-mapped summary list synced with `OrdersHubTab` (`CUST-12`).
  List<ProductOrderSummaryModel> get orderSummaries => UnmodifiableListView(
    _orders.map((o) => o.toSummaryModel()).toList(growable: false),
  );

  /// Looks up a product order by [id] or normalized [orderNumber].
  ProductOrderModel? findOrderById(String id) {
    final idx = _indexOfOrder(id);
    return idx < 0 ? null : _orders[idx];
  }

  /// Looks up a checkout group by `checkout.id`, `checkoutNumber`, or linked `orderId`.
  CheckoutGroupModel? findCheckoutById(String id) {
    final idx = _indexOfCheckout(id);
    return idx < 0 ? null : _checkouts[idx];
  }

  /// Looks up a product order by [shipmentId] or [trackingCode].
  ProductOrderModel? findOrderByShipmentId(String shipmentId) {
    final normalized = shipmentId.trim();
    for (final order in _orders) {
      if (order.shipmentId == normalized || order.trackingCode == normalized) {
        return order;
      }
    }
    return null;
  }

  /// Groups `CartController.selectedItems` by merchant, creates a pending checkout,
  /// and removes only checked-out items from [cartController].
  CheckoutGroupModel? createCheckoutFromCart({
    required CartController cartController,
    required String recipientName,
    required String recipientPhone,
    required String addressStreet,
    String cityLabel = 'Jakarta Selatan, DKI Jakarta',
    double customerLatitude = -6.2442,
    double customerLongitude = 106.7988,
    ProductPaymentChannel paymentChannel = ProductPaymentChannel.qris,
    Map<String, DeliveryCourierOption> courierByMerchant =
        const <String, DeliveryCourierOption>{},
    Map<String, String> merchantNotes = const <String, String>{},
  }) {
    var nextOrderSeq = _nextOrderSeq;
    final result = ProductCheckoutBuilder.buildFromCart(
      selectedItems: cartController.selectedItems,
      checkoutSequence: _nextCheckoutSeq,
      nextOrderSequence: () => nextOrderSeq++,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      addressStreet: addressStreet,
      cityLabel: cityLabel,
      customerLatitude: customerLatitude,
      customerLongitude: customerLongitude,
      paymentChannel: paymentChannel,
      courierByMerchant: courierByMerchant,
      merchantNotes: merchantNotes,
    );
    if (result == null) return null;

    _nextCheckoutSeq++;
    _nextOrderSeq = nextOrderSeq;

    _checkouts.insert(0, result.checkout);
    for (final order in result.orders.reversed) {
      _orders.insert(0, order);
    }
    cartController.clearCheckedOutItems();
    notifyListeners();
    return result.checkout;
  }

  /// Switches active payment channel on a `PENDING` checkout (`CUST-18`).
  CheckoutGroupModel? switchPaymentChannel(
    String checkoutId,
    ProductPaymentChannel channel,
  ) {
    final idx = _indexOfCheckout(checkoutId);
    if (idx < 0) return null;
    final updated = ProductOrderTransitions.applySwitchPaymentChannel(
      _checkouts[idx],
      channel,
    );
    if (updated == null) return null;
    final linked = _orders
        .where((o) => o.checkoutGroupId == updated.id)
        .toList(growable: false);
    final feeBearingOrderId = ProductOrderTransitions.resolveFeeBearingOrderId(
      updated,
      linked,
    );
    _checkouts[idx] = updated;
    _updateOrdersInCheckout(
      updated.id,
      (ord) => ProductOrderTransitions.applyOrderPaymentChannelSwitch(
        ord,
        channel: channel,
        newPaymentFee: updated.customerPaymentFee,
        isFeeBearing: ord.id == feeBearingOrderId,
      ),
    );
    notifyListeners();
    return updated;
  }

  /// Regenerates QRIS seed and extends channel validity on a `PENDING` checkout.
  CheckoutGroupModel? regenerateQr(String checkoutId) {
    final idx = _indexOfCheckout(checkoutId);
    if (idx < 0) return null;
    final updated = ProductOrderTransitions.applyRegenerateQr(_checkouts[idx]);
    if (updated == null) return null;
    _checkouts[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Verifies payment on a `PENDING` checkout and moves all linked orders to `CONFIRMED`.
  CheckoutGroupModel? verifyCheckoutPayment(String checkoutId) {
    final idx = _indexOfCheckout(checkoutId);
    if (idx < 0) return null;
    final current = _checkouts[idx];
    if (current.paymentStatus != CheckoutPaymentStatus.pending) return null;

    final linked = _orders
        .where((o) => o.checkoutGroupId == current.id)
        .toList(growable: false);
    if (linked.isEmpty || linked.any((o) => !o.canonicalStatus.isUnpaid)) {
      return null;
    }

    final paidCheckout = current.copyWith(
      paymentStatus: CheckoutPaymentStatus.paid,
    );
    _checkouts[idx] = paidCheckout;
    _updateOrdersInCheckout(
      paidCheckout.id,
      (ord) => ProductOrderTransitions.markOrderPaidConfirmed(
        ord,
        paidCheckout.paymentChannel,
      ),
    );
    notifyListeners();
    return paidCheckout;
  }

  /// Cancels an unpaid `PENDING` checkout group and all linked `CREATED`/`PAYMENT_PENDING` orders.
  CheckoutGroupModel? cancelUnpaidCheckout(
    String checkoutId, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return null;
    final idx = _indexOfCheckout(checkoutId);
    if (idx < 0) return null;
    final current = _checkouts[idx];
    if (current.paymentStatus != CheckoutPaymentStatus.pending) return null;

    final linked = _orders
        .where((o) => o.checkoutGroupId == current.id)
        .toList(growable: false);
    if (linked.isEmpty || linked.any((o) => !o.canonicalStatus.isUnpaid)) {
      return null;
    }

    final cancelled = current.copyWith(
      paymentStatus: CheckoutPaymentStatus.cancelled,
      cancelReason: trimmed,
    );
    _checkouts[idx] = cancelled;
    _updateOrdersInCheckout(
      cancelled.id,
      (ord) => ProductOrderTransitions.markOrderUnpaidCancelled(ord, trimmed),
    );
    notifyListeners();
    return cancelled;
  }

  /// Cancels a `CONFIRMED` order directly with 100% refund into S-Pay.
  ProductOrderModel? cancelConfirmedOrder(
    String orderId, {
    required String reason,
  }) {
    final updated = _mutateOrder(
      orderId,
      (current) => ProductOrderTransitions.applyCancelConfirmedOrder(
        current,
        reason: reason,
      ),
      notify: false,
    );
    if (updated == null) return null;

    _spayWalletController?.creditRefund(
      amount: updated.totalAmount,
      source: SPayRefundSource.orderCancellation,
      referenceId: updated.id,
      title: 'Pembatalan Order ${updated.orderNumber}',
      description: reason.trim(),
      status: SPayRefundStatus.succeeded,
    );

    notifyListeners();
    return updated;
  }

  /// Requests cancellation on a `PROCESSING` order (12-hour merchant SLA).
  ProductOrderModel? requestCancellationProcessing(
    String orderId, {
    required String reason,
  }) => _mutateOrder(
    orderId,
    (current) => ProductOrderTransitions.applyRequestCancellationProcessing(
      current,
      reason: reason,
    ),
  );

  /// Confirms customer receipt on a `DELIVERED` order, transitioning to `COMPLETED`.
  ProductOrderModel? confirmDelivered(String orderId) =>
      _mutateOrder(orderId, ProductOrderTransitions.applyConfirmDelivered);

  /// Submits a product return request (`DELIVERED`/`COMPLETED`), optionally creating an S-Pay pending refund.
  ProductOrderModel? submitProductReturn(
    String orderId, {
    required List<String> itemProductIds,
    required int returnQuantity,
    required String chosenSolution,
    required String reason,
    required String description,
    List<String> photoLabels = const <String>[],
  }) {
    final returnId = 'ret-$_nextDocSeq';
    final updated = _mutateOrder(
      orderId,
      (current) => ProductOrderTransitions.applySubmitProductReturn(
        current,
        returnId: returnId,
        itemProductIds: itemProductIds,
        returnQuantity: returnQuantity,
        chosenSolution: chosenSolution,
        reason: reason,
        description: description,
        photoLabels: photoLabels,
      ),
      notify: false,
    );
    if (updated == null) return null;
    _nextDocSeq++;

    if (chosenSolution == 'REFUND' && (updated.refundAmount ?? 0) > 0) {
      _spayWalletController?.creditRefund(
        amount: updated.refundAmount!,
        source: SPayRefundSource.afterSales07,
        referenceId: updated.id,
        title: 'Pengajuan Retur ${updated.orderNumber}',
        description: reason.trim(),
        status: SPayRefundStatus.pending,
      );
    }

    final record = updated.returnRecord;
    if (record != null) {
      final primaryTitle = updated.items.isNotEmpty
          ? updated.items.first.title
          : 'Pesanan Produk ${updated.orderNumber}';
      final itemTitle = updated.items.length > 1
          ? '$primaryTitle (+${updated.items.length - 1} produk)'
          : '$primaryTitle (${record.returnQuantity} unit)';
      _afterSalesController?.registerProductReturn(
        returnId: record.id,
        orderId: updated.id,
        orderNumber: updated.orderNumber,
        itemTitle: itemTitle,
        partnerName: updated.merchantName,
        returnQuantity: record.returnQuantity,
        chosenSolution: record.chosenSolution,
        reason: record.reason,
        description: record.description,
        refundAmount: updated.refundAmount ?? updated.itemsSubtotal,
        photoLabels: record.photoLabels,
      );
    }

    notifyListeners();
    return updated;
  }

  /// Submits a warranty claim on a `DELIVERED` or `COMPLETED` product order.
  ProductOrderModel? submitWarrantyClaim(
    String orderId, {
    required String reason,
  }) {
    final claimId = 'wrm-$_nextDocSeq';
    final updated = _mutateOrder(
      orderId,
      (current) => ProductOrderTransitions.applyWarrantyClaim(
        current,
        claimId: claimId,
        reason: reason,
      ),
    );
    if (updated != null) {
      _nextDocSeq++;
      final primaryTitle = updated.items.isNotEmpty
          ? updated.items.first.title
          : 'Pesanan Produk ${updated.orderNumber}';
      _afterSalesController?.registerOrderWarrantyClaim(
        claimId: claimId,
        orderId: updated.id,
        orderNumber: updated.orderNumber,
        itemTitle: primaryTitle,
        partnerId: updated.merchantId,
        partnerName: updated.merchantName,
        category: AfterSalesCategory.product,
        reason: reason,
        claimAmountIdr: updated.itemsSubtotal,
        claimedQuantity: updated.totalQuantity,
      );
    }
    return updated;
  }

  /// Submits a 1..5 star multi-target customer rating & optional comment on a `COMPLETED` product order.
  ProductOrderModel? submitOrderReview(
    String orderId, {
    required int rating,
    String? comment,
    int? merchantRating,
    String? merchantReview,
    Map<String, int> itemRatings = const <String, int>{},
    Map<String, String> itemReviews = const <String, String>{},
    List<String> tags = const <String>[],
    List<String> photoLabels = const <String>[],
  }) => _mutateOrder(
    orderId,
    (current) => ProductOrderTransitions.applyOrderReview(
      current,
      rating: rating,
      comment: comment,
      merchantRating: merchantRating,
      merchantReview: merchantReview,
      itemRatings: itemRatings,
      itemReviews: itemReviews,
      tags: tags,
      photoLabels: photoLabels,
    ),
  );

  /// Advances a non-terminal shipment (`CONFIRMED -> PROCESSING -> PACKED -> DELIVERING -> DELIVERED`).
  ProductOrderModel? advanceShipmentCheckpoint(String shipmentId) {
    final target = findOrderByShipmentId(shipmentId);
    if (target == null) return null;
    return _mutateOrder(target.id, ProductOrderTransitions.applyAdvanceShipment);
  }

  /// Restores seeded mock state on customer logout.
  void resetForLogout() {
    _orders = List<ProductOrderModel>.of(
      MockProductOrders05a.createInitialOrders(),
    );
    _checkouts = List<CheckoutGroupModel>.of(
      MockProductOrders05a.createInitialCheckouts(),
    );
    _nextCheckoutSeq = 210;
    _nextOrderSeq = 210;
    _nextDocSeq = 300;
    notifyListeners();
  }

  void _updateOrdersInCheckout(
    String checkoutId,
    ProductOrderModel Function(ProductOrderModel order) transform,
  ) {
    for (var i = 0; i < _orders.length; i++) {
      if (_orders[i].checkoutGroupId == checkoutId) {
        _orders[i] = transform(_orders[i]);
      }
    }
  }

  ProductOrderModel? _mutateOrder(
    String orderId,
    ProductOrderModel? Function(ProductOrderModel current) transform, {
    bool notify = true,
  }) {
    final idx = _indexOfOrder(orderId);
    if (idx < 0) return null;
    final updated = transform(_orders[idx]);
    if (updated == null) return null;
    _orders[idx] = updated;
    if (notify) notifyListeners();
    return updated;
  }

  int _indexOfOrder(String id) {
    final normalized = id.trim();
    return _orders.indexWhere(
      (o) =>
          o.id == normalized ||
          o.orderNumber == normalized ||
          o.orderNumber.replaceFirst('#', '') == normalized,
    );
  }

  int _indexOfCheckout(String id) {
    final normalized = id.trim();
    return _checkouts.indexWhere(
      (c) =>
          c.id == normalized ||
          c.checkoutNumber == normalized ||
          c.orderIds.contains(normalized),
    );
  }
}
