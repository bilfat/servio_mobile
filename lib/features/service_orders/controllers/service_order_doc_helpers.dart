import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Pure bidirectional sync and document-review helpers for [QuotationModel] and [ProofReviewModel].
class ServiceOrderDocHelpers {
  const ServiceOrderDocHelpers._();

  static QuotationModel? acceptQuotation({
    required List<QuotationModel> quotations,
    required List<ServiceOrderModel> orders,
    required int Function(String id) indexOfOrder,
    required String quotationId,
  }) {
    final index = quotations.indexWhere((q) => q.id == quotationId.trim());
    if (index < 0) return null;
    final current = quotations[index];
    if (current.status == QuotationStatus.rejected ||
        current.status == QuotationStatus.expired) {
      return null;
    }
    final updated = current.copyWith(status: QuotationStatus.accepted);
    quotations[index] = updated;

    final orderIndex = indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      final transitioned = ServiceOrderTransitions.applyDiagnosisApproval(
        orders[orderIndex],
      );
      if (transitioned != null) {
        orders[orderIndex] = transitioned;
      }
    }
    return updated;
  }

  static QuotationModel? negotiateQuotation({
    required List<QuotationModel> quotations,
    required List<ServiceOrderModel> orders,
    required int Function(String id) indexOfOrder,
    required String quotationId,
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
    final index = quotations.indexWhere((q) => q.id == quotationId.trim());
    if (index < 0) return null;
    final current = quotations[index];
    if (current.status == QuotationStatus.accepted ||
        current.status == QuotationStatus.rejected ||
        current.status == QuotationStatus.expired) {
      return null;
    }
    final updated = current.copyWith(
      status: QuotationStatus.negotiating,
      negoNote: trimmed,
    );
    quotations[index] = updated;

    final orderIndex = indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      final order = orders[orderIndex];
      orders[orderIndex] = order.copyWith(
        timeline: ServiceOrderTransitions.prependEvent(
          order,
          title: 'Negosiasi Penawaran Biaya Dikirim',
          description: trimmed,
          actor: 'Customer',
          subStatus: order.subStatus,
        ),
      );
    }
    return updated;
  }

  static QuotationModel? rejectQuotation({
    required List<QuotationModel> quotations,
    required List<ServiceOrderModel> orders,
    required int Function(String id) indexOfOrder,
    required String quotationId,
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Alasan penolakan kuotasi wajib diisi.',
      );
    }
    final index = quotations.indexWhere((q) => q.id == quotationId.trim());
    if (index < 0) return null;
    final current = quotations[index];
    if (current.status == QuotationStatus.accepted ||
        current.status == QuotationStatus.rejected ||
        current.status == QuotationStatus.expired) {
      return null;
    }
    final updated = current.copyWith(
      status: QuotationStatus.rejected,
      rejectReason: trimmed,
    );
    quotations[index] = updated;

    final orderIndex = indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      final transitioned = ServiceOrderTransitions.applyDiagnosisRejection(
        orders[orderIndex],
        rejectReason: trimmed,
      );
      if (transitioned != null) {
        orders[orderIndex] = transitioned;
      } else {
        final order = orders[orderIndex];
        orders[orderIndex] = order.copyWith(
          timeline: ServiceOrderTransitions.prependEvent(
            order,
            title: 'Kuotasi Biaya Ditolak Pelanggan',
            description: 'Alasan: $trimmed',
            actor: 'Customer',
            subStatus: order.subStatus,
          ),
        );
      }
    }
    return updated;
  }

  static ProofReviewModel? approveProof({
    required List<ProofReviewModel> proofReviews,
    required List<ServiceOrderModel> orders,
    required int Function(String id) indexOfOrder,
    required String orderId,
  }) {
    final index = proofReviews.indexWhere(
      (p) => p.orderId == orderId || p.id == orderId,
    );
    if (index < 0) return null;
    final updatedProof = proofReviews[index].proof.copyWith(
      status: ProofReviewStatus.verified,
      clearRevisionNotes: true,
    );
    final updated = proofReviews[index].copyWith(proof: updatedProof);
    proofReviews[index] = updated;

    final orderIndex = indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      final order = orders[orderIndex];
      orders[orderIndex] = order.copyWith(
        proof: updatedProof,
        subStatus:
            order.subStatus == ServiceOrderSubStatus.workFinished ||
                order.subStatus == ServiceOrderSubStatus.visitClosed
            ? ServiceOrderSubStatus.awaitingCustomerConfirmation
            : order.subStatus,
      );
    }
    return updated;
  }

  static ProofReviewModel? requestProofRevision({
    required List<ProofReviewModel> proofReviews,
    required List<ServiceOrderModel> orders,
    required int Function(String id) indexOfOrder,
    required String orderId,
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
    final index = proofReviews.indexWhere(
      (p) => p.orderId == orderId || p.id == orderId,
    );
    if (index < 0) return null;
    final updatedProof = proofReviews[index].proof.copyWith(
      status: ProofReviewStatus.revisionRequested,
      revisionNotes: trimmed,
    );
    final updated = proofReviews[index].copyWith(proof: updatedProof);
    proofReviews[index] = updated;

    final orderIndex = indexOfOrder(updated.orderId);
    if (orderIndex >= 0) {
      orders[orderIndex] = orders[orderIndex].copyWith(proof: updatedProof);
    }
    return updated;
  }

  static void syncQuotationStatus(
    List<QuotationModel> quotations,
    String orderId,
    QuotationStatus nextStatus,
  ) {
    for (var i = 0; i < quotations.length; i++) {
      if (quotations[i].orderId == orderId) {
        quotations[i] = quotations[i].copyWith(status: nextStatus);
      }
    }
  }

  static void syncQuotationTotals(
    List<QuotationModel> quotations,
    ServiceOrderModel order,
  ) {
    final diagnosis = order.diagnosis;
    if (diagnosis == null) return;
    final updatedItems = List<QuotationLineItem>.unmodifiable([
      for (final work in diagnosis.workItems)
        QuotationLineItem(
          label: work.title,
          category: 'Tenaga Kerja',
          quantity: 1,
          unitPrice: work.price,
        ),
      for (final part in diagnosis.spareparts)
        QuotationLineItem(
          label: part.name,
          category: 'Material',
          quantity: part.quantity,
          unitPrice: part.effectiveUnitPrice,
        ),
    ]);
    for (var i = 0; i < quotations.length; i++) {
      if (quotations[i].orderId == order.id) {
        quotations[i] = quotations[i].copyWith(
          laborCost: diagnosis.workSubtotal,
          materialCost: diagnosis.sparepartSubtotal,
          items: updatedItems,
        );
      }
    }
  }

  /// Derives or updates [QuotationModel] and [ProofReviewModel] projections from a fetched [ServiceOrderModel].
  static void upsertDocsFromOrder({
    required List<QuotationModel> quotations,
    required List<ProofReviewModel> proofReviews,
    required ServiceOrderModel order,
  }) {
    final diagnosis = order.diagnosis;
    if (diagnosis != null) {
      final QuotationStatus qtStatus = switch (order.subStatus) {
        ServiceOrderSubStatus.waitingCustomerConsent =>
          QuotationStatus.pendingCustomer,
        ServiceOrderSubStatus.cancelledPriceRejected =>
          QuotationStatus.rejected,
        ServiceOrderSubStatus.cancelledRemoteTimeout =>
          QuotationStatus.expired,
        ServiceOrderSubStatus.priceApproved ||
        ServiceOrderSubStatus.inPersonConsentRecorded ||
        ServiceOrderSubStatus.executing ||
        ServiceOrderSubStatus.executionPending ||
        ServiceOrderSubStatus.workFinished ||
        ServiceOrderSubStatus.waitingWorkerCloseVisit ||
        ServiceOrderSubStatus.visitClosed ||
        ServiceOrderSubStatus.awaitingCustomerConfirmation ||
        ServiceOrderSubStatus.completedNormal ||
        ServiceOrderSubStatus.autoCompleted72h => QuotationStatus.accepted,
        _ => QuotationStatus.pendingCustomer,
      };
      final items = List<QuotationLineItem>.unmodifiable([
        for (final work in diagnosis.workItems)
          QuotationLineItem(
            label: work.title,
            category: 'Tenaga Kerja',
            quantity: work.quantity,
            unitPrice: work.price,
          ),
        for (final part in diagnosis.spareparts)
          QuotationLineItem(
            label: part.name,
            category: 'Material',
            quantity: part.quantity,
            unitPrice: part.effectiveUnitPrice,
          ),
      ]);
      final derivedQt = QuotationModel(
        id: 'qt-${order.id}',
        orderId: order.id,
        orderNumber: order.orderNumber,
        serviceTitle: order.serviceTitle,
        providerName: order.providerName,
        surveySummary: diagnosis.findings,
        laborCost: diagnosis.workSubtotal,
        materialCost: diagnosis.sparepartSubtotal,
        surveyFee: order.surveyFee,
        surveyFeeDeduction: order.surveyDeduction,
        status: qtStatus,
        validUntil: order.paymentDeadline ??
            DateTime.now().add(const Duration(hours: 2)),
        items: items,
        rejectReason: diagnosis.rejectReason,
      );
      final qtIdx = quotations.indexWhere(
        (q) => q.orderId == order.id || q.id == derivedQt.id,
      );
      if (qtIdx >= 0) {
        quotations[qtIdx] = derivedQt.copyWith(
          negoNote: quotations[qtIdx].negoNote,
          rejectReason: derivedQt.rejectReason ?? quotations[qtIdx].rejectReason,
        );
      } else {
        quotations.insert(0, derivedQt);
      }
    }

    final proof = order.proof;
    if (proof != null) {
      final derivedProof = ProofReviewModel(
        id: 'prf-${order.id}',
        orderId: order.id,
        orderNumber: order.orderNumber,
        serviceTitle: order.serviceTitle,
        workerName: order.workerName ?? 'Teknisi SERVIO',
        providerName: order.providerName,
        proof: proof,
      );
      final prfIdx = proofReviews.indexWhere(
        (p) => p.orderId == order.id || p.id == derivedProof.id,
      );
      if (prfIdx >= 0) {
        proofReviews[prfIdx] = derivedProof;
      } else {
        proofReviews.insert(0, derivedProof);
      }
    }
  }
}
