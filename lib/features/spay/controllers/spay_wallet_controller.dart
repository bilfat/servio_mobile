import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_spay_wallet.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

/// Refund-only S-Pay customer wallet controller (`CUST-21`).
///
/// Enforces `REFUND_ONLY` ledger semantics: zero top-up and zero checkout payment
/// deduction. Only refund credits and 2-stage verified bank withdrawals are allowed.
class SPayWalletController extends ChangeNotifier {
  SPayWalletController({
    FinanceApiService? apiService,
    bool Function()? canUseRemote,
    int? initialAvailableBalance,
    int? initialWithdrawalLocked,
    List<SPayRefundItem>? initialRefunds,
    List<SPayMovementItem>? initialMovements,
    List<BankDestinationModel>? initialBanks,
    List<WithdrawalRequestModel>? initialWithdrawals,
  }) : _apiService = apiService,
       _canUseRemote = canUseRemote,
       _availableBalance =
           initialAvailableBalance ?? MockSpayWallet.initialAvailableBalance,
       _withdrawalLocked =
           initialWithdrawalLocked ?? MockSpayWallet.initialWithdrawalLocked,
       _refunds = List<SPayRefundItem>.of(
         initialRefunds ?? MockSpayWallet.createInitialRefunds(),
       ),
       _movements = List<SPayMovementItem>.of(
         initialMovements ?? MockSpayWallet.createInitialMovements(),
       ),
       _banks = List<BankDestinationModel>.of(
         initialBanks ?? MockSpayWallet.createInitialBanks(),
       ),
       _withdrawals = List<WithdrawalRequestModel>.of(
         initialWithdrawals ?? MockSpayWallet.createInitialWithdrawals(),
       );

  static const String sourceLabel = 'REFUND_ONLY';
  static const bool isWalletPaymentEnabled = false;
  static const int minWithdrawalAmount = 20000;
  static const int biFastAdminFee = 0;

  final FinanceApiService? _apiService;
  final bool Function()? _canUseRemote;
  int _availableBalance;
  int _withdrawalLocked;
  List<SPayRefundItem> _refunds;
  List<SPayMovementItem> _movements;
  List<BankDestinationModel> _banks;
  List<WithdrawalRequestModel> _withdrawals;
  int _nextSequence = 200;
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
    if (hasRemoteSupport) {
      unawaited(refreshWalletRemote());
      return;
    }
    notifyListeners();
  }

  /// Syncs S-Pay balance, movements, refunds, bank destinations, and withdrawals from `:8006`.
  Future<void> refreshWalletRemote() async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return;
    _isSyncing = true;
    _syncError = null;
    _safeNotify();
    try {
      final summary = await api.fetchSPayAccount();
      final movements = await api.fetchSPayMovements();
      final refunds = await api.fetchCustomerRefunds();
      final banks = await api.fetchBankDestinations();
      final withdrawals = await api.fetchWithdrawals();

      _availableBalance = summary.availableIdr;
      _withdrawalLocked = summary.withdrawalLockedIdr;
      _movements = List<SPayMovementItem>.of(movements);
      _refunds = List<SPayRefundItem>.of(refunds);
      _banks = List<BankDestinationModel>.of(banks);
      _withdrawals = List<WithdrawalRequestModel>.of(withdrawals);
      _hasSyncedRemote = true;
    } catch (error) {
      _syncError = error.toString();
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Registers a customer bank destination on `:8006` (or offline fallback).
  Future<BankDestinationModel?> addBankAccountRemote({
    required SupportedBank bank,
    required String accountNumber,
    required String accountHolderName,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return addBankAccount(
        bank: bank,
        accountNumber: accountNumber,
        accountHolderName: accountHolderName,
      );
    }
    try {
      final created = await api.addBankDestination(
        bankCode: bank.code,
        accountNumber: accountNumber.replaceAll(RegExp(r'\D'), ''),
        accountHolderName: accountHolderName.trim(),
      );
      _banks.insert(0, created);
      _syncError = null;
      _safeNotify();
      return created;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Requests Stage 1 withdrawal quote via `:8006` `POST /withdrawals/quote`.
  Future<({String quoteId, WithdrawalQuoteModel quote})?> quoteWithdrawalRemote(
    int amount, {
    required String bankId,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      final q = quoteWithdrawal(amount, bankId: bankId);
      if (q == null) return null;
      return (quoteId: 'local-qt', quote: q);
    }
    try {
      final result = await api.quoteWithdrawal(
        amountIdr: amount,
        bankDestinationId: bankId,
      );
      _syncError = null;
      return result;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Executes 2-stage withdrawal via `:8006` `POST /withdrawals/quote` + `POST /withdrawals`.
  Future<WithdrawalRequestModel?> submitWithdrawalRemote({
    required int amount,
    required String bankId,
    String? quoteId,
    String stepUpReference = 'OTP_VERIFIED',
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return submitWithdrawal(amount: amount, bankId: bankId);
    }
    final bankIndex = _banks.indexWhere((b) => b.id == bankId.trim());
    if (bankIndex < 0) return null;
    final bank = _banks[bankIndex];
    try {
      final resolvedQuoteId =
          (quoteId != null && quoteId.isNotEmpty)
          ? quoteId
          : (await api.quoteWithdrawal(
              amountIdr: amount,
              bankDestinationId: bank.id,
            )).quoteId;
      final created = await api.createWithdrawal(
        quoteId: resolvedQuoteId,
        bankDestinationId: bank.id,
        bankLabel: bank.bank.shortName,
        maskedAccountNumber: bank.maskedAccountNumber,
        accountHolderName: bank.accountHolderName,
        stepUpReference: stepUpReference,
      );
      _availableBalance = created.remainingAvailableIdr;
      _withdrawalLocked += created.withdrawal.grossAmount;
      _withdrawals.insert(0, created.withdrawal);
      _syncError = null;
      _safeNotify();
      return created.withdrawal;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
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
    _isSyncing = false;
    _syncError = null;
    if (_hasSyncedRemote) {
      _hasSyncedRemote = false;
      _availableBalance = 0;
      _withdrawalLocked = 0;
      _refunds = <SPayRefundItem>[];
      _movements = <SPayMovementItem>[];
      _banks = <BankDestinationModel>[];
      _withdrawals = <WithdrawalRequestModel>[];
    } else {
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
    }
    _nextSequence = 200;
    _safeNotify();
  }
}
