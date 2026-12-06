import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_service_cycle_docs.dart';
import 'package:servio_mobile/data/mock/mock_service_orders.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_booking_factory.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_doc_helpers.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Deterministic frontend state manager for `05B` Service Orders, Quotations, Proofs, and Product Summaries.
class ServiceOrderController extends ChangeNotifier {
  ServiceOrderController()
    : _orders = List<ServiceOrderModel>.of(
        MockServiceOrders.createInitialOrders(),
      ),
      _quotations = List<QuotationModel>.of(
        MockServiceCycleDocs.createInitialQuotations(),
      ),
      _proofReviews = List<ProofReviewModel>.of(
        MockServiceCycleDocs.createInitialProofReviews(),
      ),
      _productOrders = List<ProductOrderSummaryModel>.of(
        MockServiceCycleDocs.createInitialProductOrders(),
      );

  List<ServiceOrderModel> _orders;
  List<QuotationModel> _quotations;
  List<ProofReviewModel> _proofReviews;
  List<ProductOrderSummaryModel> _productOrders;
  int _nextSequence = 110;

  List<ServiceOrderModel> get orders => UnmodifiableListView(_orders);
  List<QuotationModel> get quotations => UnmodifiableListView(_quotations);
  List<ProofReviewModel> get proofReviews =>
      UnmodifiableListView(_proofReviews);
  List<ProductOrderSummaryModel> get productOrders =>
      UnmodifiableListView(_productOrders);

  /// Returns the primary non-terminal order currently in active live tracking, if any.
  ServiceOrderModel? get activeTrackingOrder {
    for (final order in _orders) {
      if (!order.subStatus.isTerminal &&
          (order.trackingActive ||
              order.subStatus == ServiceOrderSubStatus.workerOtw)) {
        return order;
      }
    }
    return null;
  }

  /// Looks up a service order by [id] or normalized [orderNumber].
  ServiceOrderModel? findOrderById(String id) {
    final idx = _indexOfOrder(id);
    return idx < 0 ? null : _orders[idx];
  }

  /// Looks up a quotation by [id] or [orderId].
  QuotationModel? findQuotationById(String id) {
    final normalized = id.trim();
    for (final qt in _quotations) {
      if (qt.id == normalized || qt.orderId == normalized) {
        return qt;
      }
    }
    return null;
  }

  /// Looks up a proof review by [orderId] or proof [id].
  ProofReviewModel? findProofReviewByOrderId(String orderId) {
    final normalized = orderId.trim();
    for (final proof in _proofReviews) {
      if (proof.orderId == normalized || proof.id == normalized) {
        return proof;
      }
    }
    return null;
  }

  /// Creates a new `05B` booking from the 4-step wizard (`CUST-11`).
  ServiceOrderModel createBooking({
    required String serviceId,
    required String serviceTitle,
    required String providerId,
    required String providerName,
    required String brand,
    required String issueDetails,
    List<String> attachmentNames = const <String>[],
    required String addressStreet,
    String addressNotes = '',
    required String cityCode,
    required String cityLabel,
    required String scheduleMode,
    required String scheduledDateLabel,
    required String scheduledTimeLabel,
    required int surveyFee,
    int platformFee = 0,
    ServicePaymentMethod? paymentMethod,
    bool markSurveyPaid = false,
  }) {
    final created = ServiceOrderBookingFactory.buildNewBooking(
      sequence: _nextSequence++,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      providerId: providerId,
      providerName: providerName,
      brand: brand,
      issueDetails: issueDetails,
      attachmentNames: attachmentNames,
      addressStreet: addressStreet,
      addressNotes: addressNotes,
      cityCode: cityCode,
      cityLabel: cityLabel,
      scheduleMode: scheduleMode,
      scheduledDateLabel: scheduledDateLabel,
      scheduledTimeLabel: scheduledTimeLabel,
      surveyFee: surveyFee,
      platformFee: platformFee,
      paymentMethod: paymentMethod,
      markSurveyPaid: markSurveyPaid,
    );
    _orders.insert(0, created);
    notifyListeners();
    return created;
  }

  /// Pays either the initial survey fee or the approved execution bill.
  ServiceOrderModel? payOrder(
    String orderId, {
    required ServicePaymentMethod method,
  }) => _mutateOrder(
    orderId,
    (current) => ServiceOrderTransitions.applyPayment(current, method: method),
  );

  /// Approves the technician's diagnosis proposal and transitions to payment or ready-to-execute.
  ServiceOrderModel? approveDiagnosis(String orderId) {
    final updated = _mutateOrder(
      orderId,
      ServiceOrderTransitions.applyDiagnosisApproval,
      notify: false,
    );
    if (updated == null) return null;
    ServiceOrderDocHelpers.syncQuotationStatus(
      _quotations,
      updated.id,
      QuotationStatus.accepted,
    );
    notifyListeners();
    return updated;
  }

  /// Rejects the diagnosis proposal with a mandatory non-empty [rejectReason].
  ServiceOrderModel? rejectDiagnosis(
    String orderId, {
    required String rejectReason,
  }) {
    final updated = _mutateOrder(
      orderId,
      (current) => ServiceOrderTransitions.applyDiagnosisRejection(
        current,
        rejectReason: rejectReason,
      ),
      notify: false,
    );
    if (updated == null) return null;
    ServiceOrderDocHelpers.syncQuotationStatus(
      _quotations,
      updated.id,
      QuotationStatus.rejected,
    );
    notifyListeners();
    return updated;
  }

  /// Updates sparepart sources, increments diagnosis version, and recalculates line totals (`Rp 0` for `customerOwn`).
  ServiceOrderModel? updateSparepartSources(
    String orderId,
    List<ServiceOrderSparepartItem> updatedParts,
  ) {
    final updated = _mutateOrder(
      orderId,
      (current) =>
          ServiceOrderTransitions.applySparepartSources(current, updatedParts),
      notify: false,
    );
    if (updated == null) return null;
    ServiceOrderDocHelpers.syncQuotationTotals(_quotations, updated);
    notifyListeners();
    return updated;
  }

  /// Confirms service completion and releases Escrow funds to the provider.
  ServiceOrderModel? confirmCompletion(String orderId) =>
      _mutateOrder(orderId, ServiceOrderTransitions.applyCompletion);

  /// Cancels an active booking or unpaid order with a mandatory [reason].
  ServiceOrderModel? cancelOrder(String orderId, {required String reason}) =>
      _mutateOrder(
        orderId,
        (current) =>
            ServiceOrderTransitions.applyCancellation(current, reason: reason),
      );

  /// Creates an Rp 0 survey-free follow-up booking when sparepart was unavailable.
  ServiceOrderModel createFollowUpBooking({
    required String fromOrderId,
    required String dateLabel,
    required String timeSlot,
  }) {
    final source = findOrderById(fromOrderId);
    if (source == null) {
      throw StateError('Order asal $fromOrderId tidak ditemukan.');
    }
    final followUp = ServiceOrderBookingFactory.buildFollowUpBooking(
      sequence: _nextSequence++,
      source: source,
      dateLabel: dateLabel,
      timeSlot: timeSlot,
    );
    _orders.insert(0, followUp);
    notifyListeners();
    return followUp;
  }

  /// Accepts a customer quotation (`CUST-15`) and transitions the linked order if eligible.
  QuotationModel? acceptQuotation(String quotationId) {
    final updated = ServiceOrderDocHelpers.acceptQuotation(
      quotations: _quotations,
      orders: _orders,
      indexOfOrder: _indexOfOrder,
      quotationId: quotationId,
    );
    if (updated != null) notifyListeners();
    return updated;
  }

  /// Submits a negotiation note on a quotation (`CUST-15`) and logs a timeline event on the linked order.
  QuotationModel? negotiateQuotation(
    String quotationId, {
    required String negoNote,
  }) {
    final updated = ServiceOrderDocHelpers.negotiateQuotation(
      quotations: _quotations,
      orders: _orders,
      indexOfOrder: _indexOfOrder,
      quotationId: quotationId,
      negoNote: negoNote,
    );
    if (updated != null) notifyListeners();
    return updated;
  }

  /// Approves technician Before-After work proof (`CUST-15`).
  ProofReviewModel? approveProof(String orderId) {
    final updated = ServiceOrderDocHelpers.approveProof(
      proofReviews: _proofReviews,
      orders: _orders,
      indexOfOrder: _indexOfOrder,
      orderId: orderId,
    );
    if (updated != null) notifyListeners();
    return updated;
  }

  /// Requests revision on technician work proof with mandatory [revisionNotes] (`CUST-15`).
  ProofReviewModel? requestProofRevision(
    String orderId, {
    required String revisionNotes,
  }) {
    final updated = ServiceOrderDocHelpers.requestProofRevision(
      proofReviews: _proofReviews,
      orders: _orders,
      indexOfOrder: _indexOfOrder,
      orderId: orderId,
      revisionNotes: revisionNotes,
    );
    if (updated != null) notifyListeners();
    return updated;
  }

  /// Submits a 1..5 star multi-target customer rating & review on a completed order.
  ServiceOrderModel? submitOrderReview(
    String orderId, {
    required int rating,
    required String review,
    int? providerRating,
    int? workerRating,
    String? providerReview,
    String? workerReview,
    List<String> tags = const <String>[],
    List<String> photoLabels = const <String>[],
  }) => _mutateOrder(orderId, (current) {
    if (current.mainStatus != ServiceOrderMainStatus.completed) {
      return null;
    }
    final clampedRating = rating.clamp(1, 5);
    return current.copyWith(
      customerRating: clampedRating,
      customerReview: review.trim(),
      customerProviderRating: providerRating?.clamp(1, 5) ?? clampedRating,
      customerWorkerRating: current.workerName != null
          ? (workerRating?.clamp(1, 5) ?? clampedRating)
          : null,
      customerProviderReview: providerReview?.trim(),
      customerWorkerReview: workerReview?.trim(),
      customerReviewTags: List<String>.unmodifiable(tags),
      customerReviewPhotos: List<String>.unmodifiable(photoLabels.take(3)),
      customerReviewedAtLabel: 'Hari ini',
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Ulasan Pelanggan Dikirim ($clampedRating★)',
        description: review.trim().isEmpty
            ? 'Pelanggan memberikan rating $clampedRating bintang.'
            : review.trim(),
        actor: 'Customer',
        subStatus: current.subStatus,
      ),
    );
  });

  /// Alias matching brief signature [submitReview].
  ServiceOrderModel? submitReview(
    String orderId, {
    required int rating,
    required String review,
  }) => submitOrderReview(orderId, rating: rating, review: review);

  /// Simulates advancing live technician tracking telemetry (`DEPARTED -> NEARBY -> ARRIVED`).
  ServiceOrderModel? advanceTrackingStage(String orderId) =>
      _mutateOrder(orderId, ServiceOrderTransitions.applyTrackingAdvance);

  /// Restores seeded mock state when the user logs out.
  void resetForLogout() {
    _orders = List<ServiceOrderModel>.of(
      MockServiceOrders.createInitialOrders(),
    );
    _quotations = List<QuotationModel>.of(
      MockServiceCycleDocs.createInitialQuotations(),
    );
    _proofReviews = List<ProofReviewModel>.of(
      MockServiceCycleDocs.createInitialProofReviews(),
    );
    _productOrders = List<ProductOrderSummaryModel>.of(
      MockServiceCycleDocs.createInitialProductOrders(),
    );
    _nextSequence = 110;
    notifyListeners();
  }

  ServiceOrderModel? _mutateOrder(
    String orderId,
    ServiceOrderModel? Function(ServiceOrderModel current) transform, {
    bool notify = true,
  }) {
    final index = _indexOfOrder(orderId);
    if (index < 0) return null;
    final updated = transform(_orders[index]);
    if (updated == null) return null;
    _orders[index] = updated;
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
}
