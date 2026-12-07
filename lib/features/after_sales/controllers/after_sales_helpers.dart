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
    final amountIdr = warranty.unitPriceIdr > 0
        ? warranty.unitPriceIdr * claimedQuantity
        : 185000;
    final linkedRoute = warranty.category == AfterSalesCategory.product
        ? '/orders/products/${warranty.orderId}'
        : '/orders/${warranty.orderId}';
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
      claimAmountIdr: amountIdr,
      slaCountdownLabel: 'Menunggu tanggapan mitra (maks. 3 hari)',
      linkedOrderRoute: linkedRoute,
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
          timestampLabel: 'Menunggu respon (maks. 3 hari)',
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

  static WarrantyClaimCaseModel buildProductReturnCase({
    required int seq,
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
    required List<String> photoLabels,
  }) {
    final solution = chosenSolution == 'REFUND'
        ? ClaimSolutionType.refund
        : ClaimSolutionType.replacement;
    return WarrantyClaimCaseModel(
      id: 'case-$returnId',
      caseNumber: '#CLM-2026-$seq',
      warrantyId: null,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      partnerName: partnerName,
      category: AfterSalesCategory.product,
      status: AfterSalesMainStatus.awaitingReturn,
      chosenSolution: solution,
      selectedReason: reason,
      description: description,
      claimedQuantity: returnQuantity,
      claimAmountIdr: refundAmount,
      slaCountdownLabel: 'Menunggu kirim barang retur ke pusat penerimaan',
      evidencePhotos: photoLabels,
      timelineSteps: [
        ClaimTimelineStep(
          title: 'Retur Produk Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: description,
          isCompleted: true,
        ),
        const ClaimTimelineStep(
          title: 'Siap Dikirim ke Pusat Retur',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Menunggu resi',
          note: 'Kemas produk & input nomor resi pengiriman balik.',
          isCompleted: false,
          isCurrent: true,
        ),
        ClaimTimelineStep(
          title: solution == ClaimSolutionType.refund
              ? 'Refund S-Pay'
              : 'Kirim Unit Pengganti',
          actorLabel: 'Tim Pemeriksaan & Toko',
          timestampLabel: 'Menunggu',
          note: 'Diproses maks 1x24 jam setelah paket diterima toko.',
          isCompleted: false,
        ),
      ],
    );
  }

  static ReturnShipmentModel buildProductReturnShipment({
    required String returnId,
    required String orderId,
    required String orderNumber,
    required String itemTitle,
    required String chosenSolution,
    required int refundAmount,
  }) {
    final digits = returnId.replaceAll(RegExp(r'[^0-9]'), '');
    final suffix = digits.isEmpty ? '0300' : digits.padLeft(4, '0');
    final effectiveRefund = chosenSolution == 'REFUND' ? refundAmount : 0;
    return ReturnShipmentModel(
      id: returnId,
      returnNumber: 'RMA-2026-$suffix',
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      status: ReturnShipmentStatus.waitingReturn,
      warehouseAddress:
          'Pusat Penerimaan Retur Servio Jakarta Timur — Jl. Raya Bekasi KM 18 No. 45, Pulo Gadung 13260',
      refundAmount: effectiveRefund,
      qcSummary:
          'Siapkan kemasan asli & bukti foto; tim pemeriksa memproses maks 1x24 jam setelah paket tiba.',
      financeStatusLabel: chosenSolution == 'REFUND'
          ? 'Menunggu Pemeriksaan Barang (Refund S-Pay)'
          : 'Menunggu Pemeriksaan Barang (Tukar Barang)',
    );
  }

  static WarrantyClaimCaseModel buildExternalWarrantyCase({
    required int seq,
    required String claimId,
    required String? warrantyId,
    required String orderId,
    required String orderNumber,
    required String itemTitle,
    required String partnerName,
    required AfterSalesCategory category,
    required String reason,
    required int claimAmountIdr,
    required int claimedQuantity,
  }) {
    return WarrantyClaimCaseModel(
      id: claimId,
      caseNumber: '#CLM-2026-$seq',
      warrantyId: warrantyId,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      partnerName: partnerName,
      category: category,
      status: AfterSalesMainStatus.submitted,
      chosenSolution: category == AfterSalesCategory.service
          ? ClaimSolutionType.rework
          : ClaimSolutionType.replacement,
      selectedReason: reason,
      description: reason,
      claimedQuantity: claimedQuantity < 1 ? 1 : claimedQuantity,
      claimAmountIdr: claimAmountIdr,
      slaCountdownLabel: 'Menunggu tanggapan mitra (maks. 3 hari)',
      timelineSteps: [
        ClaimTimelineStep(
          title: 'Klaim Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Baru saja',
          note: reason,
          isCompleted: true,
          isCurrent: true,
        ),
        const ClaimTimelineStep(
          title: 'Ditinjau Mitra',
          actorLabel: 'Mitra / Toko',
          timestampLabel: 'Menunggu respon (maks. 3 hari)',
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
    String orderItemId = 'item-01',
    required int quantity,
    required ReturnReasonCode reason,
    required ReturnConditionClaim condition,
    required bool hasUnboxingVideo,
    int daysSinceDelivered = 1,
    bool isWarrantyEligible = true,
    int totalPurchasedQuantity = 2,
  }) {
    final safePurchased = totalPurchasedQuantity < 1 ? 1 : totalPurchasedQuantity;
    final requested = quantity < 1 ? 1 : quantity;
    final policySource = orderItemId.trim().startsWith('item-')
        ? 'Kebijakan Retur Standar Servio'
        : 'Kebijakan Retur Item #$orderItemId';
    final isEvidenceRequired =
        reason == ReturnReasonCode.defective ||
        reason == ReturnReasonCode.damaged ||
        reason == ReturnReasonCode.wrongItem ||
        reason == ReturnReasonCode.missingItem;
    final evidenceCode =
        isEvidenceRequired ? 'EVIDENCE_REQUIRED' : 'EVIDENCE_NOT_REQUIRED';
    final evidenceLabel = isEvidenceRequired
        ? 'Wajib Video Unboxing & Foto'
        : 'Tidak Diwajibkan Bukti Tambahan';

    if (daysSinceDelivered > 7) {
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.returnWindowExpired,
        remainingWindowDays: 0,
        eligibleQuota: 0,
        evidenceRequirements: const [
          'Batas retur 7 hari telah berakhir; gunakan jalur Garansi Produk jika masih berlaku.',
        ],
        suggestWarrantyDiversion: isWarrantyEligible,
        orderItemId: orderItemId,
        policySource: policySource,
        returnWindowDays: 7,
        eligibleUntilLabel: 'Berakhir',
        requestedQuantity: requested,
        remainingQuantity: 0,
        totalPurchasedQuantity: safePurchased,
        evidenceRequirementCode: evidenceCode,
        evidenceRequirementLabel: evidenceLabel,
      );
    }
    if (condition == ReturnConditionClaim.used &&
        reason == ReturnReasonCode.customerChangedMind) {
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.notEligible,
        remainingWindowDays: 3,
        eligibleQuota: 0,
        evidenceRequirements: const [
          'Produk yang sudah dipakai tidak dapat diretur dengan alasan berubah pikiran.',
        ],
        orderItemId: orderItemId,
        policySource: policySource,
        returnWindowDays: 7,
        eligibleUntilLabel: '3 hari tersisa',
        requestedQuantity: requested,
        remainingQuantity: safePurchased,
        totalPurchasedQuantity: safePurchased,
        evidenceRequirementCode: evidenceCode,
        evidenceRequirementLabel: evidenceLabel,
      );
    }
    final remainingDays = (7 - daysSinceDelivered).clamp(1, 7);
    if (!hasUnboxingVideo &&
        (reason == ReturnReasonCode.damaged ||
            reason == ReturnReasonCode.missingItem)) {
      final allowed = requested > safePurchased ? safePurchased : requested;
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.requiresReview,
        remainingWindowDays: remainingDays,
        eligibleQuota: allowed,
        evidenceRequirements: const [
          'Lampirkan foto paket luar, label pengiriman, dan kondisi produk.',
          'Tanpa video unboxing, klaim ditinjau manual oleh tim pemeriksa Servio.',
        ],
        suggestWarrantyDiversion: isWarrantyEligible,
        orderItemId: orderItemId,
        policySource: policySource,
        returnWindowDays: 7,
        eligibleUntilLabel: '$remainingDays hari tersisa',
        requestedQuantity: requested,
        remainingQuantity: safePurchased,
        totalPurchasedQuantity: safePurchased,
        evidenceRequirementCode: evidenceCode,
        evidenceRequirementLabel: evidenceLabel,
      );
    }
    if (requested > safePurchased) {
      return ReturnEligibilityResult(
        verdict: ReturnEligibilityVerdict.partiallyEligible,
        remainingWindowDays: remainingDays,
        eligibleQuota: safePurchased,
        evidenceRequirements: [
          'Kuantitas diajukan ($requested unit) melebihi sisa kuota pembelian ($safePurchased unit). Maksimal $safePurchased unit dapat diretur.',
        ],
        suggestWarrantyDiversion:
            isWarrantyEligible && reason == ReturnReasonCode.defective,
        orderItemId: orderItemId,
        policySource: policySource,
        returnWindowDays: 7,
        eligibleUntilLabel: '$remainingDays hari tersisa',
        requestedQuantity: requested,
        remainingQuantity: safePurchased,
        totalPurchasedQuantity: safePurchased,
        evidenceRequirementCode: evidenceCode,
        evidenceRequirementLabel: evidenceLabel,
      );
    }
    return ReturnEligibilityResult(
      verdict: ReturnEligibilityVerdict.eligible,
      remainingWindowDays: remainingDays,
      eligibleQuota: requested,
      evidenceRequirements: const [
        'Sertakan kemasan asli, kartu garansi, dan video unboxing/bukti kendala.',
      ],
      suggestWarrantyDiversion:
          isWarrantyEligible && reason == ReturnReasonCode.defective,
      orderItemId: orderItemId,
      policySource: policySource,
      returnWindowDays: 7,
      eligibleUntilLabel: '$remainingDays hari tersisa',
      requestedQuantity: requested,
      remainingQuantity: safePurchased,
      totalPurchasedQuantity: safePurchased,
      evidenceRequirementCode: evidenceCode,
      evidenceRequirementLabel: evidenceLabel,
    );
  }

  static DisputeCaseModel buildDisputeMessageUpdate(
    DisputeCaseModel current, {
    required String message,
    List<String> photoLabels = const <String>[],
  }) {
    return current.copyWith(
      messages: [
        ...current.messages,
        DisputeMessageItem(
          senderRoleLabel: 'Pelanggan',
          senderName: current.customerName,
          message: message,
          timeLabel: 'Baru saja',
          photoLabels: photoLabels.take(3).toList(growable: false),
        ),
      ],
    );
  }

  static DisputeCaseModel buildSupervisorAppealUpdate(
    DisputeCaseModel current, {
    String appealReason = '',
  }) {
    final trimmed = appealReason.trim();
    final effectiveReason = trimmed.isNotEmpty
        ? trimmed
        : 'Memohon peninjauan ulang dan pengembalian dana penuh ke S-Pay.';
    const slaLabel = 'Supervisor Resolusi Servio (2x24 jam)';
    return current.copyWith(
      status: DisputeCaseStatus.underAppeal,
      appealReason: effectiveReason,
      appealSlaNote: slaLabel,
      messages: [
        ...current.messages,
        DisputeMessageItem(
          senderRoleLabel: 'Sistem Banding',
          senderName: 'Supervisor Resolusi Servio',
          message:
              'Banding diajukan ($slaLabel). Alasan pelanggan: $effectiveReason',
          timeLabel: 'Baru saja',
        ),
      ],
    );
  }

  static OrderReviewRecordModel buildSubmittedReview(
    OrderReviewRecordModel base, {
    required int itemRating,
    required int partnerRating,
    required int technicianRating,
    required List<String> tags,
    required String comment,
    required List<String> photoLabels,
  }) {
    return base.copyWith(
      isSubmitted: true,
      itemRating: itemRating,
      partnerRating: partnerRating,
      technicianRating: technicianRating,
      selectedTags: List<String>.unmodifiable(tags),
      comment: comment.trim(),
      photoLabels: photoLabels.take(3).toList(growable: false),
      submittedAtLabel: 'Hari ini',
    );
  }
}
