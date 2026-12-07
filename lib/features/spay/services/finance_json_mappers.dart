import '../models/spay_models.dart';

/// Synchronized payment status projection returned by Finance (`:8006`).
class FinancePaymentStatusDto {
  const FinancePaymentStatusDto({
    required this.paymentId,
    required this.status,
    required this.method,
    required this.channelCode,
    required this.amountIdr,
    required this.baseAmountIdr,
    required this.gatewayFeeIdr,
    required this.synced,
    this.syncMessage,
    this.qrString,
    this.vaNumber,
    this.expiresAt,
    this.paidAt,
  });

  final String paymentId;
  final String status;
  final String method;
  final String channelCode;
  final int amountIdr;
  final int baseAmountIdr;
  final int gatewayFeeIdr;
  final bool synced;
  final String? syncMessage;
  final String? qrString;
  final String? vaNumber;
  final DateTime? expiresAt;
  final DateTime? paidAt;
}

/// Customer S-Pay refund-only wallet summary (`GET /spay/me`).
class SPayAccountSummaryDto {
  const SPayAccountSummaryDto({
    required this.accountId,
    required this.availableIdr,
    required this.withdrawalLockedIdr,
    required this.canWithdraw,
    required this.sourceLabel,
    required this.isWalletPaymentEnabled,
  });

  final String accountId;
  final int availableIdr;
  final int withdrawalLockedIdr;
  final bool canWithdraw;
  final String sourceLabel;
  final bool isWalletPaymentEnabled;
}

Map<String, dynamic> asFinanceMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asFinanceList(dynamic raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

int asFinanceInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

DateTime? asFinanceDateTime(dynamic raw) {
  if (raw is DateTime) return raw;
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw.trim());
  }
  return null;
}

String formatFinanceDateLabel(dynamic rawLabel, dynamic rawIso) {
  final label = rawLabel?.toString().trim() ?? '';
  if (label.isNotEmpty) return label;
  final dt = asFinanceDateTime(rawIso);
  if (dt == null) return '-';
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/${local.year} $h:$min';
}

SupportedBank parseSupportedBank(String? code) {
  switch ((code ?? '').trim().toUpperCase()) {
    case 'MANDIRI':
      return SupportedBank.mandiri;
    case 'BRI':
      return SupportedBank.bri;
    case 'BNI':
      return SupportedBank.bni;
    case 'CIMB':
      return SupportedBank.cimb;
    case 'BSI':
      return SupportedBank.bsi;
    case 'PERMATA':
      return SupportedBank.permata;
    case 'BCA':
    default:
      return SupportedBank.bca;
  }
}

BankVerificationStatus parseBankVerificationStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'VERIFIED':
      return BankVerificationStatus.verified;
    case 'REJECTED':
      return BankVerificationStatus.rejected;
    case 'PENDING':
    case 'PENDING_VERIFICATION':
    default:
      return BankVerificationStatus.pendingVerification;
  }
}

SPayMovementType parseSPayMovementType(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'DEBIT_WITHDRAWAL':
    case 'WITHDRAWAL':
      return SPayMovementType.debitWithdrawal;
    case 'CREDIT_REFUND':
    default:
      return SPayMovementType.creditRefund;
  }
}

SPayRefundSource parseSPayRefundSource(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'AFTER_SALES_07':
    case 'WARRANTY_CLAIM':
      return SPayRefundSource.afterSales07;
    case 'ORDER_CANCELLATION':
    default:
      return SPayRefundSource.orderCancellation;
  }
}

SPayRefundStatus parseSPayRefundStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'PROCESSING':
      return SPayRefundStatus.processing;
    case 'SUCCEEDED':
    case 'COMPLETED':
      return SPayRefundStatus.succeeded;
    case 'FAILED':
      return SPayRefundStatus.failed;
    case 'REVERSED':
      return SPayRefundStatus.reversed;
    case 'PENDING':
    default:
      return SPayRefundStatus.pending;
  }
}

WithdrawalStatus parseWithdrawalStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'PROCESSING':
      return WithdrawalStatus.processing;
    case 'SUCCEEDED':
    case 'PAID':
      return WithdrawalStatus.succeeded;
    case 'FAILED':
      return WithdrawalStatus.failed;
    case 'REJECTED':
      return WithdrawalStatus.rejected;
    case 'REQUESTED':
    case 'PENDING':
    default:
      return WithdrawalStatus.requested;
  }
}

FinancePaymentStatusDto mapFinancePaymentStatus(Map<String, dynamic> raw) {
  final instruction = asFinanceMap(raw['payment_instruction']);
  return FinancePaymentStatusDto(
    paymentId: (raw['payment_id'] ?? raw['id'] ?? '').toString(),
    status: (raw['status'] ?? 'PENDING').toString().toUpperCase(),
    method: (raw['method'] ?? 'QRIS').toString().toUpperCase(),
    channelCode: (raw['channel_code'] ?? raw['method'] ?? 'QRIS')
        .toString()
        .toUpperCase(),
    amountIdr: asFinanceInt(raw['amount_idr']),
    baseAmountIdr: asFinanceInt(raw['base_amount_idr']),
    gatewayFeeIdr: asFinanceInt(raw['gateway_fee_idr']),
    synced: (raw['synced'] as bool?) ?? false,
    syncMessage: raw['sync_message']?.toString(),
    qrString: (instruction['qr_string'] ?? raw['qr_string'])?.toString(),
    vaNumber:
        (instruction['va_number'] ??
                instruction['bill_key'] ??
                raw['va_number'])
            ?.toString(),
    expiresAt: asFinanceDateTime(raw['expires_at'] ?? raw['expired_at']),
    paidAt: asFinanceDateTime(raw['paid_at']),
  );
}

SPayAccountSummaryDto mapSPayAccountSummary(Map<String, dynamic> raw) {
  return SPayAccountSummaryDto(
    accountId: (raw['account_id'] ?? raw['id'] ?? '').toString(),
    availableIdr: asFinanceInt(raw['available_idr']),
    withdrawalLockedIdr: asFinanceInt(raw['withdrawal_locked_idr']),
    canWithdraw: (raw['can_withdraw'] as bool?) ?? true,
    sourceLabel: (raw['source_label'] ?? 'REFUND_ONLY').toString(),
    isWalletPaymentEnabled: (raw['is_wallet_payment_enabled'] as bool?) ?? false,
  );
}

SPayMovementItem mapSPayMovement(Map<String, dynamic> raw) {
  return SPayMovementItem(
    id: (raw['id'] ?? '').toString(),
    type: parseSPayMovementType(raw['movement_type']?.toString()),
    amount: asFinanceInt(raw['amount_idr'] ?? raw['amount']),
    balanceAfter: asFinanceInt(raw['balance_after_idr'] ?? raw['balance_after']),
    title: (raw['title'] ?? raw['description'] ?? 'Mutasi S-Pay').toString(),
    referenceCode: (raw['reference_code'] ?? raw['reference_number'] ?? raw['id'] ?? '-')
        .toString(),
    createdAtLabel: formatFinanceDateLabel(raw['created_at_label'], raw['created_at']),
  );
}

SPayRefundItem mapSPayRefund(Map<String, dynamic> raw) {
  return SPayRefundItem(
    id: (raw['id'] ?? '').toString(),
    referenceNumber: (raw['reference_number'] ?? raw['id'] ?? '-').toString(),
    source: parseSPayRefundSource(raw['source']?.toString()),
    status: parseSPayRefundStatus(raw['status']?.toString()),
    amount: asFinanceInt(raw['amount_idr'] ?? raw['amount']),
    title: (raw['title'] ?? 'Pengembalian Dana SERVIO').toString(),
    orderId: raw['order_id']?.toString(),
    warrantyClaimId: raw['warranty_claim_id']?.toString(),
    caseId: raw['case_id']?.toString(),
    productSubtotalIdr: raw['product_subtotal_idr'] == null
        ? null
        : asFinanceInt(raw['product_subtotal_idr']),
    shippingCustomerIdr: raw['shipping_customer_idr'] == null
        ? null
        : asFinanceInt(raw['shipping_customer_idr']),
    appFeeAllocatedIdr: raw['app_fee_allocated_idr'] == null
        ? null
        : asFinanceInt(raw['app_fee_allocated_idr']),
    createdAtLabel: formatFinanceDateLabel(raw['created_at_label'], raw['created_at']),
    fundedAtLabel: raw['funded_at_label']?.toString(),
    creditedAtLabel: raw['credited_at_label']?.toString(),
  );
}

BankDestinationModel mapBankDestination(Map<String, dynamic> raw) {
  final last4 = (raw['account_last4'] ?? '').toString().trim();
  final rawAccount = (raw['account_number'] ?? '').toString().trim();
  final resolvedAccount = rawAccount.isNotEmpty
      ? rawAccount
      : (last4.isNotEmpty ? '000000$last4' : '0000');

  return BankDestinationModel(
    id: (raw['id'] ?? '').toString(),
    bank: parseSupportedBank(raw['bank_code']?.toString()),
    accountNumber: resolvedAccount,
    accountHolderName:
        (raw['account_holder_name'] ??
                raw['account_holder_name_masked'] ??
                'Pemilik Rekening')
            .toString(),
    verificationStatus: parseBankVerificationStatus(
      raw['verification_status']?.toString(),
    ),
  );
}

WithdrawalRequestModel mapWithdrawalRequest(
  Map<String, dynamic> raw, {
  String fallbackBankDestinationId = '',
  String fallbackBankLabel = 'Bank',
  String fallbackMaskedAccount = '••••',
  String fallbackAccountHolderName = '-',
}) {
  final id = (raw['withdrawal_id'] ?? raw['id'] ?? '').toString();
  final bank = asFinanceMap(raw['bank_destination']);
  final last4 = (bank['account_last4'] ?? '').toString();
  final masked = raw['masked_account_number']?.toString() ??
      (last4.isNotEmpty ? '•••• $last4' : fallbackMaskedAccount);

  return WithdrawalRequestModel(
    id: id,
    referenceNumber: (raw['reference_number'] ?? id).toString(),
    bankDestinationId: (raw['bank_destination_id'] ?? bank['id'] ?? fallbackBankDestinationId)
        .toString(),
    bankLabel: (raw['bank_label'] ?? bank['bank_code'] ?? fallbackBankLabel)
        .toString(),
    maskedAccountNumber: masked,
    accountHolderName:
        (raw['account_holder_name'] ??
                bank['account_holder_name_masked'] ??
                fallbackAccountHolderName)
            .toString(),
    grossAmount: asFinanceInt(raw['requested_amount_idr'] ?? raw['gross_amount']),
    transferFee: asFinanceInt(raw['transfer_fee_idr'] ?? raw['transfer_fee']),
    netAmount: asFinanceInt(raw['net_to_bank_idr'] ?? raw['net_amount']),
    status: parseWithdrawalStatus(raw['status']?.toString()),
    createdAtLabel: formatFinanceDateLabel(raw['created_at_label'], raw['created_at']),
  );
}
