import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_service_cycle_docs.dart';
import 'package:servio_mobile/data/mock/mock_service_orders.dart';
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
    final created = ServiceOrderTransitions.buildNewBooking(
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
  ServiceOrderModel? approveDiagnosis(String orderId) =>
      _mutateOrder(orderId, ServiceOrderTransitions.applyDiagnosisApproval);

  /// Rejects the diagnosis proposal with a mandatory non-empty [rejectReason].
  ServiceOrderModel? rejectDiagnosis(
    String orderId, {
    required String rejectReason,
  }) => _mutateOrder(
    orderId,
    (current) => ServiceOrderTransitions.applyDiagnosisRejection(
      current,
      rejectReason: rejectReason,
    ),
  );

  /// Updates sparepart sources, increments diagnosis version, and recalculates line totals (`Rp 0` for `customerOwn`).
  ServiceOrderModel? updateSparepartSources(
    String orderId,
    List<ServiceOrderSparepartItem> updatedParts,
  ) => _mutateOrder(
    orderId,
    (current) =>
        ServiceOrderTransitions.applySparepartSources(current, updatedParts),
  );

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
    final followUp = ServiceOrderTransitions.buildFollowUpBooking(
      sequence: _nextSequence++,
      source: source,
      dateLabel: dateLabel,
      timeSlot: timeSlot,
    );
    _orders.insert(0, followUp);
    notifyListeners();
    return followUp;
  }

  /// Accepts a customer quotation (`CUST-15`).
  QuotationModel? acceptQuotation(String quotationId) {
    final index = _quotations.indexWhere((q) => q.id == quotationId);
    if (index < 0) return null;
    final updated = _quotations[index].copyWith(
      status: QuotationStatus.accepted,
    );
    _quotations[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Submits a negotiation note on a quotation (`CUST-15`).
  QuotationModel? negotiateQuotation(
    String quotationId, {
    required String negoNote,
  }) {
    final trimmed = negoNote.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        negoNote,
        'negoNote',
        'Catatan negosiasi wajib diisi.',
      );
    }
    final index = _quotations.indexWhere((q) => q.id == quotationId);
    if (index < 0) return null;
    final updated = _quotations[index].copyWith(
      status: QuotationStatus.negotiating,
      negoNote: trimmed,
    );
    _quotations[index] = updated;
    notifyListeners();
    return updated;
  }

  /// Approves technician Before-After work proof (`CUST-15`).
  ProofReviewModel? approveProof(String orderId) {
    final index = _proofReviews.indexWhere(
      (p) => p.orderId == orderId || p.id == orderId,
    );
    if (index < 0) return null;
    final updatedProof = _proofReviews[index].proof.copyWith(
      status: ProofReviewStatus.verified,
      clearRevisionNotes: true,
    );
    final updated = _proofReviews[index].copyWith(proof: updatedProof);
    _proofReviews[index] = updated;

    final orderIndex = _indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      final order = _orders[orderIndex];
      _orders[orderIndex] = order.copyWith(
        proof: updatedProof,
        subStatus: order.subStatus == ServiceOrderSubStatus.workFinished ||
                order.subStatus == ServiceOrderSubStatus.visitClosed
            ? ServiceOrderSubStatus.awaitingCustomerConfirmation
            : order.subStatus,
      );
    }
    notifyListeners();
    return updated;
  }

  /// Requests revision on technician work proof with mandatory [revisionNotes] (`CUST-15`).
  ProofReviewModel? requestProofRevision(
    String orderId, {
    required String revisionNotes,
  }) {
    final trimmed = revisionNotes.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        revisionNotes,
        'revisionNotes',
        'Catatan revisi bukti pekerjaan wajib diisi.',
      );
    }
    final index = _proofReviews.indexWhere(
      (p) => p.orderId == orderId || p.id == orderId,
    );
    if (index < 0) return null;
    final updatedProof = _proofReviews[index].proof.copyWith(
      status: ProofReviewStatus.revisionRequested,
      revisionNotes: trimmed,
    );
    final updated = _proofReviews[index].copyWith(proof: updatedProof);
    _proofReviews[index] = updated;

    final orderIndex = _indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      _orders[orderIndex] = _orders[orderIndex].copyWith(proof: updatedProof);
    }
    notifyListeners();
    return updated;
  }

  /// Submits a 1..5 star customer rating & review on a completed order.
  ServiceOrderModel? submitOrderReview(
    String orderId, {
    required int rating,
    required String review,
  }) => _mutateOrder(orderId, (current) {
    final clampedRating = rating.clamp(1, 5);
    return current.copyWith(
      customerRating: clampedRating,
      customerReview: review.trim(),
      timeline: [
        ServiceOrderTransitions.event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Ulasan Pelanggan Dikirim ($clampedRating★)',
          description: review.trim().isEmpty
              ? 'Pelanggan memberikan rating $clampedRating bintang.'
              : review.trim(),
          actor: 'Customer',
          subStatus: current.subStatus,
        ),
        ...current.timeline,
      ],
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
    ServiceOrderModel Function(ServiceOrderModel current) transform,
  ) {
    final index = _indexOfOrder(orderId);
    if (index < 0) return null;
    final updated = transform(_orders[index]);
    _orders[index] = updated;
    notifyListeners();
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
