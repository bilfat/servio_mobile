import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_enums.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_checkout_builder.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_transitions.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_models.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_api_service.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_json_mappers.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

/// Cached payment intent instruction details for an active `05A` checkout.
typedef CheckoutPaymentIntentMeta = ({
  String? financePaymentId,
  String? qrString,
  String? vaNumber,
  DateTime? expiresAt,
});

/// Deterministic state manager for `05A` Multi-Merchant Checkouts & Product Orders (`CUST-17`..`CUST-20`).
class ProductOrderController extends ChangeNotifier {
  ProductOrderController({
    SPayWalletController? spayWalletController,
    AfterSalesController? afterSalesController,
    OrderBarangApiService? apiService,
    FinanceApiService? financeApiService,
    bool Function()? canUseRemote,
    List<ProductOrderModel>? initialOrders,
    List<CheckoutGroupModel>? initialCheckouts,
  }) : _spayWalletController = spayWalletController,
       _afterSalesController = afterSalesController,
       _apiService = apiService,
       _financeApiService = financeApiService,
       _canUseRemote = canUseRemote,
       _orders = List<ProductOrderModel>.of(initialOrders ?? const []),
       _checkouts = List<CheckoutGroupModel>.of(initialCheckouts ?? const []);

  final SPayWalletController? _spayWalletController;
  final AfterSalesController? _afterSalesController;
  final OrderBarangApiService? _apiService;
  final FinanceApiService? _financeApiService;
  final bool Function()? _canUseRemote;
  final Map<String, CheckoutPaymentIntentMeta> _paymentIntents =
      <String, CheckoutPaymentIntentMeta>{};
  List<ProductOrderModel> _orders;
  List<CheckoutGroupModel> _checkouts;
  int _nextCheckoutSeq = 210;
  int _nextOrderSeq = 210;
  int _nextDocSeq = 300;
  bool _isSyncing = false;
  String? _syncError;
  bool _hasSyncedRemote = false;
  bool _disposed = false;

  bool get hasRemoteSupport =>
      _apiService != null && (_canUseRemote?.call() ?? true);
  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;
  bool get hasSyncedRemote => _hasSyncedRemote;

  CheckoutPaymentIntentMeta? paymentIntentFor(String checkoutId) =>
      _paymentIntents[checkoutId];

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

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

  /// Syncs customer `05A` orders from `:8005` `GET /orders`.
  Future<void> syncOrdersFromRemote() async {
    if (!hasRemoteSupport) return;
    _isSyncing = true;
    _syncError = null;
    _safeNotify();
    try {
      final fetched = await _apiService!.fetchOrders();
      _orders = List<ProductOrderModel>.of(fetched);
      _hasSyncedRemote = true;
    } catch (error) {
      _syncError = error.toString();
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Refreshes a single `05A` order detail & tracking checkpoints from `:8005`.
  Future<ProductOrderModel?> syncOrderDetailRemote(String orderId) async {
    if (!hasRemoteSupport) return findOrderById(orderId);
    try {
      final detail = await _apiService!.fetchOrderDetail(orderId);
      _upsertOrder(detail);
      _syncError = null;
      _safeNotify();
      return detail;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return findOrderById(orderId);
    }
  }

  /// Requests a live shipping & fee quote via `:8005` `POST /checkout-quotes`.
  Future<CheckoutQuoteDto?> quoteCheckoutRemote({
    required String addressId,
    List<String>? cartItemIds,
    Map<String, String>? merchantNotes,
  }) async {
    if (!hasRemoteSupport) return null;
    try {
      final quote = await _apiService!.quoteCheckout(
        addressId: addressId,
        cartItemIds: cartItemIds,
        merchantNotes: merchantNotes,
      );
      _syncError = null;
      return quote;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      rethrow;
    }
  }

  /// Creates checkout & initial payment intent on `:8005`, falling back to offline builder.
  Future<CheckoutGroupModel?> createCheckoutRemote({
    required CartController cartController,
    required String addressId,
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
  }) async {
    if (!hasRemoteSupport) {
      return createCheckoutFromCart(
        cartController: cartController,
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
    }

    _syncError = null;
    try {
      final cartIds = cartController.selectedBackendItemIds;
      final created = await _apiService!.createCheckout(
        addressId: addressId,
        cartItemIds: cartIds.isEmpty ? null : cartIds,
        merchantNotes: merchantNotes,
      );
      final intent = await _apiService.createPaymentIntent(
        checkoutGroupId: created.checkout.id,
        method: paymentChannel.code,
      );
      _paymentIntents[created.checkout.id] = (
        financePaymentId: intent.financePaymentId,
        qrString: intent.qrString,
        vaNumber: intent.vaNumber,
        expiresAt: intent.expiresAt,
      );
      final resolvedCheckout = created.checkout.copyWith(
        paymentChannel: intent.channel,
        paymentStatus: intent.status,
      );
      _upsertCheckout(resolvedCheckout);
      for (final ord in created.orders.reversed) {
        _upsertOrder(ord);
      }
      cartController.clearCheckedOutItems();
      if (cartController.hasRemoteSupport) {
        unawaited(cartController.syncFromRemote());
      }
      _safeNotify();
      return resolvedCheckout;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Switches payment channel via `:8005` payment-intents endpoint (or local offline).
  Future<CheckoutGroupModel?> switchPaymentChannelRemote(
    String checkoutId,
    ProductPaymentChannel channel,
  ) async {
    if (!hasRemoteSupport) return switchPaymentChannel(checkoutId, channel);
    try {
      final intent = await _apiService!.createPaymentIntent(
        checkoutGroupId: checkoutId,
        method: channel.code,
        forceRefresh: true,
      );
      _paymentIntents[checkoutId] = (
        financePaymentId: intent.financePaymentId,
        qrString: intent.qrString,
        vaNumber: intent.vaNumber,
        expiresAt: intent.expiresAt,
      );
      final idx = _indexOfCheckout(checkoutId);
      if (idx >= 0) {
        _checkouts[idx] = _checkouts[idx].copyWith(
          paymentChannel: intent.channel,
          paymentStatus: intent.status,
        );
        _safeNotify();
        return _checkouts[idx];
      }
      return null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Regenerates QRIS payment intent on `:8005` (or local offline).
  Future<CheckoutGroupModel?> regenerateQrRemote(String checkoutId) async {
    if (!hasRemoteSupport) return regenerateQr(checkoutId);
    try {
      final intent = await _apiService!.createPaymentIntent(
        checkoutGroupId: checkoutId,
        method: ProductPaymentChannel.qris.code,
        forceRefresh: true,
      );
      _paymentIntents[checkoutId] = (
        financePaymentId: intent.financePaymentId,
        qrString: intent.qrString,
        vaNumber: intent.vaNumber,
        expiresAt: intent.expiresAt,
      );
      final idx = _indexOfCheckout(checkoutId);
      if (idx >= 0) {
        final next = _checkouts[idx].copyWith(
          qrSeedVersion: _checkouts[idx].qrSeedVersion + 1,
          channelDeadline:
              intent.expiresAt ??
              DateTime.now().add(const Duration(minutes: 30)),
        );
        _checkouts[idx] = next;
        _safeNotify();
        return next;
      }
      return null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Fetches live payment instructions for [checkoutId] via `:8005 /checkouts/{id}/payment`.
  Future<CheckoutPaymentIntentMeta?> loadCheckoutPaymentMetaRemote(
    String checkoutId,
  ) async {
    if (!hasRemoteSupport || _apiService == null) return null;
    final resolvedId = findCheckoutById(checkoutId)?.id ?? checkoutId.trim();
    try {
      final raw = await _apiService.fetchCheckoutPayment(resolvedId);
      final instruction = asJsonMap(raw['payment_instruction']);
      var financeId =
          (raw['finance_payment_id'] ?? raw['payment_id'])?.toString();
      var qrString =
          (instruction['qr_string'] ?? raw['qr_string'])?.toString();
      var vaNumber = (instruction['va_number'] ??
              instruction['bill_key'] ??
              raw['va_number'])
          ?.toString();
      var expiresAt = asDateTime(raw['expires_at'] ?? raw['expired_at']);

      if ((vaNumber == null || vaNumber.isEmpty) &&
          (qrString == null || qrString.isEmpty) &&
          _financeApiService != null &&
          financeId != null &&
          financeId.isNotEmpty) {
        try {
          final dto = await _financeApiService.fetchPayment(financeId);
          qrString = dto.qrString ?? qrString;
          vaNumber = dto.vaNumber ?? vaNumber;
          expiresAt = dto.expiresAt ?? expiresAt;
        } catch (_) {}
      }

      final meta = (
        financePaymentId: financeId,
        qrString: qrString,
        vaNumber: vaNumber,
        expiresAt: expiresAt,
      );
      _paymentIntents[resolvedId] = meta;
      _safeNotify();
      return meta;
    } catch (_) {
      return null;
    }
  }

  /// Syncs active payment with `:8006` Finance or `:8005` Checkout projection.
  Future<CheckoutGroupModel?> verifyCheckoutPaymentRemote(
    String checkoutId,
  ) async {
    if (!hasRemoteSupport) return verifyCheckoutPayment(checkoutId);
    final idx = _indexOfCheckout(checkoutId);
    if (idx < 0) return null;

    try {
      final resolvedId = _checkouts[idx].id;
      var intentMeta = _paymentIntents[resolvedId];
      intentMeta ??= await loadCheckoutPaymentMetaRemote(resolvedId);
      if (_financeApiService != null &&
          intentMeta?.financePaymentId != null &&
          intentMeta!.financePaymentId!.isNotEmpty) {
        final synced = await _financeApiService.syncPaymentStatus(
          intentMeta.financePaymentId!,
        );
        if (synced.status == 'PAID') {
          final paidCheckout = _checkouts[idx].copyWith(
            paymentStatus: CheckoutPaymentStatus.paid,
          );
          _checkouts[idx] = paidCheckout;
          await syncOrdersFromRemote();
          _safeNotify();
          return paidCheckout;
        }
        return _checkouts[idx];
      }

      final remoteCheckout = await _apiService!.fetchCheckout(checkoutId);
      if (remoteCheckout != null) {
        _upsertCheckout(remoteCheckout);
        if (remoteCheckout.paymentStatus == CheckoutPaymentStatus.paid) {
          await syncOrdersFromRemote();
        }
        _safeNotify();
        return remoteCheckout;
      }
      return null;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Cancels an unpaid checkout on `:8005` (or offline).
  Future<CheckoutGroupModel?> cancelUnpaidCheckoutRemote(
    String checkoutId, {
    required String reason,
  }) async {
    if (!hasRemoteSupport) {
      return cancelUnpaidCheckout(checkoutId, reason: reason);
    }
    try {
      await _apiService!.cancelUnpaidCheckout(checkoutId, reason: reason);
      final result = cancelUnpaidCheckout(checkoutId, reason: reason);
      unawaited(syncOrdersFromRemote());
      return result;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Confirms delivery receipt on `:8005` (`POST /orders/{id}/confirm-received`).
  Future<ProductOrderModel?> confirmDeliveredRemote(String orderId) async {
    if (!hasRemoteSupport) return confirmDelivered(orderId);
    try {
      final updated = await _apiService!.confirmReceived(orderId);
      _upsertOrder(updated);
      _syncError = null;
      _safeNotify();
      return updated;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Cancels a `CONFIRMED` order via `:8005` (`POST /orders/{id}/cancel`).
  Future<ProductOrderModel?> cancelOrderRemote(
    String orderId, {
    required String reason,
    String reasonCode = 'CUSTOMER_CHANGED_MIND',
  }) async {
    if (!hasRemoteSupport) {
      return cancelConfirmedOrder(orderId, reason: reason);
    }
    try {
      final updated = await _apiService!.cancelOrder(
        orderId,
        reasonCode: reasonCode,
        note: reason,
      );
      _upsertOrder(updated);
      _syncError = null;
      _safeNotify();
      return updated;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Requests cancellation on a `PROCESSING` order via `:8005`.
  Future<ProductOrderModel?> requestCancellationRemote(
    String orderId, {
    required String reason,
    String reasonCode = 'CUSTOMER_CHANGED_MIND',
  }) async {
    if (!hasRemoteSupport) {
      return requestCancellationProcessing(orderId, reason: reason);
    }
    try {
      await _apiService!.requestCancellation(
        orderId,
        reasonCode: reasonCode,
        note: reason,
      );
      final updated = requestCancellationProcessing(orderId, reason: reason);
      unawaited(syncOrderDetailRemote(orderId));
      return updated;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  void _upsertCheckout(CheckoutGroupModel checkout) {
    final idx = _checkouts.indexWhere((c) => c.id == checkout.id);
    if (idx >= 0) {
      _checkouts[idx] = checkout;
    } else {
      _checkouts.insert(0, checkout);
    }
  }

  void _upsertOrder(ProductOrderModel order) {
    final idx = _orders.indexWhere((o) => o.id == order.id);
    if (idx >= 0) {
      _orders[idx] = order;
    } else {
      _orders.insert(0, order);
    }
  }

  /// Clears `05A` checkouts and product orders on customer logout.
  void resetForLogout() {
    _paymentIntents.clear();
    _isSyncing = false;
    _syncError = null;
    _hasSyncedRemote = false;
    _orders = <ProductOrderModel>[];
    _checkouts = <CheckoutGroupModel>[];
    _nextCheckoutSeq = 210;
    _nextOrderSeq = 210;
    _nextDocSeq = 300;
    _safeNotify();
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
