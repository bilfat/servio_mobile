import 'package:flutter_test/flutter_test.dart';
import '../../fixtures/mock_service_cycle_docs.dart';
import '../../fixtures/mock_service_orders.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/product_order_summary_model.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import '../../fixtures/test_seeded_controllers.dart';

void main() {
  group('ServiceOrderEnums & 14-Stage Resolver', () {
    test('covers all 27 verbatim sub-statuses mapped to 5 main statuses', () {
      const expectedCodes = <String>[
        'DIAGNOSIS_PENDING',
        'EXECUTION_PENDING',
        'PAYMENT_OVERDUE',
        'UNASSIGNED',
        'ASSIGNED_PENDING',
        'WORKER_ACCEPTED',
        'RESCHEDULE_PROPOSED',
        'WORKER_OTW',
        'WORKER_ARRIVED',
        'DIAGNOSING',
        'WAITING_CUSTOMER_CONSENT',
        'IN_PERSON_CONSENT_RECORDED',
        'PRICE_APPROVED',
        'EXECUTING',
        'WORK_FINISHED',
        'WAITING_WORKER_CLOSE_VISIT',
        'VISIT_CLOSED',
        'AWAITING_CUSTOMER_CONFIRMATION',
        'COMPLETED_NORMAL',
        'AUTO_COMPLETED_72H',
        'CANCELLED_BEFORE_OTW',
        'CANCELLED_DIAGNOSIS_UNPAID',
        'CANCELLED_PRICE_REJECTED',
        'CANCELLED_SPAREPART_UNAVAILABLE',
        'CANCELLED_REMOTE_TIMEOUT',
        'CANCELLED_OPERATIONAL_FAILURE',
        'CANCELLED_PROVIDER_REJECTED',
      ];

      expect(ServiceOrderSubStatus.values.length, expectedCodes.length);
      expect(
        ServiceOrderSubStatus.values.map((s) => s.code).toSet(),
        expectedCodes.toSet(),
      );

      for (final sub in ServiceOrderSubStatus.values) {
        expect(sub.labelId, isNotEmpty);
        expect(sub.responsibleParty, isNotEmpty);
        expect(sub.nextStepHint, isNotEmpty);
        expect(sub.stageNumber, inInclusiveRange(1, 14));

        final stage = ServiceOrderStage.resolve(
          sub,
          isCancelled: sub.mainStatus == ServiceOrderMainStatus.cancelled,
        );
        expect(stage.number, inInclusiveRange(1, 14));
        expect(stage.title, isNotEmpty);
        expect(stage.shortLabel, isNotEmpty);
      }
    });

    test('defines all 14 lifecycle stages sequentially', () {
      expect(ServiceOrderStage.allStages.length, 14);
      for (var i = 0; i < 14; i++) {
        expect(ServiceOrderStage.allStages[i].number, i + 1);
      }
    });

    test('recalculates sparepart effective price to Rp 0 for customerOwn', () {
      const providerPart = ServiceOrderSparepartItem(
        id: 'sp-1',
        name: 'Freon R32 Kaleng 800g',
        sku: 'CHM-R32-800',
        quantity: 2,
        baseUnitPrice: 135000,
        source: SparepartSource.provider,
      );
      expect(providerPart.effectiveUnitPrice, 135000);
      expect(providerPart.lineTotal, 270000);

      final customerPart = providerPart.copyWith(
        source: SparepartSource.customerOwn,
      );
      expect(customerPart.effectiveUnitPrice, 0);
      expect(customerPart.lineTotal, 0);

      final merchantPart = providerPart.copyWith(
        source: SparepartSource.merchant05a,
      );
      expect(merchantPart.effectiveUnitPrice, 135000);
      expect(merchantPart.lineTotal, 270000);
    });
  });

  group('Mock Seed Consistency', () {
    test('includes #SRV-2026-104 workerOtw active order and all 7 product order statuses', () {
      final orders = MockServiceOrders.all;
      final active104 = orders.firstWhere(
        (o) => o.orderNumber == '#SRV-2026-104',
      );
      expect(active104.subStatus, ServiceOrderSubStatus.workerOtw);
      expect(active104.trackingActive, isTrue);

      final productStatuses = MockServiceCycleDocs.productOrders
          .map((p) => p.status)
          .toSet();
      expect(productStatuses, ProductOrderStatus.values.toSet());

      final ord109 = orders.firstWhere((o) => o.id == 'ord-109');
      final prf109 = MockServiceCycleDocs.proofReviews.firstWhere(
        (p) => p.id == 'prf-109',
      );
      expect(
        ord109.proof!.testedParameters.map((e) => e.parameter).toList(),
        prf109.proof.testedParameters.map((e) => e.parameter).toList(),
      );
      expect(ord109.proof!.sopChecked, prf109.proof.sopChecked);
      expect(ord109.proof!.summary, prf109.proof.summary);
    });
  });

  group('ServiceOrderController State Machine', () {
    late ServiceOrderController controller;

    setUp(() {
      controller = createSeededServiceOrderController();
    });

    test('createBooking sets diagnosisPending when surveyFee > 0 and unpaid, or unassigned when free', () {
      final paidSurveyOrder = controller.createBooking(
        serviceId: 'srv-perbaikan-ac',
        serviceTitle: 'Perbaikan AC Tidak Dingin, Bocor & Isi Freon R32',
        providerId: 'prv-sejuk-jaya',
        providerName: 'Sejuk Jaya Teknik',
        brand: 'Daikin Inverter 1 PK',
        issueDetails: 'AC ruang kerja tidak dingin sejak kemarin malam.',
        addressStreet: 'Jl. Kemang Utara No. 18',
        cityCode: 'JKT-SELATAN',
        cityLabel: 'Jakarta Selatan',
        scheduleMode: 'NANTI',
        scheduledDateLabel: 'Besok, 10 Des 2026',
        scheduledTimeLabel: '10:00 WIB',
        surveyFee: 50000,
        paymentMethod: ServicePaymentMethod.qris,
      );

      expect(paidSurveyOrder.mainStatus, ServiceOrderMainStatus.pendingPayment);
      expect(paidSurveyOrder.subStatus, ServiceOrderSubStatus.diagnosisPending);
      expect(paidSurveyOrder.isSurveyPaid, isFalse);

      final freeSurveyOrder = controller.createBooking(
        serviceId: 'srv-cuci-ac',
        serviceTitle: 'Cuci AC Split & Cek Tekanan Freon',
        providerId: 'prv-sejuk-jaya',
        providerName: 'Sejuk Jaya Teknik',
        brand: 'Sharp Plasmacluster',
        issueDetails: 'Cuci rutin 2 unit AC kamar tidur.',
        addressStreet: 'Jl. Kemang Utara No. 18',
        cityCode: 'JKT-SELATAN',
        cityLabel: 'Jakarta Selatan',
        scheduleMode: 'SEKARANG',
        scheduledDateLabel: 'Hari ini',
        scheduledTimeLabel: 'Secepatnya',
        surveyFee: 0,
      );

      expect(freeSurveyOrder.mainStatus, ServiceOrderMainStatus.scheduled);
      expect(freeSurveyOrder.subStatus, ServiceOrderSubStatus.unassigned);
      expect(freeSurveyOrder.isSurveyPaid, isTrue);
    });

    test('payOrder moves diagnosisPending -> scheduled/unassigned and executionPending -> priceApproved', () {
      final unpaidSurvey = controller.orders.firstWhere(
        (o) => o.subStatus == ServiceOrderSubStatus.diagnosisPending,
      );
      final paid = controller.payOrder(
        unpaidSurvey.id,
        method: ServicePaymentMethod.bcaVa,
      );
      expect(paid, isNotNull);
      expect(paid!.isSurveyPaid, isTrue);
      expect(paid.mainStatus, ServiceOrderMainStatus.scheduled);
      expect(paid.subStatus, ServiceOrderSubStatus.unassigned);
      expect(paid.paymentMethod, ServicePaymentMethod.bcaVa);

      final unpaidExec = controller.orders.firstWhere(
        (o) => o.subStatus == ServiceOrderSubStatus.executionPending,
      );
      final paidExec = controller.payOrder(
        unpaidExec.id,
        method: ServicePaymentMethod.qris,
      );
      expect(paidExec, isNotNull);
      expect(paidExec!.isExecutionPaid, isTrue);
      expect(paidExec.mainStatus, ServiceOrderMainStatus.inProgress);
      expect(paidExec.subStatus, ServiceOrderSubStatus.priceApproved);
    });

    test('updateSparepartSources increments version and recalculates totals to Rp 0 when customerOwn', () {
      final waitingOrder = controller.orders.firstWhere(
        (o) => o.subStatus == ServiceOrderSubStatus.waitingCustomerConsent,
      );
      final originalDiagnosis = waitingOrder.diagnosis!;
      expect(originalDiagnosis.sparepartSubtotal, greaterThan(0));

      final updatedParts = originalDiagnosis.spareparts
          .map((p) => p.copyWith(source: SparepartSource.customerOwn))
          .toList();

      final updatedOrder = controller.updateSparepartSources(
        waitingOrder.id,
        updatedParts,
      );
      expect(updatedOrder, isNotNull);
      expect(updatedOrder!.diagnosis!.version, originalDiagnosis.version + 1);
      expect(updatedOrder.diagnosis!.sparepartSubtotal, 0);
      expect(
        updatedOrder.diagnosis!.totalAmount,
        updatedOrder.diagnosis!.workSubtotal,
      );
    });

    test('approveDiagnosis and rejectDiagnosis enforce rules and transition cleanly', () {
      final waitingOrder = controller.orders.firstWhere(
        (o) => o.subStatus == ServiceOrderSubStatus.waitingCustomerConsent,
      );

      final approved = controller.approveDiagnosis(waitingOrder.id);
      expect(approved, isNotNull);
      expect(approved!.mainStatus, ServiceOrderMainStatus.pendingPayment);
      expect(approved.subStatus, ServiceOrderSubStatus.executionPending);

      final freshController = createSeededServiceOrderController();
      expect(
        () => freshController.rejectDiagnosis(
          waitingOrder.id,
          rejectReason: '   ',
        ),
        throwsArgumentError,
      );

      final rejected = freshController.rejectDiagnosis(
        waitingOrder.id,
        rejectReason: 'Biaya penggantian modul terlalu tinggi untuk saat ini.',
      );
      expect(rejected, isNotNull);
      expect(rejected!.mainStatus, ServiceOrderMainStatus.cancelled);
      expect(rejected.subStatus, ServiceOrderSubStatus.cancelledPriceRejected);
      expect(
        rejected.diagnosis!.rejectReason,
        'Biaya penggantian modul terlalu tinggi untuk saat ini.',
      );
    });

    test('confirmCompletion transitions awaitingCustomerConfirmation -> completedNormal & logs escrow release', () {
      final awaitingOrder = controller.orders.firstWhere(
        (o) => o.subStatus == ServiceOrderSubStatus.awaitingCustomerConfirmation,
      );
      final completed = controller.confirmCompletion(awaitingOrder.id);
      expect(completed, isNotNull);
      expect(completed!.mainStatus, ServiceOrderMainStatus.completed);
      expect(completed.subStatus, ServiceOrderSubStatus.completedNormal);
      expect(
        completed.timeline.first.title.toLowerCase(),
        contains('escrow'),
      );
    });

    test('createFollowUpBooking creates Rp 0 survey-free scheduled/unassigned order', () {
      final cancelledPartOrder = controller.orders.firstWhere(
        (o) =>
            o.subStatus == ServiceOrderSubStatus.cancelledSparepartUnavailable,
      );
      final followUp = controller.createFollowUpBooking(
        fromOrderId: cancelledPartOrder.id,
        dateLabel: 'Sabtu, 12 Des 2026',
        timeSlot: '13:00 WIB',
      );
      expect(followUp.surveyFee, 0);
      expect(followUp.isSurveyPaid, isTrue);
      expect(followUp.mainStatus, ServiceOrderMainStatus.scheduled);
      expect(followUp.subStatus, ServiceOrderSubStatus.unassigned);
      expect(followUp.rebookFromOrderId, cancelledPartOrder.id);
      expect(followUp.scheduledDateLabel, 'Sabtu, 12 Des 2026');
      expect(followUp.scheduledTimeLabel, '13:00 WIB');
    });

    test('quotation, proof review, review submission, tracking advance, and logout reset work cleanly', () {
      final qt = controller.quotations.first;
      expect(
        () => controller.negotiateQuotation(qt.id, negoNote: ''),
        throwsArgumentError,
      );
      final negoQt = controller.negotiateQuotation(
        qt.id,
        negoNote: 'Mohon diskon 10% untuk jasa pemasangan.',
      );
      expect(negoQt?.status, QuotationStatus.negotiating);

      final acceptedQt = controller.acceptQuotation(qt.id);
      expect(acceptedQt?.status, QuotationStatus.accepted);

      final proof = controller.proofReviews.first;
      expect(
        () => controller.requestProofRevision(proof.orderId, revisionNotes: ''),
        throwsArgumentError,
      );
      final revProof = controller.requestProofRevision(
        proof.orderId,
        revisionNotes: 'Mohon foto suhu outlet thermometer lebih jelas.',
      );
      expect(revProof?.proof.status, ProofReviewStatus.revisionRequested);

      final verifiedProof = controller.approveProof(proof.orderId);
      expect(verifiedProof?.proof.status, ProofReviewStatus.verified);

      final active104 = controller.findOrderById('ord-104')!;
      final nearby = controller.advanceTrackingStage(active104.id);
      expect(nearby?.trackingStatus, TrackingStatus.nearby);
      final arrived = controller.advanceTrackingStage(active104.id);
      expect(arrived?.trackingStatus, TrackingStatus.arrived);
      expect(arrived?.subStatus, ServiceOrderSubStatus.workerArrived);

      final completedUnreviewed = controller.orders.firstWhere(
        (o) =>
            o.mainStatus == ServiceOrderMainStatus.completed &&
            o.customerRating == null,
      );
      final reviewed = controller.submitOrderReview(
        completedUnreviewed.id,
        rating: 5,
        review: 'Teknisi sangat rapi dan AC kembali dingin maksimal.',
      );
      expect(reviewed?.customerRating, 5);
      expect(reviewed?.isReviewed, isTrue);

      controller.resetForLogout();
      expect(controller.orders, isEmpty);
      expect(controller.findOrderById(completedUnreviewed.id), isNull);
      expect(controller.findOrderById('ord-104'), isNull);
    });

    test('blocked transitions return null without mutating terminal or ineligible orders', () {
      final completed = controller.findOrderById('ord-102')!;
      final cancelled = controller.findOrderById('ord-103')!;
      final waitingConsent = controller.findOrderById('ord-108')!;
      final otw = controller.findOrderById('ord-104')!;
      final pendingSurvey = controller.findOrderById('ord-105')!;

      expect(
        controller.payOrder(completed.id, method: ServicePaymentMethod.qris),
        isNull,
      );
      expect(
        controller.payOrder(cancelled.id, method: ServicePaymentMethod.qris),
        isNull,
      );
      expect(
        controller.payOrder(
          waitingConsent.id,
          method: ServicePaymentMethod.qris,
        ),
        isNull,
      );
      expect(
        controller.payOrder(otw.id, method: ServicePaymentMethod.qris),
        isNull,
      );
      expect(
        controller.findOrderById(completed.id)?.subStatus,
        ServiceOrderSubStatus.completedNormal,
      );
      expect(
        controller.findOrderById(cancelled.id)?.subStatus,
        ServiceOrderSubStatus.cancelledSparepartUnavailable,
      );

      expect(controller.approveDiagnosis(completed.id), isNull);
      expect(controller.approveDiagnosis(cancelled.id), isNull);
      expect(controller.approveDiagnosis(pendingSurvey.id), isNull);
      expect(controller.approveDiagnosis(otw.id), isNull);

      expect(
        controller.rejectDiagnosis(completed.id, rejectReason: 'Tidak jadi'),
        isNull,
      );
      expect(
        controller.rejectDiagnosis(otw.id, rejectReason: 'Tidak jadi'),
        isNull,
      );

      expect(controller.confirmCompletion(completed.id), isNull);
      expect(controller.confirmCompletion(cancelled.id), isNull);
      expect(controller.confirmCompletion(pendingSurvey.id), isNull);
      expect(controller.confirmCompletion(otw.id), isNull);
      expect(controller.confirmCompletion(waitingConsent.id), isNull);

      expect(
        controller.cancelOrder(completed.id, reason: 'Ubah pikiran'),
        isNull,
      );
      expect(
        controller.cancelOrder(cancelled.id, reason: 'Ubah pikiran'),
        isNull,
      );

      expect(controller.advanceTrackingStage(completed.id), isNull);
      expect(controller.advanceTrackingStage(cancelled.id), isNull);
      expect(controller.advanceTrackingStage(pendingSurvey.id), isNull);
      expect(controller.advanceTrackingStage(waitingConsent.id), isNull);
      expect(controller.advanceTrackingStage('ord-109'), isNull);

      final scheduledAccepted = controller.findOrderById('ord-107')!;
      final departed = controller.advanceTrackingStage(scheduledAccepted.id);
      expect(departed?.mainStatus, ServiceOrderMainStatus.inProgress);
      expect(departed?.subStatus, ServiceOrderSubStatus.workerOtw);
      expect(departed?.trackingStatus, TrackingStatus.departed);
    });

    test('payOrder clears paymentDeadline and keeps timeline/attachmentNames unmodifiable', () {
      final pendingSurvey = controller.findOrderById('ord-105')!;
      expect(pendingSurvey.paymentDeadline, isNotNull);

      final paid = controller.payOrder(
        pendingSurvey.id,
        method: ServicePaymentMethod.gopay,
      )!;
      expect(paid.paymentDeadline, isNull);
      expect(() => paid.timeline.clear(), throwsUnsupportedError);
      expect(() => paid.attachmentNames.add('x.jpg'), throwsUnsupportedError);

      final ord104 = controller.findOrderById('ord-104')!;
      expect(() => ord104.attachmentNames.add('y.jpg'), throwsUnsupportedError);
    });

    test('Quotation <-> ServiceOrder bidirectional sync works across accept, negotiate, approve, reject, and spareparts', () {
      // 1. negotiateQuotation logs timeline event on linked order
      final negotiated = controller.negotiateQuotation(
        'qt-108',
        negoNote: 'Apakah biaya jasa bisa 160rb?',
      );
      expect(negotiated?.status, QuotationStatus.negotiating);
      final orderAfterNego = controller.findOrderById('ord-108')!;
      expect(
        orderAfterNego.timeline.first.description,
        contains('Apakah biaya jasa bisa 160rb?'),
      );

      // 2. updateSparepartSources updates linked quotation subtotal & total
      final originalParts = orderAfterNego.diagnosis!.spareparts;
      final ownParts = originalParts
          .map((p) => p.copyWith(source: SparepartSource.customerOwn))
          .toList();
      final updatedOrder = controller.updateSparepartSources(
        'ord-108',
        ownParts,
      )!;
      final syncedQt = controller.findQuotationById('qt-108')!;
      expect(syncedQt.materialCost, 0);
      expect(syncedQt.laborCost, updatedOrder.diagnosis!.workSubtotal);
      expect(syncedQt.grossAmount, updatedOrder.diagnosis!.workSubtotal);
      expect(
        syncedQt.finalPayableAmount,
        updatedOrder.diagnosis!.workSubtotal - syncedQt.surveyFeeDeduction,
      );

      // 3. acceptQuotation transitions linked order via applyDiagnosisApproval
      final acceptedQt = controller.acceptQuotation('qt-108');
      expect(acceptedQt?.status, QuotationStatus.accepted);
      final orderAfterAccept = controller.findOrderById('ord-108')!;
      expect(orderAfterAccept.mainStatus, ServiceOrderMainStatus.pendingPayment);
      expect(orderAfterAccept.subStatus, ServiceOrderSubStatus.executionPending);

      // 4. approveDiagnosis on a fresh controller marks linked quotation accepted
      final c2 = createSeededServiceOrderController();
      c2.approveDiagnosis('ord-108');
      expect(c2.findQuotationById('qt-108')?.status, QuotationStatus.accepted);

      // 5. rejectDiagnosis on a fresh controller marks linked quotation rejected
      final c3 = createSeededServiceOrderController();
      c3.rejectDiagnosis('ord-108', rejectReason: 'Terlalu mahal');
      expect(c3.findQuotationById('qt-108')?.status, QuotationStatus.rejected);
    });

    test('cancelOrder validates reason and maps sub-statuses properly', () {
      expect(
        () => controller.cancelOrder('ord-105', reason: '   '),
        throwsArgumentError,
      );

      final cancelledUnpaid = controller.cancelOrder(
        'ord-105',
        reason: 'Salah pilih tanggal kunjungan',
      );
      expect(cancelledUnpaid?.mainStatus, ServiceOrderMainStatus.cancelled);
      expect(
        cancelledUnpaid?.subStatus,
        ServiceOrderSubStatus.cancelledDiagnosisUnpaid,
      );

      final cancelledBeforeOtw = controller.cancelOrder(
        'ord-107',
        reason: 'Jadwal bentrok',
      );
      expect(cancelledBeforeOtw?.mainStatus, ServiceOrderMainStatus.cancelled);
      expect(
        cancelledBeforeOtw?.subStatus,
        ServiceOrderSubStatus.cancelledBeforeOtw,
      );
    });

    test('unknown ID guards return null or throw StateError cleanly', () {
      expect(
        controller.payOrder('ord-999', method: ServicePaymentMethod.qris),
        isNull,
      );
      expect(controller.approveDiagnosis('ord-999'), isNull);
      expect(
        controller.rejectDiagnosis('ord-999', rejectReason: 'Alasan'),
        isNull,
      );
      expect(controller.updateSparepartSources('ord-999', const []), isNull);
      expect(controller.confirmCompletion('ord-999'), isNull);
      expect(controller.cancelOrder('ord-999', reason: 'Alasan'), isNull);
      expect(controller.acceptQuotation('qt-999'), isNull);
      expect(
        controller.negotiateQuotation('qt-999', negoNote: 'Nego'),
        isNull,
      );
      expect(controller.approveProof('ord-999'), isNull);
      expect(
        controller.requestProofRevision('ord-999', revisionNotes: 'Revisi'),
        isNull,
      );
      expect(
        controller.submitOrderReview('ord-999', rating: 5, review: 'Ok'),
        isNull,
      );
      expect(controller.advanceTrackingStage('ord-999'), isNull);
      expect(
        () => controller.createFollowUpBooking(
          fromOrderId: 'ord-999',
          dateLabel: 'Besok',
          timeSlot: '10:00 WIB',
        ),
        throwsStateError,
      );
    });

    test('negative pricing & rating values clamp safely to bounds', () {
      const overDiscountOrder = ServiceOrderModel(
        id: 'ord-clamp',
        orderNumber: '#SRV-2026-CLAMP',
        mainStatus: ServiceOrderMainStatus.pendingPayment,
        subStatus: ServiceOrderSubStatus.executionPending,
        serviceId: 'srv-1',
        serviceTitle: 'Servis Uji',
        providerId: 'prv-1',
        providerName: 'Mitra Uji',
        brand: 'Merk Uji',
        issueDetails: 'Detail uji',
        addressStreet: 'Jl. Uji',
        cityCode: 'JKT',
        cityLabel: 'Jakarta',
        scheduleMode: 'NANTI',
        scheduledDateLabel: 'Besok',
        scheduledTimeLabel: '09:00',
        surveyFee: 50000,
        isSurveyPaid: true,
        discountAmount: 900000,
        diagnosis: ServiceOrderDiagnosis(
          version: 1,
          findings: 'Temuan',
          rootCause: 'Penyebab',
          recommendedActions: ['Aksi'],
          damagePhotoLabels: [],
          workItems: [
            ServiceOrderWorkItem(
              id: 'w-1',
              title: 'Jasa',
              description: 'Desc',
              price: 100000,
            ),
          ],
          spareparts: [],
        ),
      );
      expect(overDiscountOrder.remainingExecutionPayable, 0);
      expect(overDiscountOrder.grandTotal, 0);

      final overDeductedQuotation = QuotationModel(
        id: 'qt-clamp',
        orderId: 'ord-clamp',
        orderNumber: '#SRV-2026-CLAMP',
        serviceTitle: 'Servis Uji',
        providerName: 'Mitra Uji',
        surveySummary: 'Ringkasan',
        laborCost: 40000,
        materialCost: 0,
        surveyFee: 50000,
        surveyFeeDeduction: 50000,
        status: QuotationStatus.pendingCustomer,
        validUntil: DateTime.now().add(const Duration(hours: 1)),
        items: const [],
      );
      expect(overDeductedQuotation.finalPayableAmount, 0);

      final lowRating = controller.submitOrderReview(
        'ord-102',
        rating: -3,
        review: 'Uji batas bawah',
      );
      expect(lowRating?.customerRating, 1);

      final highRating = controller.submitOrderReview(
        'ord-102',
        rating: 99,
        review: 'Uji batas atas',
      );
      expect(highRating?.customerRating, 5);
    });
  });
}
