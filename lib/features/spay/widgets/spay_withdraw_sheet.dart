import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/spay_wallet_controller.dart';
import '../models/spay_models.dart';
import 'add_bank_account_sheet.dart';
import 'spay_withdraw_steps.dart';

enum _WithdrawStep { form, confirm, processing, receipt }

/// Multi-step S-Pay refund withdrawal modal (`CUST-21`): Form -> Confirm -> Processing -> Receipt.
class SPayWithdrawSheet extends StatefulWidget {
  const SPayWithdrawSheet({super.key, required this.controller});

  final SPayWalletController controller;

  static Future<WithdrawalRequestModel?> show(
    BuildContext context, {
    required SPayWalletController controller,
  }) {
    return ServioBottomSheet.show<WithdrawalRequestModel>(
      context,
      title: 'Tarik Saldo S-Pay Refund',
      subtitle: 'Transfer BI-FAST Gratis (Rp 0) ke rekening terverifikasi',
      child: SPayWithdrawSheet(controller: controller),
    );
  }

  @override
  State<SPayWithdrawSheet> createState() => _SPayWithdrawSheetState();
}

class _SPayWithdrawSheetState extends State<SPayWithdrawSheet> {
  final TextEditingController _amountController = TextEditingController();
  late String _selectedBankId;
  _WithdrawStep _step = _WithdrawStep.form;
  WithdrawalQuoteModel? _confirmedQuote;
  String? _remoteQuoteId;
  WithdrawalRequestModel? _lastResult;
  bool _simulateFailure = false;
  String? _amountError;
  Timer? _processingTimer;

  @override
  void initState() {
    super.initState();
    final verified = widget.controller.verifiedBanks;
    _selectedBankId = verified.isNotEmpty ? verified.first.id : '';
  }

  @override
  void dispose() {
    _processingTimer?.cancel();
    _amountController.dispose();
    super.dispose();
  }

  int get _parsedAmount {
    final digits = _amountController.text.replaceAll(RegExp(r'\D'), '');
    return int.tryParse(digits) ?? 0;
  }

  void _selectPreset(int amount) {
    _amountController.text = amount.toString();
    setState(() => _amountError = null);
  }

  Future<void> _openInlineAddBank() async {
    final created = await AddBankAccountSheet.show(
      context,
      controller: widget.controller,
    );
    if (created == null || !mounted) return;
    final verified = widget.controller.verifyBankAccount(created.id);
    setState(() {
      _selectedBankId = (verified ?? created).id;
      _amountError = null;
    });
    FloatingToast.show(
      context,
      message: 'Rekening ${(verified ?? created).bank.shortName} aktif & siap dicairkan.',
      type: ToastType.success,
    );
  }

  void _calculateQuotePreview() {
    final amount = _parsedAmount;
    if (amount < SPayWalletController.minWithdrawalAmount) {
      setState(() {
        _amountError =
            'Minimal penarikan ${CurrencyFormatter.formatIdr(SPayWalletController.minWithdrawalAmount)}';
      });
      return;
    }
    if (amount > widget.controller.availableBalance) {
      setState(() => _amountError = 'Nominal melebihi saldo tersedia');
      return;
    }
    final quote = widget.controller.quoteWithdrawal(
      amount,
      bankId: _selectedBankId,
    );
    if (quote == null) {
      setState(() => _amountError = 'Pilih rekening bank terverifikasi');
      return;
    }
    setState(() => _amountError = null);
  }

  Future<void> _goToConfirmation() async {
    final amount = _parsedAmount;
    if (amount < SPayWalletController.minWithdrawalAmount) {
      setState(() {
        _amountError =
            'Minimal penarikan ${CurrencyFormatter.formatIdr(SPayWalletController.minWithdrawalAmount)}';
      });
      return;
    }
    if (amount > widget.controller.availableBalance) {
      setState(() => _amountError = 'Nominal melebihi saldo tersedia');
      return;
    }

    if (widget.controller.hasRemoteSupport) {
      if (_selectedBankId.isEmpty) {
        setState(() => _amountError = 'Pilih rekening bank terverifikasi');
        return;
      }
      final remoteResult = await widget.controller.quoteWithdrawalRemote(
        amount,
        bankId: _selectedBankId,
      );
      if (!mounted) return;
      if (remoteResult == null) {
        setState(() {
          _amountError =
              widget.controller.syncError ?? 'Pilih rekening bank terverifikasi';
        });
        return;
      }
      setState(() {
        _amountError = null;
        _remoteQuoteId = remoteResult.quoteId;
        _confirmedQuote = remoteResult.quote;
        _step = _WithdrawStep.confirm;
      });
      return;
    }

    final quote = widget.controller.quoteWithdrawal(
      amount,
      bankId: _selectedBankId,
    );
    if (quote == null) {
      setState(() => _amountError = 'Pilih rekening bank terverifikasi');
      return;
    }

    setState(() {
      _amountError = null;
      _remoteQuoteId = null;
      _confirmedQuote = quote;
      _step = _WithdrawStep.confirm;
    });
  }

  Future<void> _startProcessingWithdrawal() async {
    final quote = _confirmedQuote;
    if (quote == null) return;
    setState(() => _step = _WithdrawStep.processing);
    if (widget.controller.hasRemoteSupport) {
      final request = await widget.controller.submitWithdrawalRemote(
        amount: quote.grossAmount,
        bankId: quote.bankDestinationId,
        quoteId: _remoteQuoteId,
      );
      if (!mounted) return;
      if (request == null) {
        FloatingToast.show(
          context,
          message:
              widget.controller.syncError ??
              'Pencairan gagal diproses. Periksa kembali saldo dan rekening.',
          type: ToastType.error,
        );
        setState(() => _step = _WithdrawStep.confirm);
        return;
      }
      setState(() {
        _lastResult = request;
        _step = _WithdrawStep.receipt;
      });
      return;
    }

    _processingTimer?.cancel();
    _processingTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final request = widget.controller.submitWithdrawal(
        amount: quote.grossAmount,
        bankId: quote.bankDestinationId,
        simulateFailure: _simulateFailure,
      );
      if (request == null) {
        FloatingToast.show(
          context,
          message:
              'Pencairan gagal diproses. Periksa kembali saldo dan rekening.',
          type: ToastType.error,
        );
        setState(() => _step = _WithdrawStep.confirm);
        return;
      }
      setState(() {
        _lastResult = request;
        _step = _WithdrawStep.receipt;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final verified = widget.controller.verifiedBanks;
    final selectedBank = verified.cast<BankDestinationModel?>().firstWhere(
          (b) => b?.id == (_confirmedQuote?.bankDestinationId ?? _selectedBankId),
          orElse: () => verified.isNotEmpty ? verified.first : null,
        );

    if (_step == _WithdrawStep.confirm &&
        _confirmedQuote != null &&
        selectedBank != null) {
      return WithdrawStageConfirmation(
        quote: _confirmedQuote!,
        bank: selectedBank,
        simulateFailure: _simulateFailure,
        onBack: () => setState(() => _step = _WithdrawStep.form),
        onConfirm: _startProcessingWithdrawal,
      );
    }
    if (_step == _WithdrawStep.processing &&
        _confirmedQuote != null &&
        selectedBank != null) {
      return WithdrawProcessingView(
        amount: _confirmedQuote!.grossAmount,
        bank: selectedBank,
      );
    }
    if (_step == _WithdrawStep.receipt && _lastResult != null) {
      return WithdrawReceiptResultView(
        request: _lastResult!,
        onDone: () => Navigator.of(context).pop(_lastResult),
      );
    }

    final colors = context.servioColors;
    final textTheme = context.servioText;
    final currentAmount = _parsedAmount;
    final liveQuote = widget.controller.quoteWithdrawal(
      currentAmount,
      bankId: _selectedBankId,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              'Rekening Tujuan Terverifikasi',
              style: textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            TextButton.icon(
              onPressed: _openInlineAddBank,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(PhosphorIconsBold.plus, size: 14),
              label: const Text('+ Tambah Rekening Baru'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (verified.isEmpty)
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.primaryBright),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Belum Ada Rekening Terverifikasi',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tambahkan rekening bank baru untuk langsung diverifikasi dan mencairkan dana.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  label: '+ Tambah Rekening Baru',
                  icon: PhosphorIconsBold.plus,
                  onPressed: _openInlineAddBank,
                ),
              ],
            ),
          )
        else
          for (final bank in verified) ...[
            InkWell(
              onTap: () => setState(() => _selectedBankId = bank.id),
              borderRadius: AppRadius.inputAll,
              child: Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: _selectedBankId == bank.id
                      ? colors.skyLight
                      : colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(
                    color: _selectedBankId == bank.id
                        ? colors.primaryBright
                        : colors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsBold.bank,
                      size: 20,
                      color: _selectedBankId == bank.id
                          ? colors.primaryBright
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${bank.bank.shortName} ${bank.maskedAccountNumber}',
                            style: textTheme.bodyPrimary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            bank.accountHolderName,
                            style: textTheme.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const StatusBadge(
                      label: 'Terverifikasi',
                      tone: StatusBadgeTone.success,
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        const SizedBox(height: AppSpacing.md),
        Text(
          'Nominal Penarikan (Saldo: ${CurrencyFormatter.formatIdr(widget.controller.availableBalance)})',
          style: AppTypography.tabularStyle(
            textTheme.caption.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _PresetChip(
              label: '20rb',
              selected: currentAmount == 20000,
              enabled: widget.controller.availableBalance >= 20000,
              onTap: () => _selectPreset(20000),
            ),
            _PresetChip(
              label: '50rb',
              selected: currentAmount == 50000,
              enabled: widget.controller.availableBalance >= 50000,
              onTap: () => _selectPreset(50000),
            ),
            _PresetChip(
              label: '100rb',
              selected: currentAmount == 100000,
              enabled: widget.controller.availableBalance >= 100000,
              onTap: () => _selectPreset(100000),
            ),
            _PresetChip(
              label: 'Tarik Semua',
              selected: currentAmount == widget.controller.availableBalance,
              enabled:
                  widget.controller.availableBalance >=
                  SPayWalletController.minWithdrawalAmount,
              onTap: () => _selectPreset(widget.controller.availableBalance),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('spay_withdraw_amount_field'),
          controller: _amountController,
          label: 'Atau Masukkan Nominal (Rp)',
          hint: 'Minimal Rp 20.000',
          errorText: _amountError,
          prefixIcon: PhosphorIconsRegular.currencyCircleDollar,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) => setState(() => _amountError = null),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Hitung Estimasi Biaya Transfer',
          icon: PhosphorIconsRegular.arrowsClockwise,
          onPressed: verified.isEmpty ? null : _calculateQuotePreview,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Mode Simulasi Gateway Pencairan',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: _PresetChip(
                label: 'Simulasi Berhasil',
                selected: !_simulateFailure,
                enabled: true,
                onTap: () => setState(() => _simulateFailure = false),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _PresetChip(
                label: 'Simulasi Gagal',
                selected: _simulateFailure,
                enabled: true,
                onTap: () => setState(() => _simulateFailure = true),
              ),
            ),
          ],
        ),
        if (liveQuote != null) ...[
          const SizedBox(height: AppSpacing.md),
          WithdrawQuoteBreakdownCard(quote: liveQuote),
        ],
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Lanjut Konfirmasi',
          icon: PhosphorIconsBold.arrowRight,
          onPressed: verified.isEmpty ? null : _goToConfirmation,
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceSoft,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: textTheme.caption.copyWith(
            color: selected
                ? ServioColorTokens.onPrimary
                : (enabled ? colors.textPrimary : colors.textDisabled),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
