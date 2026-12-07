import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_after_sales.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_helpers.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/services/after_sales_api_service.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';

part 'after_sales_controller_remote.dart';

/// State manager for Warranties (`07`), Returns (`CUST-25`), Mediation & Reviews (`CUST-26`).
class AfterSalesController extends ChangeNotifier {
  AfterSalesController({
    SPayWalletController? spayWalletController,
    AfterSalesApiService? apiService,
    bool Function()? canUseRemote,
    List<WarrantyClaimCaseModel>? initialCases,
  }) : _spayWalletController = spayWalletController,
       _apiService = apiService,
       _canUseRemote = canUseRemote,
       _warranties = List<WarrantyCardModel>.of(
         MockAfterSales.createInitialWarranties(),
       ),
       _cases = List<WarrantyClaimCaseModel>.of(
         initialCases ?? MockAfterSales.createInitialCases(),
       ),
      _returns = List<ReturnShipmentModel>.of(
        MockAfterSales.createInitialReturns(),
      ),
      _disputes = List<DisputeCaseModel>.of(
        MockAfterSales.createInitialDisputes(),
      ),
      _reviews = List<OrderReviewRecordModel>.of(
        MockAfterSales.createInitialReviews(),
      );

  final SPayWalletController? _spayWalletController;
  final AfterSalesApiService? _apiService;
  final bool Function()? _canUseRemote;
  List<WarrantyCardModel> _warranties;
  List<WarrantyClaimCaseModel> _cases;
  List<ReturnShipmentModel> _returns;
  List<DisputeCaseModel> _disputes;
  List<OrderReviewRecordModel> _reviews;
  final Set<String> _refundedReferenceIds = <String>{};
  int _nextSeq = 500;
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

  List<WarrantyCardModel> get allWarranties => UnmodifiableListView(_warranties);
  List<WarrantyCardModel> get pendingActivationWarranties =>
      UnmodifiableListView(
        _warranties.where((w) => w.needsActivation && !w.hasClaimHistory).toList(),
      );
  List<WarrantyCardModel> get activeWarranties => UnmodifiableListView(
    _warranties
        .where((w) => w.isActive && !w.hasClaimHistory && !w.needsActivation)
        .toList(),
  );
  List<WarrantyCardModel> get expiredWarranties => UnmodifiableListView(
    _warranties
        .where((w) => !w.needsActivation && !w.isActive && !w.hasClaimHistory)
        .toList(),
  );
  List<WarrantyCardModel> get historyWarranties => UnmodifiableListView(
    _warranties
        .where((w) => !w.needsActivation && (!w.isActive || w.hasClaimHistory))
        .toList(),
  );

  List<WarrantyClaimCaseModel> get cases => UnmodifiableListView(_cases);
  List<WarrantyClaimCaseModel> get activeSubmissions => UnmodifiableListView(
    _cases.where((c) => !c.status.isTerminal).toList(),
  );
  List<WarrantyClaimCaseModel> get resolvedCases => UnmodifiableListView(
    _cases.where((c) => c.status.isTerminal).toList(),
  );
  int get needsActionCount => activeSubmissions
      .where((c) => c.status.needsCustomerAction || c.isSlaOverdue)
      .length;

  /// Count of active cases in [category] requiring customer response or action.
  int needsActionCountForCategory(AfterSalesCategory category) =>
      activeSubmissions
          .where(
            (c) =>
                c.category == category &&
                (c.status.needsCustomerAction ||
                    (c.isSlaOverdue && !c.escalatedToSupport) ||
                    (c.replacementShipment?.shippingStatus == 'SHIPPED' &&
                        !c.status.isTerminal)),
          )
          .length;

  List<ReturnShipmentModel> get returns => UnmodifiableListView(_returns);
  List<DisputeCaseModel> get disputes => UnmodifiableListView(_disputes);
  List<OrderReviewRecordModel> get reviews => UnmodifiableListView(_reviews);

  /// Resolves an after-sales case or warranty certificate by `caseId`, `warrantyId`, or `orderId`.
  ({WarrantyClaimCaseModel? claimCase, WarrantyCardModel? warranty})
  resolveWarrantyOrCase(String id) {
    final normalized = id.trim();
    WarrantyClaimCaseModel? matchedCase;
    for (final c in _cases) {
      if (c.id == normalized || c.caseNumber == normalized) {
        matchedCase = c;
        break;
      }
    }
    if (matchedCase == null) {
      for (final c in _cases) {
        if ((c.warrantyId == normalized || c.orderId == normalized) &&
            !c.status.isTerminal) {
          matchedCase = c;
          break;
        }
      }
    }
    if (matchedCase == null) {
      for (final c in _cases) {
        if (c.warrantyId == normalized || c.orderId == normalized) {
          matchedCase = c;
          break;
        }
      }
    }
    WarrantyCardModel? matchedWarranty;
    for (final w in _warranties) {
      if (w.id == normalized ||
          w.id == matchedCase?.warrantyId ||
          w.orderId == normalized ||
          w.orderId == matchedCase?.orderId) {
        matchedWarranty = w;
        break;
      }
    }
    return (claimCase: matchedCase, warranty: matchedWarranty);
  }

  /// Returns all claim cases associated with [warranty] or [claimCase]'s order.
  List<WarrantyClaimCaseModel> casesForWarrantyOrOrder({
    WarrantyCardModel? warranty,
    WarrantyClaimCaseModel? claimCase,
  }) {
    final wId = warranty?.id ?? claimCase?.warrantyId;
    final oId = warranty?.orderId ?? claimCase?.orderId;
    return UnmodifiableListView(
      _cases.where((c) {
        if (wId != null && c.warrantyId == wId) return true;
        if (oId != null && c.orderId == oId) return true;
        if (claimCase != null && c.id == claimCase.id) return true;
        return false;
      }).toList(),
    );
  }

  /// Activates a product warranty (`PERLU_DIAKTIFKAN` -> `GARANSI_AKTIF`).
  WarrantyCardModel? activateProductWarranty(String warrantyId) {
    final idx = _warranties.indexWhere((w) => w.id == warrantyId);
    if (idx < 0) return null;
    final current = _warranties[idx];
    if (!current.needsActivation) return current;
    final days = current.remainingDays > 0 ? current.remainingDays : 90;
    final updated = current.copyWith(
      needsActivation: false,
      isActive: true,
      remainingDays: days,
      validUntilLabel: 'Berlaku $days Hari Kalender',
    );
    _warranties[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Submits a warranty claim enforcing One-Claim-Per-Transaction, >= 10 char note, and <= 4 photos.
  WarrantyClaimCaseModel? submitWarrantyClaim({
    required String warrantyId,
    required int claimedQuantity,
    required String selectedReason,
    required String description,
    required ClaimSolutionType chosenSolution,
    List<String> evidencePhotos = const <String>[],
  }) {
    final trimmedDesc = description.trim();
    final trimmedReason = selectedReason.trim();
    if (trimmedDesc.length < 10 || trimmedReason.isEmpty) return null;

    final idx = _warranties.indexWhere((w) => w.id == warrantyId);
    if (idx < 0) return null;
    final warranty = _warranties[idx];
    if (!warranty.isActive || warranty.hasClaimHistory) return null;

    final clampedQty = claimedQuantity.clamp(1, warranty.quantity);
    final cappedPhotos = evidencePhotos.take(4).toList(growable: false);
    final seq = _nextSeq++;

    _warranties[idx] = warranty.copyWith(hasClaimHistory: true);
    final newCase = AfterSalesHelpers.buildNewClaimCase(
      seq: seq,
      warranty: warranty,
      claimedQuantity: clampedQty,
      selectedReason: trimmedReason,
      description: trimmedDesc,
      chosenSolution: chosenSolution,
      evidencePhotos: cappedPhotos,
    );
    _cases.insert(0, newCase);
    notifyListeners();
    return newCase;
  }

  /// Adds extra evidence text & optional photo to an active claim case.
  WarrantyClaimCaseModel? addAdditionalEvidence(
    String caseId, {
    required String note,
    String? photoLabel,
  }) {
    final trimmed = note.trim();
    if (trimmed.isEmpty) return null;
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    final nextPhotos = [
      ...current.evidencePhotos,
      if (photoLabel != null &&
          photoLabel.trim().isNotEmpty &&
          current.evidencePhotos.length < 4)
        photoLabel.trim(),
    ];
    final updated = current.copyWith(
      evidencePhotos: nextPhotos,
      status: current.status == AfterSalesMainStatus.awaitingCustomerInfo
          ? AfterSalesMainStatus.underReview
          : current.status,
      timelineSteps: [
        ...current.timelineSteps,
        ClaimTimelineStep(
          title: 'Bukti Tambahan Dikirim',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: trimmed,
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Customer accepts or declines an alternative solution proposal (`CUST-24`).
  WarrantyClaimCaseModel? decideSolutionProposal(
    String caseId, {
    required bool accept,
    String? reason,
  }) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    final proposal = current.proposal;
    if (proposal == null) return null;

    final updatedProposal = proposal.copyWith(
      customerDecision: accept ? 'ACCEPTED' : 'DECLINED',
    );
    final updated = current.copyWith(
      proposal: updatedProposal,
      chosenSolution: accept ? proposal.proposedSolution : current.chosenSolution,
      claimAmountIdr: (accept && proposal.proposedAmountIdr > 0)
          ? proposal.proposedAmountIdr
          : current.claimAmountIdr,
      status: accept
          ? AfterSalesMainStatus.inResolution
          : AfterSalesMainStatus.underReview,
      timelineSteps: [
        ...current.timelineSteps,
        ClaimTimelineStep(
          title: accept ? 'Solusi Alternatif Disetujui' : 'Solusi Ditolak',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: reason?.trim().isNotEmpty == true
              ? reason!.trim()
              : (accept
                    ? 'Pelanggan menyetujui tawaran solusi.'
                    : 'Pelanggan menolak tawaran dan meminta peninjauan ulang.'),
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Escalates a claim whose partner response exceeded 72h SLA or was rejected (`CUST-24`).
  WarrantyClaimCaseModel? escalateOrReportRejectedClaim(
    String caseId, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) return null;
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    final canReport =
        current.isSlaOverdue || current.status == AfterSalesMainStatus.rejected;
    if (!canReport || current.escalatedToSupport) return null;

    final updated = current.copyWith(
      escalatedToSupport: true,
      supportReportReason: trimmed,
      timelineSteps: [
        ...current.timelineSteps,
        ClaimTimelineStep(
          title: 'Eskalasi ke Dukungan Servio',
          actorLabel: 'CS Prioritas',
          timestampLabel: 'Baru saja',
          note: trimmed,
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Escalates a claim whose partner response exceeded the 72h SLA (`CUST-24`).
  WarrantyClaimCaseModel? escalateOverdueClaim(String caseId) {
    return escalateOrReportRejectedClaim(
      caseId,
      reason: 'Laporan keterlambatan respon (>3 hari) diterima untuk mediasi langsung.',
    );
  }

  /// Customer approves an additional non-warranty paid work quote on a rework job.
  WarrantyClaimCaseModel? approvePaidWorkQuote(String caseId) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    final quote = current.paidWorkQuote;
    if (quote == null || quote.customerApproved) return null;

    final updated = current.copyWith(
      paidWorkQuote: quote.copyWith(customerApproved: true),
      timelineSteps: [
        ...current.timelineSteps,
        ClaimTimelineStep(
          title: 'Biaya Tambahan Disetujui',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: 'Pelanggan menyetujui estimasi Rp ${quote.amountIdr}.',
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Confirms receipt of replacement unit and marks the case completed.
  WarrantyClaimCaseModel? confirmReplacementReceived(String caseId) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    if (current.status.isTerminal) return null;

    final updated = current.copyWith(
      status: AfterSalesMainStatus.completed,
      replacementShipment: current.replacementShipment?.copyWith(
        shippingStatus: 'DELIVERED',
      ),
      timelineSteps: [
        ...current.timelineSteps,
        const ClaimTimelineStep(
          title: 'Unit Pengganti Diterima',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: 'Pelanggan mengonfirmasi unit pengganti baru diterima baik.',
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Submits 6-field physical return shipping metadata on a warranty/return case.
  /// [trackingNumber] is optional to support direct drop-off / Kurir Toko.
  WarrantyClaimCaseModel? submitReturnShipping(
    String caseId, {
    required String courierName,
    String trackingNumber = '',
    int claimedFee = 0,
    String? shippingReceiptRef,
    String? feeProofRef,
    String? customerNotes,
  }) {
    final courier = courierName.trim();
    if (courier.isEmpty) return null;
    final tracking = trackingNumber.trim();
    final normalizedTracking =
        tracking.isEmpty ? 'Pengantaran Langsung / Kurir Toko' : tracking;
    final safeFee = claimedFee < 0 ? 0 : claimedFee;
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;

    final current = _cases[idx];
    final updatedExpenses =
        current.physicalReturnInfo?.shippingExpenses?.copyWith(
          returnShippingIdr: safeFee,
          returnShippingStatus: safeFee > 0
              ? 'PENDING_FINANCE_CONTRACT'
              : 'DITANGGUNG_PENJUAL',
        );
    final updatedReturnInfo = current.physicalReturnInfo?.copyWith(
      shippingExpenses: updatedExpenses,
    );
    final updated = current.copyWith(
      status: AfterSalesMainStatus.inResolution,
      returnCourierName: courier,
      returnTrackingNumber: normalizedTracking,
      returnClaimedFee: safeFee,
      returnShippingReceiptRef: _nonEmptyOrNull(shippingReceiptRef),
      returnFeeProofRef: _nonEmptyOrNull(feeProofRef),
      returnCustomerNotes: _nonEmptyOrNull(customerNotes),
      physicalReturnInfo: updatedReturnInfo,
      timelineSteps: [
        ...current.timelineSteps,
        ClaimTimelineStep(
          title: 'Resi Retur Dikirim ($courier)',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: 'Resi: $normalizedTracking · Klaim ongkir Rp $safeFee',
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;

    // Sync to linked ReturnShipmentModel if present
    final retIdx = _returns.indexWhere(
      (r) => r.orderId == current.orderId || current.id == 'case-${r.id}',
    );
    if (retIdx >= 0) {
      final ret = _returns[retIdx];
      _returns[retIdx] = ret.copyWith(
        status: ReturnShipmentStatus.returnShipped,
        courierName: courier,
        trackingNumber: normalizedTracking,
        claimedFee: safeFee,
        shippingReceiptRef: _nonEmptyOrNull(shippingReceiptRef),
        feeProofRef: _nonEmptyOrNull(feeProofRef),
        customerNotes: _nonEmptyOrNull(customerNotes),
        financeStatusLabel: 'Dalam perjalanan ke pusat pemeriksaan',
        shippingExpenses: ret.shippingExpenses?.copyWith(
          returnShippingIdr: safeFee,
          returnShippingStatus: safeFee > 0
              ? 'PENDING_FINANCE_CONTRACT'
              : 'DITANGGUNG_PENJUAL',
        ),
      );
    }

    notifyListeners();
    return updated;
  }

  /// Confirms case completion and credits `SPayWalletController` when refund applies.
  WarrantyClaimCaseModel? confirmCaseCompletion(String caseId) {
    final idx = _cases.indexWhere((c) => c.id == caseId);
    if (idx < 0) return null;
    final current = _cases[idx];
    if (current.status.isTerminal) return null;

    final updated = current.copyWith(
      status: AfterSalesMainStatus.completed,
      timelineSteps: [
        ...current.timelineSteps,
        const ClaimTimelineStep(
          title: 'Klaim Garansi Selesai',
          actorLabel: 'Pelanggan & Servio',
          timestampLabel: 'Baru saja',
          note: 'Kasus ditutup dengan status selesai.',
          isCompleted: true,
        ),
      ],
    );
    _cases[idx] = updated;

    if (current.chosenSolution == ClaimSolutionType.refund &&
        current.claimAmountIdr > 0) {
      _creditSpayOnce(
        refId: current.id,
        amount: current.claimAmountIdr,
        title: 'Refund Garansi ${current.caseNumber}',
      );
    }
    notifyListeners();
    return updated;
  }

  /// Evaluates `/returns/new` eligibility against Servio rules (`CUST-25`).
  ReturnEligibilityResult evaluateReturnEligibility({
    required String orderId,
    String orderItemId = 'item-01',
    required int quantity,
    required ReturnReasonCode reason,
    required ReturnConditionClaim condition,
    required bool hasUnboxingVideo,
    int daysSinceDelivered = 1,
    bool isWarrantyEligible = true,
    int totalPurchasedQuantity = 2,
  }) => AfterSalesHelpers.evaluateReturnEligibility(
    orderItemId: orderItemId,
    quantity: quantity,
    reason: reason,
    condition: condition,
    hasUnboxingVideo: hasUnboxingVideo,
    daysSinceDelivered: daysSinceDelivered,
    isWarrantyEligible: isWarrantyEligible,
    totalPurchasedQuantity: totalPurchasedQuantity,
  );

  /// Submits 6-field return shipment details on `/returns/:returnId` (`CUST-25`).
  /// [trackingNumber] is optional to support direct drop-off / Kurir Toko.
  ReturnShipmentModel? submitReturnTracking(
    String returnId, {
    required String courierName,
    String trackingNumber = '',
    int claimedFee = 0,
    String? shippingReceiptRef,
    String? feeProofRef,
    String? customerNotes,
  }) {
    final courier = courierName.trim();
    if (courier.isEmpty) return null;
    final tracking = trackingNumber.trim();
    final normalizedTracking =
        tracking.isEmpty ? 'Pengantaran Langsung / Kurir Toko' : tracking;
    final safeFee = claimedFee < 0 ? 0 : claimedFee;

    final idx = _returns.indexWhere((r) => r.id == returnId);
    if (idx < 0) return null;
    final current = _returns[idx];
    final updated = current.copyWith(
      status: ReturnShipmentStatus.returnShipped,
      courierName: courier,
      trackingNumber: normalizedTracking,
      claimedFee: safeFee,
      shippingReceiptRef: _nonEmptyOrNull(shippingReceiptRef),
      feeProofRef: _nonEmptyOrNull(feeProofRef),
      customerNotes: _nonEmptyOrNull(customerNotes),
      financeStatusLabel: 'Dalam perjalanan ke pusat pemeriksaan',
      shippingExpenses: current.shippingExpenses?.copyWith(
        returnShippingIdr: safeFee,
        returnShippingStatus: safeFee > 0
            ? 'PENDING_FINANCE_CONTRACT'
            : 'DITANGGUNG_PENJUAL',
      ),
    );
    _returns[idx] = updated;

    // Sync to linked WarrantyClaimCaseModel if present
    final caseIdx = _cases.indexWhere(
      (c) => c.orderId == current.orderId || c.id == 'case-${current.id}',
    );
    if (caseIdx >= 0) {
      final c = _cases[caseIdx];
      _cases[caseIdx] = c.copyWith(
        status: AfterSalesMainStatus.inResolution,
        returnCourierName: courier,
        returnTrackingNumber: normalizedTracking,
        returnClaimedFee: safeFee,
        returnShippingReceiptRef: _nonEmptyOrNull(shippingReceiptRef),
        returnFeeProofRef: _nonEmptyOrNull(feeProofRef),
        returnCustomerNotes: _nonEmptyOrNull(customerNotes),
      );
    }

    notifyListeners();
    return updated;
  }

  String? _nonEmptyOrNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  ReturnShipmentModel? findReturnById(String id) {
    final normalized = id.trim();
    final directIdx = _returns.indexWhere((r) => r.id == normalized);
    if (directIdx >= 0) return _returns[directIdx];
    final fallbackIdx = _returns.indexWhere(
      (r) => r.orderId == normalized || r.returnNumber == normalized,
    );
    return fallbackIdx < 0 ? null : _returns[fallbackIdx];
  }

  /// Resolves the physical return record linked to an after-sales [claimCase], if any.
  ReturnShipmentModel? findReturnForCase(WarrantyClaimCaseModel claimCase) {
    for (final r in _returns) {
      if (r.orderId == claimCase.orderId ||
          claimCase.id == 'case-${r.id}') {
        return r;
      }
    }
    return null;
  }

  DisputeCaseModel? findDisputeById(String id) {
    final idx = _disputes.indexWhere((d) => d.id == id);
    return idx < 0 ? null : _disputes[idx];
  }

  /// Resolves an active mediation dispute linked to [orderId], if any.
  DisputeCaseModel? findDisputeByOrderId(String orderId) {
    final normalized = orderId.trim();
    for (final d in _disputes) {
      if (d.orderId == normalized) return d;
    }
    return null;
  }

  /// Registers a product return from `ProductOrderController` into `AfterSalesController`
  /// so it immediately appears in `WarrantiesHubScreen`, `WarrantyDetailScreen`, and `ReturnDetailScreen`.
  WarrantyClaimCaseModel registerProductReturn({
    required String returnId,
    required String orderId,
    required String orderNumber,
    required String itemTitle,
    required String partnerName,
    required int returnQuantity,
    required String chosenSolution,
    required String reason,
    required String description,
    required int refundAmount,
    List<String> photoLabels = const <String>[],
  }) {
    final existingCaseIdx = _cases.indexWhere(
      (c) => c.id == 'case-$returnId' || c.orderId == orderId,
    );
    if (existingCaseIdx >= 0 && !_returns.any((r) => r.id == returnId)) {
      _returns.insert(
        0,
        AfterSalesHelpers.buildProductReturnShipment(
          returnId: returnId,
          orderId: orderId,
          orderNumber: orderNumber,
          itemTitle: itemTitle,
          chosenSolution: chosenSolution,
          refundAmount: refundAmount,
        ),
      );
      notifyListeners();
      return _cases[existingCaseIdx];
    }
    if (existingCaseIdx >= 0) {
      return _cases[existingCaseIdx];
    }

    final shipment = AfterSalesHelpers.buildProductReturnShipment(
      returnId: returnId,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      chosenSolution: chosenSolution,
      refundAmount: refundAmount,
    );
    _returns.insert(0, shipment);

    final newCase = AfterSalesHelpers.buildProductReturnCase(
      seq: _nextSeq++,
      returnId: returnId,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      partnerName: partnerName,
      returnQuantity: returnQuantity,
      chosenSolution: chosenSolution,
      reason: reason,
      description: description,
      refundAmount: refundAmount,
      photoLabels: photoLabels.take(4).toList(growable: false),
    );
    _cases.insert(0, newCase);
    notifyListeners();
    return newCase;
  }

  /// Registers a product/service order warranty claim into `AfterSalesController`.
  WarrantyClaimCaseModel? registerOrderWarrantyClaim({
    required String claimId,
    required String orderId,
    required String orderNumber,
    required String itemTitle,
    required String partnerId,
    required String partnerName,
    required AfterSalesCategory category,
    required String reason,
    required int claimAmountIdr,
    String? technicianName,
    int claimedQuantity = 1,
  }) {
    final trimmedReason = reason.trim();
    if (trimmedReason.length < 5) return null;

    final existingIdx = _cases.indexWhere((c) => c.id == claimId);
    if (existingIdx >= 0) return _cases[existingIdx];

    String? matchedWarrantyId;
    final warrantyIdx = _warranties.indexWhere((w) => w.orderId == orderId);
    if (warrantyIdx >= 0) {
      final existingWarranty = _warranties[warrantyIdx];
      _warranties[warrantyIdx] = existingWarranty.copyWith(
        hasClaimHistory: true,
      );
      matchedWarrantyId = existingWarranty.id;
    } else {
      matchedWarrantyId = 'wrm-$claimId';
      _warranties.insert(
        0,
        WarrantyCardModel(
          id: matchedWarrantyId,
          orderId: orderId,
          orderNumber: orderNumber,
          title: itemTitle,
          partnerId: partnerId,
          partnerName: partnerName,
          category: category,
          validUntilLabel: 'Garansi Aktif (Dalam Klaim)',
          remainingDays: 45,
          quantity: claimedQuantity < 1 ? 1 : claimedQuantity,
          termsSummary: category == AfterSalesCategory.service
              ? 'Garansi layanan purna jual Servio untuk kendala yang sama.'
              : 'Garansi produk & suku cadang resmi mitra Servio.',
          technicianName: technicianName,
          isActive: true,
          hasClaimHistory: true,
        ),
      );
    }

    final newCase = AfterSalesHelpers.buildExternalWarrantyCase(
      seq: _nextSeq++,
      claimId: claimId,
      warrantyId: matchedWarrantyId,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      partnerName: partnerName,
      category: category,
      reason: trimmedReason,
      claimAmountIdr: claimAmountIdr,
      claimedQuantity: claimedQuantity,
    );
    _cases.insert(0, newCase);
    notifyListeners();
    return newCase;
  }

  /// Ensures a mediation dispute record exists for an escalated service completion order.
  DisputeCaseModel ensureServiceDispute({
    required String orderId,
    required String orderNumber,
    required String title,
    required int escrowHeldAmount,
    String preferredDisputeId = 'disp-901',
  }) {
    final byOrder = findDisputeByOrderId(orderId);
    if (byOrder != null) return byOrder;
    final byId = findDisputeById(preferredDisputeId);
    if (byId != null) return byId;

    final created = DisputeCaseModel(
      id: preferredDisputeId,
      caseNumber: '#MED-2026-${_nextSeq++}',
      orderId: orderId,
      orderNumber: orderNumber,
      title: title,
      requestedSolution: 'FREE_REWORK',
      status: DisputeCaseStatus.inMediation,
      escrowHeldAmount: escrowHeldAmount,
      csRecommendation:
          'Mediator Servio menahan dana Escrow dan menjadwalkan verifikasi ulang tanpa biaya tambahan.',
      messages: [
        DisputeMessageItem(
          senderRoleLabel: 'Pelanggan',
          senderName: 'Rina Pelanggan',
          message: 'Mengajukan mediasi penyelesaian untuk $orderNumber.',
          timeLabel: 'Baru saja',
        ),
      ],
    );
    _disputes.insert(0, created);
    notifyListeners();
    return created;
  }

  /// Sends a customer reply (with optional evidence photos) inside `ComplaintMediationScreen` (`CUST-26`).
  DisputeCaseModel? sendDisputeMessage(
    String caseId,
    String message, {
    List<String> photoLabels = const <String>[],
  }) {
    final trimmed = message.trim();
    if (trimmed.isEmpty && photoLabels.isEmpty) return null;
    final idx = _disputes.indexWhere((d) => d.id == caseId);
    if (idx < 0) return null;
    final updated = AfterSalesHelpers.buildDisputeMessageUpdate(
      _disputes[idx],
      message: trimmed.isEmpty ? 'Melampirkan foto bukti tambahan.' : trimmed,
      photoLabels: photoLabels,
    );
    _disputes[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Accepts mediation recommendation (`RESOLVED_REWORK`).
  DisputeCaseModel? acceptMediationSolution(String caseId) {
    final idx = _disputes.indexWhere((d) => d.id == caseId);
    if (idx < 0) return null;
    final updated = _disputes[idx].copyWith(
      status: DisputeCaseStatus.resolvedRework,
    );
    _disputes[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Escalates dispute to Supervisor Resolusi Servio (2x24 jam) without instant S-Pay credit.
  DisputeCaseModel? appealFullRefund(
    String caseId, {
    String appealReason = '',
  }) {
    final idx = _disputes.indexWhere((d) => d.id == caseId);
    if (idx < 0) return null;
    final current = _disputes[idx];
    if (current.status == DisputeCaseStatus.underAppeal) return current;
    final updated = AfterSalesHelpers.buildSupervisorAppealUpdate(
      current,
      appealReason: appealReason,
    );
    _disputes[idx] = updated;
    notifyListeners();
    return updated;
  }

  OrderReviewRecordModel findOrCreateReview(
    String orderId, {
    String fallbackTitle = 'Pesanan Selesai SERVIO',
    String fallbackPartner = 'Mitra Resmi SERVIO',
  }) {
    for (final r in _reviews) {
      if (r.orderId == orderId) return r;
    }
    return OrderReviewRecordModel(
      orderId: orderId,
      orderNumber: '#${orderId.toUpperCase()}',
      title: fallbackTitle,
      partnerName: fallbackPartner,
      isServiceOrder: !orderId.startsWith('prd-'),
    );
  }

  /// Submits a permanent 1x multi-target rating & review (`/reviews/:orderId`, `CUST-26`).
  OrderReviewRecordModel? submitOrderReview({
    required String orderId,
    required int itemRating,
    required int partnerRating,
    int technicianRating = 0,
    List<String> tags = const <String>[],
    String comment = '',
    List<String> photoLabels = const <String>[],
  }) {
    final existingIdx = _reviews.indexWhere((r) => r.orderId == orderId);
    final base = existingIdx >= 0
        ? _reviews[existingIdx]
        : findOrCreateReview(orderId);
    if (base.isSubmitted) return null;

    if (itemRating < 1 ||
        itemRating > 5 ||
        partnerRating < 1 ||
        partnerRating > 5) {
      return null;
    }
    if (base.isServiceOrder &&
        base.technicianName != null &&
        (technicianRating < 1 || technicianRating > 5)) {
      return null;
    }

    final saved = AfterSalesHelpers.buildSubmittedReview(
      base,
      itemRating: itemRating,
      partnerRating: partnerRating,
      technicianRating: technicianRating,
      tags: tags,
      comment: comment,
      photoLabels: photoLabels,
    );
    if (existingIdx >= 0) {
      _reviews[existingIdx] = saved;
    } else {
      _reviews.insert(0, saved);
    }
    notifyListeners();
    return saved;
  }

  void _creditSpayOnce({
    required String refId,
    required int amount,
    required String title,
  }) {
    if (_refundedReferenceIds.contains(refId)) return;
    _refundedReferenceIds.add(refId);
    _spayWalletController?.creditRefund(
      amount: amount,
      source: SPayRefundSource.afterSales07,
      referenceId: refId,
      title: title,
    );
  }

  /// Restores seeded state on customer logout.
  void resetForLogout() {
    _isSyncing = false;
    _syncError = null;
    if (_hasSyncedRemote) {
      _hasSyncedRemote = false;
      _warranties = <WarrantyCardModel>[];
      _cases = <WarrantyClaimCaseModel>[];
      _returns = <ReturnShipmentModel>[];
      _reviews = <OrderReviewRecordModel>[];
    } else {
      _warranties = List<WarrantyCardModel>.of(
        MockAfterSales.createInitialWarranties(),
      );
      _cases = List<WarrantyClaimCaseModel>.of(
        MockAfterSales.createInitialCases(),
      );
      _returns = List<ReturnShipmentModel>.of(
        MockAfterSales.createInitialReturns(),
      );
      _reviews = List<OrderReviewRecordModel>.of(
        MockAfterSales.createInitialReviews(),
      );
    }
    _disputes = List<DisputeCaseModel>.of(
      MockAfterSales.createInitialDisputes(),
    );
    _refundedReferenceIds.clear();
    _nextSeq = 500;
    _safeNotify();
  }
}
