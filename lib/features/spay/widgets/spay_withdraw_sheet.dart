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

/// Two-stage S-Pay refund withdrawal modal (`CUST-21`): Stage 1 quote -> Stage 2 confirmation.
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
      subtitle: 'Transfer BI-FAST ke rekening bank terverifikasi',
      child: SPayWithdrawSheet(controller: controller),
    );
  }

  @override
  State<SPayWithdrawSheet> createState() => _SPayWithdrawSheetState();
}

class _SPayWithdrawSheetState extends State<SPayWithdrawSheet> {
  final TextEditingController _amountController = TextEditingController();
  late String _selectedBankId;
  WithdrawalQuoteModel? _confirmedQuote;
  String? _amountError;

  @override
  void initState() {
    super.initState();
    final verified = widget.controller.verifiedBanks;
    _selectedBankId = verified.isNotEmpty ? verified.first.id : '';
  }

  @override
  void dispose() {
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

  void _goToConfirmation() {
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

    setState(() {
      _amountError = null;
      _confirmedQuote = quote;
    });
  }

  void _submitWithdrawal() {
    final quote = _confirmedQuote;
    if (quote == null) return;

    final request = widget.controller.submitWithdrawal(
      amount: quote.grossAmount,
      bankId: quote.bankDestinationId,
    );
    if (request == null) {
      FloatingToast.show(
        context,
        message: 'Pencairan gagal diproses. Periksa kembali saldo dan rekening.',
        type: ToastType.error,
      );
      return;
    }

    FloatingToast.show(
      context,
      message: 'Pengajuan pencairan ${request.referenceNumber} diproses.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(request);
  }

  @override
  Widget build(BuildContext context) {
    final verified = widget.controller.verifiedBanks;
    if (_confirmedQuote != null) {
      final selectedBank = verified.firstWhere(
        (b) => b.id == _confirmedQuote!.bankDestinationId,
        orElse: () => verified.first,
      );
      return _StageTwoConfirmation(
        quote: _confirmedQuote!,
        bank: selectedBank,
        onBack: () => setState(() => _confirmedQuote = null),
        onConfirm: _submitWithdrawal,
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
        Text(
          'Rekening Tujuan Terverifikasi',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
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
              enabled: widget.controller.availableBalance >=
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
        if (liveQuote != null) ...[
          const SizedBox(height: AppSpacing.md),
          _QuoteBreakdownCard(quote: liveQuote),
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

class _StageTwoConfirmation extends StatelessWidget {
  const _StageTwoConfirmation({
    required this.quote,
    required this.bank,
    required this.onBack,
    required this.onConfirm,
  });

  final WithdrawalQuoteModel quote;
  final BankDestinationModel bank;
  final VoidCallback onBack;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Konfirmasi Penarikan',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Pastikan rekening tujuan dan rincian biaya BI-FAST sudah benar.',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${bank.bank.shortName} ${bank.maskedAccountNumber}',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'a.n. ${bank.accountHolderName}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.sm),
              StatusBadge(
                label: quote.railLabel,
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _QuoteBreakdownCard(quote: quote),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Ajukan Pencairan',
          icon: PhosphorIconsBold.checkCircle,
          onPressed: onConfirm,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Ubah Nominal',
          onPressed: onBack,
        ),
      ],
    );
  }
}

class _QuoteBreakdownCard extends StatelessWidget {
  const _QuoteBreakdownCard({required this.quote});

  final WithdrawalQuoteModel quote;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.sky.withValues(alpha: 0.45)),
      ),
      child: Column(
        children: [
          _BreakdownRow(
            label: 'Nominal Penarikan',
            value: CurrencyFormatter.formatIdr(quote.grossAmount),
          ),
          const SizedBox(height: AppSpacing.xs),
          _BreakdownRow(
            label: 'Biaya Admin BI-FAST',
            value: CurrencyFormatter.formatIdr(quote.transferFee),
          ),
          Divider(height: AppSpacing.lg, color: colors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Dana Diterima Bersih',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatIdr(quote.netAmount),
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        Text(
          value,
          style: AppTypography.tabularStyle(
            textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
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
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceSoft,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: selected ? colors.primary : colors.border,
          ),
        ),
        child: Text(
          label,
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
