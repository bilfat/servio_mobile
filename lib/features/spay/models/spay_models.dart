/// Processing states for customer refund disbursements into S-Pay (`CUST-21`).
enum SPayRefundStatus {
  pending,
  processing,
  succeeded,
  failed,
  reversed;

  String get code => switch (this) {
    pending => 'PENDING',
    processing => 'PROCESSING',
    succeeded => 'SUCCEEDED',
    failed => 'FAILED',
    reversed => 'REVERSED',
  };

  String get labelId => switch (this) {
    pending => 'Menunggu',
    processing => 'Diproses',
    succeeded => 'Berhasil',
    failed => 'Gagal',
    reversed => 'Dibatalkan',
  };
}

/// Allowed origins for refund-only S-Pay credits (no top-up allowed).
enum SPayRefundSource {
  afterSales07,
  orderCancellation;

  String get code => switch (this) {
    afterSales07 => 'AFTER_SALES_07',
    orderCancellation => 'ORDER_CANCELLATION',
  };

  String get labelId => switch (this) {
    afterSales07 => 'Klaim After-Sales',
    orderCancellation => 'Pembatalan Order',
  };
}

/// Ledger movement types on the refund-only S-Pay balance.
enum SPayMovementType {
  creditRefund,
  debitWithdrawal;

  String get code => switch (this) {
    creditRefund => 'CREDIT_REFUND',
    debitWithdrawal => 'DEBIT_WITHDRAWAL',
  };

  String get labelId => switch (this) {
    creditRefund => 'Dana Masuk (Refund)',
    debitWithdrawal => 'Penarikan Dana',
  };

  bool get isCredit => this == creditRefund;
}

/// Verification status of a registered customer bank destination.
enum BankVerificationStatus {
  pendingVerification,
  verified,
  rejected;

  String get code => switch (this) {
    pendingVerification => 'PENDING_VERIFICATION',
    verified => 'VERIFIED',
    rejected => 'REJECTED',
  };

  String get labelId => switch (this) {
    pendingVerification => 'Menunggu Verifikasi',
    verified => 'Terverifikasi',
    rejected => 'Ditolak',
  };
}

/// Status of a bank withdrawal request (`CUST-21`).
enum WithdrawalStatus {
  requested,
  processing,
  succeeded,
  failed,
  rejected;

  String get code => switch (this) {
    requested => 'REQUESTED',
    processing => 'PROCESSING',
    succeeded => 'SUCCEEDED',
    failed => 'FAILED',
    rejected => 'REJECTED',
  };

  String get labelId => switch (this) {
    requested => 'Diajukan',
    processing => 'Diproses',
    succeeded => 'Berhasil',
    failed => 'Gagal',
    rejected => 'Ditolak',
  };
}

/// Supported Indonesian banks for S-Pay refund withdrawal (`CUST-21`).
enum SupportedBank {
  bca,
  mandiri,
  bri,
  bni,
  cimb,
  bsi,
  permata;

  String get code => switch (this) {
    bca => 'BCA',
    mandiri => 'MANDIRI',
    bri => 'BRI',
    bni => 'BNI',
    cimb => 'CIMB',
    bsi => 'BSI',
    permata => 'PERMATA',
  };

  String get shortName => switch (this) {
    bca => 'BCA',
    mandiri => 'Mandiri',
    bri => 'BRI',
    bni => 'BNI',
    cimb => 'CIMB Niaga',
    bsi => 'BSI',
    permata => 'Permata',
  };

  String get label => switch (this) {
    bca => 'Bank Central Asia (BCA)',
    mandiri => 'Bank Mandiri',
    bri => 'Bank Rakyat Indonesia (BRI)',
    bni => 'Bank Negara Indonesia (BNI)',
    cimb => 'Bank CIMB Niaga',
    bsi => 'Bank Syariah Indonesia (BSI)',
    permata => 'Bank Permata',
  };
}

/// Individual refund disbursement entry in the S-Pay `Riwayat Refund` tab.
class SPayRefundItem {
  const SPayRefundItem({
    required this.id,
    required this.referenceNumber,
    required this.source,
    required this.status,
    required this.amount,
    required this.title,
    this.orderId,
    this.warrantyClaimId,
    this.caseId,
    this.productSubtotalIdr,
    this.shippingCustomerIdr,
    this.appFeeAllocatedIdr,
    required this.createdAtLabel,
    this.fundedAtLabel,
    this.creditedAtLabel,
    this.timelineNotes = const <String>[],
  });

  final String id;
  final String referenceNumber;
  final SPayRefundSource source;
  final SPayRefundStatus status;
  final int amount;
  final String title;
  final String? orderId;
  final String? warrantyClaimId;
  final String? caseId;
  final int? productSubtotalIdr;
  final int? shippingCustomerIdr;
  final int? appFeeAllocatedIdr;
  final String createdAtLabel;
  final String? fundedAtLabel;
  final String? creditedAtLabel;
  final List<String> timelineNotes;

  bool get isReversed => status == SPayRefundStatus.reversed;

  SPayRefundItem copyWith({
    SPayRefundStatus? status,
    List<String>? timelineNotes,
  }) {
    return SPayRefundItem(
      id: id,
      referenceNumber: referenceNumber,
      source: source,
      status: status ?? this.status,
      amount: amount,
      title: title,
      orderId: orderId,
      warrantyClaimId: warrantyClaimId,
      caseId: caseId,
      productSubtotalIdr: productSubtotalIdr,
      shippingCustomerIdr: shippingCustomerIdr,
      appFeeAllocatedIdr: appFeeAllocatedIdr,
      createdAtLabel: createdAtLabel,
      fundedAtLabel: fundedAtLabel,
      creditedAtLabel: creditedAtLabel,
      timelineNotes: timelineNotes ?? this.timelineNotes,
    );
  }
}

/// Credit or debit ledger movement entry in the S-Pay `Riwayat Mutasi Saldo` tab.
class SPayMovementItem {
  const SPayMovementItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.title,
    required this.referenceCode,
    required this.createdAtLabel,
  });

  final String id;
  final SPayMovementType type;
  final int amount;
  final int balanceAfter;
  final String title;
  final String referenceCode;
  final String createdAtLabel;

  int get signedAmount => type.isCredit ? amount : -amount;
}

/// Customer bank destination account for refund withdrawal.
class BankDestinationModel {
  const BankDestinationModel({
    required this.id,
    required this.bank,
    required this.accountNumber,
    required this.accountHolderName,
    required this.verificationStatus,
  });

  final String id;
  final SupportedBank bank;
  final String accountNumber;
  final String accountHolderName;
  final BankVerificationStatus verificationStatus;

  String get maskedAccountNumber {
    if (accountNumber.length <= 4) return accountNumber;
    final tail = accountNumber.substring(accountNumber.length - 4);
    return '•••• $tail';
  }

  BankDestinationModel copyWith({
    BankVerificationStatus? verificationStatus,
  }) {
    return BankDestinationModel(
      id: id,
      bank: bank,
      accountNumber: accountNumber,
      accountHolderName: accountHolderName,
      verificationStatus: verificationStatus ?? this.verificationStatus,
    );
  }
}

/// Stage 1 BI-FAST transfer fee quote before submitting an S-Pay withdrawal.
class WithdrawalQuoteModel {
  const WithdrawalQuoteModel({
    required this.bankDestinationId,
    required this.grossAmount,
    required this.transferFee,
    required this.netAmount,
    this.railLabel = 'BI-FAST Instant',
  });

  final String bankDestinationId;
  final int grossAmount;
  final int transferFee;
  final int netAmount;
  final String railLabel;
}

/// Submitted S-Pay refund withdrawal request (`CUST-21`).
class WithdrawalRequestModel {
  const WithdrawalRequestModel({
    required this.id,
    required this.referenceNumber,
    required this.bankDestinationId,
    required this.bankLabel,
    required this.maskedAccountNumber,
    required this.accountHolderName,
    required this.grossAmount,
    required this.transferFee,
    required this.netAmount,
    required this.status,
    required this.createdAtLabel,
    this.stepUpReference = 'DEMO_STEP_UP_VERIFIED',
  });

  final String id;
  final String referenceNumber;
  final String bankDestinationId;
  final String bankLabel;
  final String maskedAccountNumber;
  final String accountHolderName;
  final int grossAmount;
  final int transferFee;
  final int netAmount;
  final WithdrawalStatus status;
  final String createdAtLabel;
  final String stepUpReference;

  WithdrawalRequestModel copyWith({
    WithdrawalStatus? status,
  }) {
    return WithdrawalRequestModel(
      id: id,
      referenceNumber: referenceNumber,
      bankDestinationId: bankDestinationId,
      bankLabel: bankLabel,
      maskedAccountNumber: maskedAccountNumber,
      accountHolderName: accountHolderName,
      grossAmount: grossAmount,
      transferFee: transferFee,
      netAmount: netAmount,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      stepUpReference: stepUpReference,
    );
  }
}
