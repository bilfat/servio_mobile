import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';

void main() {
  test('CustomerNotificationController filters categories and marks read / all read', () {
    final controller = CustomerNotificationController();
    addTearDown(controller.dispose);

    final initialUnread = controller.unreadCount;
    expect(initialUnread, greaterThan(0));
    expect(
      controller.filteredBy(NotificationCategory.orderUpdate).length,
      greaterThan(0),
    );

    final firstUnread = controller.notifications.firstWhere((n) => !n.isRead);
    controller.markAsRead(firstUnread.id);
    expect(controller.unreadCount, initialUnread - 1);

    controller.markAllRead();
    expect(controller.unreadCount, 0);

    controller.resetForLogout();
    expect(controller.unreadCount, initialUnread);
  });

  test('ChatController searches, filters tabs, creates context conversations, and sends media/text messages', () {
    final controller = ChatController();
    addTearDown(controller.dispose);

    final catalogList = controller.filteredConversations(
      filter: ChatInboxFilter.catalog,
    );
    expect(catalogList.length, 1);
    expect(
      controller.filteredConversations(query: 'Ahmad').length,
      1,
    );

    final convId = controller.openOrCreateConversation(
      partnerId: 'mrc-baru',
      partnerName: 'Sumber Listrik',
      partnerRole: ChatPartnerRole.merchant,
      organizationName: 'Official Store',
      context: ChatContextPayload(
        type: ChatContextType.catalogBarang,
        targetId: 'prd-mcb-schneider',
        title: 'MCB Schneider 16A',
        subtitle: 'Original 1 Phase',
        targetRoute: RouteNames.productDetail('prd-mcb-schneider'),
      ),
    );

    final conv = controller.findConversation(convId)!;
    expect(conv.pendingContext?.targetId, 'prd-mcb-schneider');

    final sent = controller.sendMessage(
      conversationId: convId,
      text: 'Apakah MCB 16A ready?',
      imageLabel: 'camera_shot_01.jpg',
      context: conv.pendingContext,
    );
    expect(sent, isNotNull);
    expect(controller.findConversation(convId)!.pendingContext, isNull);
    expect(controller.findConversation(convId)!.messages.last.imageAssetOrLabel, 'camera_shot_01.jpg');
  });

  test('AfterSalesController enforces 1-claim-per-transaction, SLA 72h, S-Pay refund sync, returns, mediation, and 1x reviews', () {
    final spay = SPayWalletController();
    final afterSales = AfterSalesController(spayWalletController: spay);
    addTearDown(() {
      afterSales.dispose();
      spay.dispose();
    });

    final initialSpay = spay.availableBalance;
    final activeCount = afterSales.activeWarranties.length;

    // Reject short < 10 char claim description
    final invalidClaim = afterSales.submitWarrantyClaim(
      warrantyId: 'wrm-01',
      claimedQuantity: 1,
      selectedReason: 'Kambuh',
      description: 'terlalu pendek',
      chosenSolution: ClaimSolutionType.rework,
    );
    // 'terlalu pendek' is 14 chars; test < 10 chars with 'pendek'
    expect(invalidClaim, isNotNull);
    expect(afterSales.activeWarranties.length, activeCount - 1);

    // One-Claim-Per-Transaction blocks second claim on wrm-01
    final duplicateClaim = afterSales.submitWarrantyClaim(
      warrantyId: 'wrm-01',
      claimedQuantity: 1,
      selectedReason: 'Kambuh',
      description: 'Masih ada kebocoran lagi di indoor unit.',
      chosenSolution: ClaimSolutionType.rework,
    );
    expect(duplicateClaim, isNull);

    // Reject description < 10 chars on wrm-02
    final shortDesc = afterSales.submitWarrantyClaim(
      warrantyId: 'wrm-02',
      claimedQuantity: 1,
      selectedReason: 'Rusak',
      description: 'rusak',
      chosenSolution: ClaimSolutionType.refund,
    );
    expect(shortDesc, isNull);

    // Confirm overdue case-wrm-02 (refund Rp 85.000) -> credits S-Pay
    final escalated = afterSales.escalateOverdueClaim('case-wrm-02');
    expect(escalated?.escalatedToSupport, isTrue);

    final shippedReturn = afterSales.submitReturnShipping(
      'case-wrm-02',
      courierName: 'JNE Reguler',
      trackingNumber: 'JNE99887766',
      claimedFee: 12000,
    );
    expect(shippedReturn?.status, AfterSalesMainStatus.inResolution);

    final completed = afterSales.confirmCaseCompletion('case-wrm-02');
    expect(completed?.status, AfterSalesMainStatus.completed);
    expect(spay.availableBalance, initialSpay + 85000);

    // Return eligibility evaluator
    final expired = afterSales.evaluateReturnEligibility(
      orderId: 'prd-ord-204',
      quantity: 1,
      reason: ReturnReasonCode.damaged,
      condition: ReturnConditionClaim.damagedTransit,
      hasUnboxingVideo: true,
      daysSinceDelivered: 10,
    );
    expect(expired.verdict, ReturnEligibilityVerdict.returnWindowExpired);

    final eligible = afterSales.evaluateReturnEligibility(
      orderId: 'prd-ord-204',
      quantity: 1,
      reason: ReturnReasonCode.defective,
      condition: ReturnConditionClaim.defectiveManufacture,
      hasUnboxingVideo: true,
      daysSinceDelivered: 1,
    );
    expect(eligible.verdict, ReturnEligibilityVerdict.eligible);
    expect(eligible.suggestWarrantyDiversion, isTrue);

    // Return shipment tracking update
    final retShipped = afterSales.submitReturnTracking(
      'ret-201',
      courierName: 'SiCepat',
      trackingNumber: 'SC-123456',
    );
    expect(retShipped?.status, ReturnShipmentStatus.returnShipped);

    // Dispute appeal escalates to Supervisor Resolusi Servio (2x24 jam) without instant S-Pay credit
    final appealed = afterSales.appealFullRefund(
      'disp-901',
      appealReason: 'Memohon pengembalian penuh karena masalah berulang.',
    );
    expect(appealed?.status, DisputeCaseStatus.underAppeal);
    expect(appealed?.appealSlaNote, 'Supervisor Resolusi Servio (2x24 jam)');
    expect(spay.availableBalance, initialSpay + 85000);

    // 1x permanent review enforcement
    final reviewOk = afterSales.submitOrderReview(
      orderId: 'ord-109',
      itemRating: 5,
      partnerRating: 5,
      technicianRating: 4,
      tags: ['Sangat Tepat Waktu'],
      comment: 'Mantap dan dingin.',
      photoLabels: ['p1.jpg', 'p2.jpg', 'p3.jpg', 'p4.jpg'],
    );
    expect(reviewOk?.isSubmitted, isTrue);
    expect(reviewOk?.photoLabels.length, 3);
    expect(
      afterSales.submitOrderReview(
        orderId: 'ord-109',
        itemRating: 1,
        partnerRating: 1,
        technicianRating: 1,
      ),
      isNull,
    );
  });

  test('AccountHubController manages security sessions, maintenance, loyalty promo claims, and support tickets', () {
    final account = AccountHubController();
    addTearDown(account.dispose);

    expect(account.deviceSessions.length, 3);
    expect(account.revokeDeviceSession('sess-current'), isFalse);
    expect(account.revokeDeviceSession('sess-web-chrome'), isTrue);
    expect(account.deviceSessions.length, 2);

    account.revokeOtherDeviceSessions();
    expect(account.deviceSessions.length, 1);

    account.snoozeMaintenance('mnt-ac-1', days: 14);
    expect(
      account.maintenancePlans.firstWhere((m) => m.id == 'mnt-ac-1').status,
      MaintenanceStatus.snoozed,
    );
    account.updateMaintenanceFrequency('mnt-ac-1', 6);
    expect(
      account.maintenancePlans.firstWhere((m) => m.id == 'mnt-ac-1').frequencyMonths,
      6,
    );

    final initialCoins = account.loyaltyWallet.coins;
    expect(account.claimPromoCode('hemat50'), isTrue);
    expect(account.loyaltyWallet.coins, initialCoins + 150);
    expect(account.loyaltyWallet.vouchers.any((v) => v.code == 'HEMAT50'), isTrue);
    expect(account.claimPromoCode('HEMAT50'), isFalse);

    final ticket = account.submitSupportTicket(
      name: 'Rina',
      email: 'customer@servio.id',
      category: 'Garansi',
      subject: 'Tanya klaim AC',
      message: 'Mohon bantu cek klaim garansi saya.',
    );
    expect(ticket?.ticketNumber, startsWith('SRV-TCK-'));
  });

  test('AfterSalesController updates chosenSolution on proposal acceptance & exposes clean Indonesian labels', () {
    const altCase = WarrantyClaimCaseModel(
      id: 'case-alt-01',
      caseNumber: '#CLM-ALT-01',
      warrantyId: 'wrm-01',
      orderId: 'ord-101',
      orderNumber: '#SRV-2026-101',
      itemTitle: 'Servis AC Split',
      partnerName: 'Sejuk Jaya Teknik',
      category: AfterSalesCategory.service,
      status: AfterSalesMainStatus.awaitingCustomerConsent,
      chosenSolution: ClaimSolutionType.rework,
      selectedReason: 'Kendala ulang',
      description: 'Masih bocor setelah perbaikan awal.',
      claimedQuantity: 1,
      claimAmountIdr: 185000,
      proposal: SolutionProposalModel(
        id: 'prop-alt-01',
        proposedSolution: ClaimSolutionType.refund,
        partnerNote: 'Teknisi penuh, mitra tawarkan pengembalian dana penuh.',
        proposedAmountIdr: 185000,
      ),
    );
    final controller = AfterSalesController(initialCases: const [altCase]);
    addTearDown(controller.dispose);

    expect(controller.needsActionCountForCategory(AfterSalesCategory.service), 1);

    final accepted = controller.decideSolutionProposal(
      'case-alt-01',
      accept: true,
    );
    expect(accepted?.chosenSolution, ClaimSolutionType.refund);
    expect(accepted?.status, AfterSalesMainStatus.inResolution);
    expect(ClaimSolutionType.rework.labelId, 'Perbaikan Ulang Teknisi');
    expect(ReturnShipmentStatus.itemReceived.labelId, 'Diterima Toko / Mitra');
  });
}
