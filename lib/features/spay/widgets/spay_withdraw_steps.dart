import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/spay_models.dart';

/// BI-FAST Rp 0 quote breakdown card inside `SPayWithdrawSheet`.
class WithdrawQuoteBreakdownCard extends StatelessWidget {
  const WithdrawQuoteBreakdownCard({super.key, required this.quote});

  final WithdrawalQuoteModel quote;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final feeLabel = quote.transferFee == 0
        ? 'Gratis (Rp 0)'
        : CurrencyFormatter.formatIdr(quote.transferFee);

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
            value: feeLabel,
            highlightSuccess: quote.transferFee == 0,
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
  const _BreakdownRow({
    required this.label,
    required this.value,
    this.highlightSuccess = false,
  });

  final String label;
  final String value;
  final bool highlightSuccess;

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
              color: highlightSuccess ? colors.success : colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Stage 2 confirmation view prior to processing simulation.
class WithdrawStageConfirmation extends StatelessWidget {
  const WithdrawStageConfirmation({
    super.key,
    required this.quote,
    required this.bank,
    required this.simulateFailure,
    required this.onBack,
    required this.onConfirm,
  });

  final WithdrawalQuoteModel quote;
  final BankDestinationModel bank;
  final bool simulateFailure;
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
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusBadge(
                    label: quote.railLabel,
                    tone: StatusBadgeTone.info,
                    compact: true,
                  ),
                  StatusBadge(
                    label: simulateFailure
                        ? 'Mode: Simulasi Gagal'
                        : 'Mode: Simulasi Berhasil',
                    tone: simulateFailure
                        ? StatusBadgeTone.error
                        : StatusBadgeTone.success,
                    compact: true,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        WithdrawQuoteBreakdownCard(quote: quote),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Ajukan Pencairan',
          icon: PhosphorIconsBold.checkCircle,
          onPressed: onConfirm,
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(label: 'Ubah Nominal', onPressed: onBack),
      ],
    );
  }
}

/// Step 2 Processing spinner view.
class WithdrawProcessingView extends StatelessWidget {
  const WithdrawProcessingView({
    super.key,
    required this.amount,
    required this.bank,
  });

  final int amount;
  final BankDestinationModel bank;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.lg),
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Memproses Simulasi Pencairan...',
          textAlign: TextAlign.center,
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Menghubungkan ke jaringan kliring BI-FAST untuk ${bank.bank.shortName} ${bank.maskedAccountNumber} (${CurrencyFormatter.formatIdr(amount)}).',
          textAlign: TextAlign.center,
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// Step 3 Struk Resmi result view (Succeeded or Failed).
class WithdrawReceiptResultView extends StatelessWidget {
  const WithdrawReceiptResultView({
    super.key,
    required this.request,
    required this.onDone,
  });

  final WithdrawalRequestModel request;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isSuccess = request.status != WithdrawalStatus.failed &&
        request.status != WithdrawalStatus.rejected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Icon(
            isSuccess
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsFill.warningCircle,
            size: 48,
            color: isSuccess ? colors.success : colors.error,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          isSuccess
              ? 'Struk Resmi Pencairan Dana'
              : 'Simulasi Pencairan Gagal',
          textAlign: TextAlign.center,
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          isSuccess
              ? 'Pengajuan pencairan telah diteruskan ke Finance Ops Servio.'
              : 'Simulasi gagal dari gateway kliring. Saldo S-Pay Anda tetap aman dan tidak berkurang.',
          textAlign: TextAlign.center,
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
            children: [
              _BreakdownRow(
                label: 'Nomor Referensi',
                value: request.referenceNumber,
              ),
              const SizedBox(height: AppSpacing.xs),
              _BreakdownRow(
                label: 'Rekening Tujuan',
                value: '${request.bankLabel} ${request.maskedAccountNumber}',
              ),
              const SizedBox(height: AppSpacing.xs),
              _BreakdownRow(
                label: 'Nominal Penarikan',
                value: CurrencyFormatter.formatIdr(request.grossAmount),
              ),
              const SizedBox(height: AppSpacing.xs),
              _BreakdownRow(
                label: 'Biaya Transfer BI-FAST',
                value: request.transferFee == 0
                    ? 'Gratis (Rp 0)'
                    : CurrencyFormatter.formatIdr(request.transferFee),
                highlightSuccess: request.transferFee == 0,
              ),
              const SizedBox(height: AppSpacing.xs),
              _BreakdownRow(
                label: 'Status Transaksi',
                value: request.status.labelId,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
          ),
          child: Text(
            'Simulasi pencairan selesai. Tidak ada dana nyata yang ditransfer.',
            textAlign: TextAlign.center,
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Selesai & Kembali',
          icon: PhosphorIconsBold.check,
          onPressed: onDone,
        ),
      ],
    );
  }
}
