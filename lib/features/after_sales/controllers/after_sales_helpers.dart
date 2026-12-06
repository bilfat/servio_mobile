import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';

/// Stateless claim creation & return eligibility rules for [AfterSalesController].
class AfterSalesHelpers {
  const AfterSalesHelpers._();

  static WarrantyClaimCaseModel buildNewClaimCase({
    required int seq,
    required WarrantyCardModel warranty,
    required int claimedQuantity,
    required String selectedReason,
    required String description,
    required ClaimSolutionType chosenSolution,
    required List<String> evidencePhotos,
  }) {
    return WarrantyClaimCaseModel(
      id: 'case-wrm-$seq',
      caseNumber: '#CLM-2026-$seq',
      warrantyId: warranty.id,
      orderId: warranty.orderId,
      orderNumber: warranty.orderNumber,
      itemTitle: warranty.title,
      partnerName: warranty.partnerName,
      category: warranty.category,
      status: AfterSalesMainStatus.submitted,
      chosenSolution: chosenSolution,
      selectedReason: selectedReason,
      description: description,
      claimedQuantity: claimedQuantity,
      claimAmountIdr: 185000,
      slaCountdownLabel: 'SLA Respon 72j berjalan',
      evidencePhotos: evidencePhotos,
      timelineSteps: [
        ClaimTimelineStep(
          title: 'Klaim Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: description,
          isCompleted: true,
          isCurrent: true,
        ),
        const ClaimTimelineStep(
          title: 'Ditinjau Mitra',
          actorLabel: 'Mitra / Toko',
          timestampLabel: 'Menunggu respon (maks 72j)',
          note: 'Menunggu peninjauan klaim.',
          isCompleted: false,
        ),
        const ClaimTimelineStep(
          title: 'Proses Penyelesaian',
          actorLabel: 'Servio / Mitra',
          timestampLabel: 'Menunggu',
          note: 'Eksekusi solusi terpilih.',
          isCompleted: false,
        ),
        const ClaimTimelineStep(
          title: 'Selesai',
          actorLabel: 'Sistem Servio',
          timestampLabel: 'Menunggu',
          note: 'Penutupan kasus garansi.',
          isCompleted: false,
        ),
      ],
    );
  }

  static ReturnEligibilityResult evaluateReturnEligibility({
    required int quantity,
    required ReturnReasonCode reason,
    required ReturnConditionClaim condition,
    required bool hasUnboxingVideo,
    int daysSinceDelivered = 1,
    bool isWarrantyEligible = true,
  }) {
    if (daysSinceDelivered > 7) {
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.returnWindowExpired,
        remainingWindowDays: 0,
        eligibleQuota: 0,
        evidenceRequirements: const [
          'Batas retur 7 hari telah berakhir; gunakan jalur Garansi Produk jika masih berlaku.',
        ],
        suggestWarrantyDiversion: isWarrantyEligible,
      );
    }
    if (condition == ReturnConditionClaim.used &&
        reason == ReturnReasonCode.customerChangedMind) {
      return const ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.notEligible,
        remainingWindowDays: 3,
        eligibleQuota: 0,
        evidenceRequirements: [
          'Produk yang sudah dipakai tidak dapat diretur dengan alasan berubah pikiran.',
        ],
      );
    }
    if (!hasUnboxingVideo &&
        (reason == ReturnReasonCode.damaged ||
            reason == ReturnReasonCode.missingItem)) {
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.requiresReview,
        remainingWindowDays: 7 - daysSinceDelivered,
        eligibleQuota: quantity,
        evidenceRequirements: const [
          'Lampirkan foto paket luar, label pengiriman, dan kondisi produk.',
          'Tanpa video unboxing, klaim ditinjau manual oleh tim QC Servio.',
        ],
        suggestWarrantyDiversion: isWarrantyEligible,
      );
    }
    return ReturnEligibilityResult(
      verdict: ReturnEligibilityVerdict.eligible,
      remainingWindowDays: (7 - daysSinceDelivered).clamp(1, 7),
      eligibleQuota: quantity,
      evidenceRequirements: const [
        'Sertakan kemasan asli, kartu garansi, dan video unboxing/bukti kendala.',
      ],
      suggestWarrantyDiversion:
          isWarrantyEligible && reason == ReturnReasonCode.defective,
    );
  }
}
