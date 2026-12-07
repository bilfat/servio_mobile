import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/utils/date_formatter.dart';
import 'package:servio_mobile/data/mock/mock_service_cycle_docs.dart';
import 'package:servio_mobile/data/mock/mock_service_orders.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_booking_factory.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_doc_helpers.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

/// Deterministic frontend state manager for `05B` Service Orders, Quotations, Proofs, and Product Summaries.
class ServiceOrderController extends ChangeNotifier {
  ServiceOrderController({
    OrderJasaApiService? apiService,
    FinanceApiService? financeApiService,
    bool Function()? canUseRemote,
    List<ServiceOrderModel>? initialOrders,
  }) : _apiService = apiService,
       _financeApiService = financeApiService,
       _canUseRemote = canUseRemote,
       _orders = List<ServiceOrderModel>.of(
         initialOrders ?? MockServiceOrders.createInitialOrders(),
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

  final OrderJasaApiService? _apiService;
  final FinanceApiService? _financeApiService;
  final bool Function()? _canUseRemote;
  List<ServiceOrderModel> _orders;
  List<QuotationModel> _quotations;
  List<ProofReviewModel> _proofReviews;
  List<ProductOrderSummaryModel> _productOrders;
  int _nextSequence = 110;
  bool _isSyncing = false;
  String? _syncError;
  bool _hasSyncedRemote = false;
  bool _disposed = false;

  bool get hasRemoteSupport =>
      _apiService != null && (_canUseRemote?.call() ?? true);
  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;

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

  /// Rejects a customer quotation (`CUST-15`) with [reason] and updates the linked service order.
  QuotationModel? rejectQuotation(
    String quotationId, {
    required String reason,
  }) {
    final updated = ServiceOrderDocHelpers.rejectQuotation(
      quotations: _quotations,
      orders: _orders,
      indexOfOrder: _indexOfOrder,
      quotationId: quotationId,
      reason: reason,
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

  /// Refreshes tracking telemetry timestamp & optional coordinate/ETA drift.
  ServiceOrderModel? refreshTrackingTelemetry(
    String orderId, {
    bool simulateDrift = true,
  }) => _mutateOrder(
    orderId,
    (current) => ServiceOrderTransitions.applyTrackingRefresh(
      current,
      simulateDrift: simulateDrift,
      updatedLabel: DateFormatter.formatTimeWib(DateTime.now()),
    ),
  );

  /// Toggles `TRACKING_STALE` state for telemetry freshness simulation.
  ServiceOrderModel? setTrackingStale(
    String orderId, {
    required bool isStale,
  }) => _mutateOrder(
    orderId,
    (current) =>
        ServiceOrderTransitions.applyTrackingStale(current, isStale: isStale),
  );

  /// Records a provider reschedule proposal (`RESCHEDULE_PROPOSED`) on [orderId].
  ServiceOrderModel? proposeReschedule(
    String orderId, {
    required String proposedDateLabel,
    required String proposedTimeLabel,
    required String reason,
  }) => _mutateOrder(
    orderId,
    (current) => ServiceOrderTransitions.applyProposeReschedule(
      current,
      proposedDateLabel: proposedDateLabel,
      proposedTimeLabel: proposedTimeLabel,
      reason: reason,
    ),
  );

  /// Customer accepts a pending `RESCHEDULE_PROPOSED` schedule update.
  ServiceOrderModel? acceptReschedule(String orderId) =>
      _mutateOrder(orderId, ServiceOrderTransitions.applyAcceptReschedule);

  /// Customer rejects a pending `RESCHEDULE_PROPOSED` proposal with [reason].
  ServiceOrderModel? rejectReschedule(
    String orderId, {
    required String reason,
  }) => _mutateOrder(
    orderId,
    (current) =>
        ServiceOrderTransitions.applyRejectReschedule(current, reason: reason),
  );

  /// Records a legacy price adjustment decision (`approve` or `reject`) on [orderId].
  ServiceOrderModel? resolveLegacyPriceAdjustment(
    String orderId, {
    required bool approve,
    required bool isMandatoryScope,
    String? reason,
  }) => _mutateOrder(orderId, (current) {
    if (approve) {
      return ServiceOrderTransitions.applyDiagnosisApproval(current) ??
          current.copyWith(
            timeline: ServiceOrderTransitions.prependEvent(
              current,
              title: 'Penyesuaian Biaya Disetujui',
              description: reason?.trim().isNotEmpty == true
                  ? reason!.trim()
                  : 'Pelanggan menyetujui penyesuaian biaya.',
              actor: 'Customer',
              subStatus: current.subStatus,
            ),
          );
    }
    final trimmed = reason?.trim() ?? 'Ditolak pelanggan';
    if (isMandatoryScope) {
      return ServiceOrderTransitions.applyDiagnosisRejection(
            current,
            rejectReason: trimmed,
          ) ??
          current.copyWith(
            mainStatus: ServiceOrderMainStatus.cancelled,
            subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
            cancelReason: trimmed,
            timeline: ServiceOrderTransitions.prependEvent(
              current,
              title: 'Penyesuaian Biaya Wajib Ditolak',
              description: 'Layanan dihentikan: $trimmed',
              actor: 'Customer',
              subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
            ),
          );
    }
    return current.copyWith(
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Biaya Tambahan Opsional Ditolak',
        description:
            'Pengerjaan dilanjutkan dengan ruang lingkup standar ($trimmed).',
        actor: 'Customer',
        subStatus: current.subStatus,
      ),
    );
  });

  /// Records a legacy structured 6-category dispute on [orderId].
  ServiceOrderModel? submitLegacyDispute(
    String orderId, {
    required String categoryCode,
    required String description,
  }) => _mutateOrder(orderId, (current) {
    final trimmed = description.trim();
    if (trimmed.isEmpty) return null;
    return current.copyWith(
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Sengketa Dilaporkan ($categoryCode)',
        description: 'Dana dibekukan untuk mediasi CS: $trimmed',
        actor: 'Customer',
        subStatus: current.subStatus,
      ),
    );
  });

  /// Syncs customer `05B` service orders from `:8007` `GET /orders`.
  Future<void> syncOrdersFromRemote() async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return;
    _isSyncing = true;
    _syncError = null;
    _safeNotify();
    try {
      final fetched = await api.fetchOrders();
      _orders = List<ServiceOrderModel>.of(fetched);
      _hasSyncedRemote = true;
    } catch (error) {
      _syncError = error.toString();
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Refreshes a single `05B` order detail from `:8007` `GET /orders/{id}`.
  Future<ServiceOrderModel?> syncOrderDetailRemote(String orderId) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return findOrderById(orderId);
    try {
      final detail = await api.fetchOrderDetail(orderId);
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

  /// Refreshes tracking status & timeline from `:8007` `GET /orders/{id}/timeline`.
  Future<ServiceOrderModel?> syncOrderTimelineRemote(String orderId) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return refreshTrackingTelemetry(orderId);
    try {
      final tl = await api.fetchOrderTimeline(orderId);
      final idx = _indexOfOrder(orderId);
      final updatedAtLabel = DateFormatter.formatTimeWib(DateTime.now());
      if (idx >= 0) {
        final next = _orders[idx].copyWith(
          trackingStatus: tl.trackingStatus,
          trackingActive:
              tl.trackingStatus != TrackingStatus.inactive,
          trackingLastUpdatedLabel: updatedAtLabel,
          timeline: tl.events,
        );
        _orders[idx] = next;
        _syncError = null;
        _safeNotify();
        return next;
      }
      final detail = await syncOrderDetailRemote(orderId);
      return detail?.copyWith(
        trackingStatus: tl.trackingStatus,
        trackingLastUpdatedLabel: updatedAtLabel,
        timeline: tl.events,
      );
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return findOrderById(orderId);
    }
  }

  /// Syncs payment status for an order via `:8007 /payments` & `:8006 /sync-status`.
  Future<ServiceOrderModel?> syncOrderPaymentRemote(
    String orderId, {
    ServicePaymentMethod? method,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return method == null ? findOrderById(orderId) : payOrder(orderId, method: method);
    }
    try {
      final obligations = await api.fetchOrderPayments(orderId);
      Map<String, dynamic>? pendingObligation;
      for (final obl in obligations) {
        if ((obl['status'] ?? '').toString().toUpperCase() != 'PAID') {
          pendingObligation = obl;
          break;
        }
      }
      if (pendingObligation != null && method != null) {
        final currentMethod = (pendingObligation['payment_method'] ?? '')
            .toString()
            .toUpperCase();
        if (currentMethod != method.code &&
            pendingObligation['id'] != null) {
          pendingObligation = await api.switchPaymentMethod(
            orderId: orderId,
            obligationId: pendingObligation['id'].toString(),
            paymentMethod: method.code,
          );
        }
      }
      final financeId = pendingObligation?['finance_payment_id']?.toString();
      if (_financeApiService != null &&
          financeId != null &&
          financeId.isNotEmpty) {
        await _financeApiService.syncPaymentStatus(financeId);
      }
      return await syncOrderDetailRemote(orderId);
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Creates a booking on `:8007` `POST /orders`.
  Future<ServiceOrderModel?> createBookingRemote({
    required String serviceOfferingId,
    required String addressId,
    required DateTime scheduledStartAt,
    DateTime? scheduledEndAt,
    required String complaintText,
    Map<String, dynamic>? symptomsJson,
    List<String>? customerMediaRefs,
    ServicePaymentMethod? paymentMethod,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return null;
    try {
      final created = await api.createBooking(
        serviceOfferingId: serviceOfferingId,
        addressId: addressId,
        scheduledStartAt: scheduledStartAt,
        scheduledEndAt: scheduledEndAt,
        complaintText: complaintText,
        symptomsJson: symptomsJson,
        customerMediaRefs: customerMediaRefs,
        paymentMethod: paymentMethod?.code,
      );
      _upsertOrder(created);
      _syncError = null;
      _safeNotify();
      return created;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Submits diagnosis/quotation consent (`APPROVED` or `REJECTED`) to `:8007`.
  Future<ServiceOrderModel?> submitConsentRemote({
    required String orderId,
    required String decision,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return null;
    try {
      await api.submitConsent(orderId: orderId, decision: decision);
      return await syncOrderDetailRemote(orderId);
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Completes work and releases escrow via `:8007` `POST /orders/{id}/complete`.
  Future<ServiceOrderModel?> completeOrderRemote(String orderId) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return confirmCompletion(orderId);
    try {
      await api.completeOrder(orderId);
      return await syncOrderDetailRemote(orderId);
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Cancels an active service order via `:8007` `POST /orders/{id}/cancel`.
  Future<ServiceOrderModel?> cancelOrderRemote(
    String orderId, {
    required String reason,
    String reasonCode = 'CUSTOMER_REQUESTED',
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return cancelOrder(orderId, reason: reason);
    }
    try {
      await api.cancelOrder(
        orderId,
        reasonCode: reasonCode,
        reasonText: reason,
      );
      return await syncOrderDetailRemote(orderId);
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Raises a post-visit issue/rework request via `:8007` `POST /orders/{id}/issues`.
  Future<bool> raiseIssueRemote({
    required String orderId,
    required String issueKind,
    required String description,
    List<String>? evidenceRefs,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return false;
    try {
      await api.raiseIssue(
        orderId: orderId,
        issueKind: issueKind,
        description: description,
        evidenceRefs: evidenceRefs,
      );
      await syncOrderDetailRemote(orderId);
      return true;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return false;
    }
  }

  void _upsertOrder(ServiceOrderModel order) {
    final idx = _indexOfOrder(order.id);
    if (idx >= 0) {
      _orders[idx] = order;
    } else {
      _orders.insert(0, order);
    }
  }

  /// Restores seeded mock state when the user logs out.
  void resetForLogout() {
    _isSyncing = false;
    _syncError = null;
    if (_hasSyncedRemote) {
      _hasSyncedRemote = false;
      _orders = <ServiceOrderModel>[];
      _quotations = <QuotationModel>[];
      _proofReviews = <ProofReviewModel>[];
      _productOrders = <ProductOrderSummaryModel>[];
    } else {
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
    }
    _nextSequence = 110;
    _safeNotify();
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
