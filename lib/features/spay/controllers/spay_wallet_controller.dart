import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_spay_wallet.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';

/// Refund-only S-Pay customer wallet controller (`CUST-21`).
///
/// Enforces `REFUND_ONLY` ledger semantics: zero top-up and zero checkout payment
/// deduction. Only refund credits and 2-stage verified bank withdrawals are allowed.
class SPayWalletController extends ChangeNotifier {
  SPayWalletController({List<BankDestinationModel>? initialBanks})
    : _availableBalance = MockSpayWallet.initialAvailableBalance,
      _withdrawalLocked = MockSpayWallet.initialWithdrawalLocked,
      _refunds = List<SPayRefundItem>.of(MockSpayWallet.createInitialRefunds()),
      _movements = List<SPayMovementItem>.of(
        MockSpayWallet.createInitialMovements(),
      ),
      _banks = List<BankDestinationModel>.of(
        initialBanks ?? MockSpayWallet.createInitialBanks(),
      ),
      _withdrawals = List<WithdrawalRequestModel>.of(
        MockSpayWallet.createInitialWithdrawals(),
      );

  static const String sourceLabel = 'REFUND_ONLY';
  static const bool isWalletPaymentEnabled = false;
  static const int minWithdrawalAmount = 20000;
  static const int biFastAdminFee = 0;

  int _availableBalance;
  int _withdrawalLocked;
  List<SPayRefundItem> _refunds;
  List<SPayMovementItem> _movements;
  List<BankDestinationModel> _banks;
  List<WithdrawalRequestModel> _withdrawals;
  int _nextSequence = 200;

  int get availableBalance => _availableBalance;
  int get withdrawalLocked => _withdrawalLocked;

  int get pendingRefundTotal => _refunds
      .where(
        (r) =>
            r.status == SPayRefundStatus.pending ||
            r.status == SPayRefundStatus.processing,
      )
      .fold<int>(0, (sum, r) => sum + r.amount);

  List<SPayRefundItem> get refunds => UnmodifiableListView(_refunds);
  List<SPayMovementItem> get movements => UnmodifiableListView(_movements);
  List<BankDestinationModel> get banks => UnmodifiableListView(_banks);
  List<BankDestinationModel> get verifiedBanks => UnmodifiableListView(
    _banks
        .where((b) => b.verificationStatus == BankVerificationStatus.verified)
        .toList(growable: false),
  );
  List<WithdrawalRequestModel> get withdrawals =>
      UnmodifiableListView(_withdrawals);

  /// Records a refund disbursement from order cancellation or After-Sales `07`.
  ///
  /// Credits [_availableBalance] and appends a [SPayMovementType.creditRefund]
  /// ledger entry only when [status] is [SPayRefundStatus.succeeded].
  SPayRefundItem? creditRefund({
    required int amount,
    required SPayRefundSource source,
    required String referenceId,
    required String title,
    String? description,
    SPayRefundStatus status = SPayRefundStatus.succeeded,
  }) {
    final trimmedRef = referenceId.trim();
    final trimmedTitle = title.trim();
    if (amount <= 0 || trimmedRef.isEmpty || trimmedTitle.isEmpty) {
      return null;
    }

    final seq = _nextSequence++;
    final refNo = 'RFN-2026-${seq.toString().padLeft(4, '0')}';
    final isWarrantyRef = trimmedRef.toLowerCase().startsWith('wrm');
    final note = description?.trim();

    final refund = SPayRefundItem(
      id: 'ref-$seq',
      referenceNumber: refNo,
      source: source,
      status: status,
      amount: amount,
      title: trimmedTitle,
      orderId: isWarrantyRef ? null : trimmedRef,
      warrantyClaimId: isWarrantyRef ? trimmedRef : null,
      createdAtLabel: 'Baru saja',
      timelineNotes: [
        if (note != null && note.isNotEmpty) note,
        status == SPayRefundStatus.succeeded
            ? 'Dana Rp $amount dikreditkan ke saldo S-Pay Refund'
            : 'Pengajuan refund tercatat (${status.labelId})',
      ],
    );

    _refunds.insert(0, refund);

    if (status == SPayRefundStatus.succeeded) {
      _availableBalance += amount;
      _movements.insert(
        0,
        SPayMovementItem(
          id: 'mov-$seq',
          type: SPayMovementType.creditRefund,
          amount: amount,
          balanceAfter: _availableBalance,
          title: trimmedTitle,
          referenceCode: refNo,
          createdAtLabel: 'Baru saja',
        ),
      );
    }

    notifyListeners();
    return refund;
  }

  /// Registers a customer bank destination starting in `pendingVerification`.
  BankDestinationModel? addBankAccount({
    required SupportedBank bank,
    required String accountNumber,
    required String accountHolderName,
  }) {
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    final holder = accountHolderName.trim();
    if (digits.length < 6 || holder.isEmpty) {
      return null;
    }

    final seq = _nextSequence++;
    final created = BankDestinationModel(
      id: 'bnk-${bank.code.toLowerCase()}-$seq',
      bank: bank,
      accountNumber: digits,
      accountHolderName: holder,
      verificationStatus: BankVerificationStatus.pendingVerification,
    );
    _banks.insert(0, created);
    notifyListeners();
    return created;
  }

  /// Transitions a bank destination from `pendingVerification` to `verified`.
  BankDestinationModel? verifyBankAccount(String bankId) {
    final idx = _banks.indexWhere((b) => b.id == bankId.trim());
    if (idx < 0) return null;

    final current = _banks[idx];
    if (current.verificationStatus !=
        BankVerificationStatus.pendingVerification) {
      return null;
    }

    final updated = current.copyWith(
      verificationStatus: BankVerificationStatus.verified,
    );
    _banks[idx] = updated;
    notifyListeners();
    return updated;
  }

  /// Stage 1 withdrawal quote validating bounds `[minWithdrawalAmount, availableBalance]`.
  WithdrawalQuoteModel? quoteWithdrawal(int amount, {String? bankId}) {
    if (amount < minWithdrawalAmount || amount > _availableBalance) {
      return null;
    }
    final verified = verifiedBanks;
    if (verified.isEmpty) return null;
    final String resolvedBankId;
    if (bankId != null) {
      final trimmed = bankId.trim();
      if (!verified.any((b) => b.id == trimmed)) return null;
      resolvedBankId = trimmed;
    } else {
      resolvedBankId = verified.first.id;
    }
    return WithdrawalQuoteModel(
      bankDestinationId: resolvedBankId,
      grossAmount: amount,
      transferFee: biFastAdminFee,
      netAmount: amount - biFastAdminFee,
    );
  }

  /// Refreshes S-Pay ledger state and notifies observers (`CUST-21`).
  void refreshWallet() {
    notifyListeners();
  }

  /// Stage 2 withdrawal submission: debits [_availableBalance], locks funds, and records ledger debit.
  /// When [simulateFailure] is `true`, records a `FAILED` attempt without deducting balance.
  WithdrawalRequestModel? submitWithdrawal({
    required int amount,
    required String bankId,
    bool simulateFailure = false,
  }) {
    if (amount < minWithdrawalAmount || amount > _availableBalance) {
      return null;
    }

    final bankIndex = _banks.indexWhere((b) => b.id == bankId.trim());
    if (bankIndex < 0) return null;
    final bank = _banks[bankIndex];
    if (bank.verificationStatus != BankVerificationStatus.verified) {
      return null;
    }

    final seq = _nextSequence++;
    final refNo = 'WDL-2026-${seq.toString().padLeft(4, '0')}';

    if (simulateFailure) {
      final failedRequest = WithdrawalRequestModel(
        id: 'wd-$seq',
        referenceNumber: refNo,
        bankDestinationId: bank.id,
        bankLabel: bank.bank.shortName,
        maskedAccountNumber: bank.maskedAccountNumber,
        accountHolderName: bank.accountHolderName,
        grossAmount: amount,
        transferFee: biFastAdminFee,
        netAmount: amount - biFastAdminFee,
        status: WithdrawalStatus.failed,
        createdAtLabel: 'Baru saja',
      );
      _withdrawals.insert(0, failedRequest);
      notifyListeners();
      return failedRequest;
    }

    _availableBalance -= amount;
    _withdrawalLocked += amount;

    _movements.insert(
      0,
      SPayMovementItem(
        id: 'mov-$seq',
        type: SPayMovementType.debitWithdrawal,
        amount: amount,
        balanceAfter: _availableBalance,
        title: 'Pencairan Dana ke ${bank.bank.shortName} ${bank.maskedAccountNumber}',
        referenceCode: refNo,
        createdAtLabel: 'Baru saja',
      ),
    );

    final request = WithdrawalRequestModel(
      id: 'wd-$seq',
      referenceNumber: refNo,
      bankDestinationId: bank.id,
      bankLabel: bank.bank.shortName,
      maskedAccountNumber: bank.maskedAccountNumber,
      accountHolderName: bank.accountHolderName,
      grossAmount: amount,
      transferFee: biFastAdminFee,
      netAmount: amount - biFastAdminFee,
      status: WithdrawalStatus.requested,
      createdAtLabel: 'Baru saja',
    );
    _withdrawals.insert(0, request);

    notifyListeners();
    return request;
  }

  /// Restores seeded mock wallet state on customer logout.
  void resetForLogout() {
    _availableBalance = MockSpayWallet.initialAvailableBalance;
    _withdrawalLocked = MockSpayWallet.initialWithdrawalLocked;
    _refunds = List<SPayRefundItem>.of(MockSpayWallet.createInitialRefunds());
    _movements = List<SPayMovementItem>.of(
      MockSpayWallet.createInitialMovements(),
    );
    _banks = List<BankDestinationModel>.of(
      MockSpayWallet.createInitialBanks(),
    );
    _withdrawals = List<WithdrawalRequestModel>.of(
      MockSpayWallet.createInitialWithdrawals(),
    );
    _nextSequence = 200;
    notifyListeners();
  }
}
