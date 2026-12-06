import 'package:servio_mobile/features/spay/models/spay_models.dart';

/// Seeded Indonesian refund-only S-Pay ledger, bank destinations, and withdrawals (`CUST-21`).
class MockSpayWallet {
  const MockSpayWallet._();

  static const int initialAvailableBalance = 285000;
  static const int initialWithdrawalLocked = 50000;
  static const int minWithdrawalAmount = 20000;
  static const int biFastTransferFee = 0;

  static List<SPayRefundItem> createInitialRefunds() {
    return const [
      SPayRefundItem(
        id: 'ref-102',
        referenceNumber: 'RFN-2026-0102',
        source: SPayRefundSource.orderCancellation,
        status: SPayRefundStatus.succeeded,
        amount: 130000,
        title: 'Pembatalan Order #PRD-2026-206',
        orderId: 'prd-ord-206',
        productSubtotalIdr: 115000,
        shippingCustomerIdr: 15000,
        appFeeAllocatedIdr: 0,
        createdAtLabel: '6 hari lalu, 11:45 WIB',
        fundedAtLabel: '6 hari lalu, 11:46 WIB',
        creditedAtLabel: '6 hari lalu, 11:47 WIB',
        timelineNotes: [
          'Permintaan pembatalan disetujui sistem',
          'Dana Rp 130.000 dikreditkan penuh ke saldo S-Pay Refund',
        ],
      ),
      SPayRefundItem(
        id: 'ref-101',
        referenceNumber: 'RFN-2026-0101',
        source: SPayRefundSource.afterSales07,
        status: SPayRefundStatus.succeeded,
        amount: 205000,
        title: 'Klaim Garansi & Retur #WRM-2026-01',
        orderId: 'ord-109',
        warrantyClaimId: 'wrm-01',
        caseId: 'case-wrm-01',
        productSubtotalIdr: 195000,
        shippingCustomerIdr: 10000,
        appFeeAllocatedIdr: 0,
        createdAtLabel: '8 hari lalu, 15:20 WIB',
        fundedAtLabel: '8 hari lalu, 15:25 WIB',
        creditedAtLabel: '8 hari lalu, 15:30 WIB',
        timelineNotes: [
          'Tim After-Sales menyetujui kompensasi klaim garansi',
          'Dana Rp 205.000 berhasil masuk ke saldo S-Pay Refund',
        ],
      ),
      SPayRefundItem(
        id: 'ref-103',
        referenceNumber: 'RFN-2026-0103',
        source: SPayRefundSource.afterSales07,
        status: SPayRefundStatus.processing,
        amount: 85000,
        title: 'Kompensasi Klaim Sparepart #WRM-2026-04',
        orderId: 'prd-ord-205',
        warrantyClaimId: 'wrm-04',
        caseId: 'case-wrm-02',
        productSubtotalIdr: 85000,
        shippingCustomerIdr: 0,
        appFeeAllocatedIdr: 0,
        createdAtLabel: 'Hari ini, 09:10 WIB',
        fundedAtLabel: 'Hari ini, 09:15 WIB',
        timelineNotes: [
          'Klaim disetujui oleh tim SERVIO After-Sales',
          'Sedang dalam proses kliring ke ledger S-Pay',
        ],
      ),
      SPayRefundItem(
        id: 'ref-104',
        referenceNumber: 'RFN-2026-0104',
        source: SPayRefundSource.orderCancellation,
        status: SPayRefundStatus.pending,
        amount: 65000,
        title: 'Pengembalian Selisih Order Jasa #SRV-2026-103',
        orderId: 'ord-103',
        productSubtotalIdr: 65000,
        shippingCustomerIdr: 0,
        appFeeAllocatedIdr: 0,
        createdAtLabel: 'Hari ini, 11:05 WIB',
        timelineNotes: [
          'Menunggu verifikasi final rekonsiliasi pembayaran',
        ],
      ),
    ];
  }

  static List<SPayMovementItem> createInitialMovements() {
    return const [
      SPayMovementItem(
        id: 'mov-103',
        type: SPayMovementType.creditRefund,
        amount: 130000,
        balanceAfter: 285000,
        title: 'Refund Pembatalan #PRD-2026-206',
        referenceCode: 'RFN-2026-0102',
        createdAtLabel: '6 hari lalu, 11:45 WIB',
      ),
      SPayMovementItem(
        id: 'mov-102',
        type: SPayMovementType.debitWithdrawal,
        amount: 50000,
        balanceAfter: 155000,
        title: 'Pencairan Dana ke BCA •••• 7890',
        referenceCode: 'WDL-2026-0101',
        createdAtLabel: '7 hari lalu, 14:10 WIB',
      ),
      SPayMovementItem(
        id: 'mov-101',
        type: SPayMovementType.creditRefund,
        amount: 205000,
        balanceAfter: 205000,
        title: 'Refund Klaim After-Sales #WRM-2026-01',
        referenceCode: 'RFN-2026-0101',
        createdAtLabel: '8 hari lalu, 15:20 WIB',
      ),
    ];
  }

  static List<BankDestinationModel> createInitialBanks() {
    return const [
      BankDestinationModel(
        id: 'bnk-bca-1',
        bank: SupportedBank.bca,
        accountNumber: '5420817890',
        accountHolderName: 'Budi Santoso',
        verificationStatus: BankVerificationStatus.verified,
      ),
      BankDestinationModel(
        id: 'bnk-mandiri-2',
        bank: SupportedBank.mandiri,
        accountNumber: '1370009876543',
        accountHolderName: 'Budi Santoso',
        verificationStatus: BankVerificationStatus.pendingVerification,
      ),
    ];
  }

  static List<WithdrawalRequestModel> createInitialWithdrawals() {
    return const [
      WithdrawalRequestModel(
        id: 'wd-102',
        referenceNumber: 'WDL-2026-0102',
        bankDestinationId: 'bnk-bca-1',
        bankLabel: 'BCA',
        maskedAccountNumber: '•••• 7890',
        accountHolderName: 'Budi Santoso',
        grossAmount: 50000,
        transferFee: biFastTransferFee,
        netAmount: 50000,
        status: WithdrawalStatus.processing,
        createdAtLabel: 'Hari ini, 08:15 WIB',
      ),
      WithdrawalRequestModel(
        id: 'wd-101',
        referenceNumber: 'WDL-2026-0101',
        bankDestinationId: 'bnk-bca-1',
        bankLabel: 'BCA',
        maskedAccountNumber: '•••• 7890',
        accountHolderName: 'Budi Santoso',
        grossAmount: 50000,
        transferFee: biFastTransferFee,
        netAmount: 50000,
        status: WithdrawalStatus.succeeded,
        createdAtLabel: '7 hari lalu, 14:10 WIB',
      ),
    ];
  }
}
