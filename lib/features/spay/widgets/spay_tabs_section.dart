import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/spay_wallet_controller.dart';
import '../models/spay_models.dart';
import 'refund_detail_sheet.dart';

/// Four-tab ledger section for `SPayWalletScreen` (`CUST-21`).
class SPayTabsSection extends StatefulWidget {
  const SPayTabsSection({
    super.key,
    required this.controller,
    required this.onRefundTap,
    required this.onAddBankTap,
    required this.onVerifyBankTap,
  });

  final SPayWalletController controller;
  final ValueChanged<SPayRefundItem> onRefundTap;
  final VoidCallback onAddBankTap;
  final ValueChanged<BankDestinationModel> onVerifyBankTap;

  @override
  State<SPayTabsSection> createState() => _SPayTabsSectionState();
}

class _SPayTabsSectionState extends State<SPayTabsSection> {
  static const List<String> _tabLabels = [
    'Riwayat Refund',
    'Riwayat Mutasi Saldo',
    'Rekening Bank',
    'Riwayat Pencairan',
  ];

  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < _tabLabels.length; i++) ...[
                InkWell(
                  onTap: () => setState(() => _selectedTab = i),
                  borderRadius: AppRadius.pillAll,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selectedTab == i
                          ? colors.primary
                          : colors.surfaceCard,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: _selectedTab == i
                            ? colors.primary
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      _tabLabels[i],
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: _selectedTab == i
                            ? ServioColorTokens.onPrimary
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (i < _tabLabels.length - 1)
                  const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        switch (_selectedTab) {
          0 => _RefundList(
              refunds: widget.controller.refunds,
              onTap: widget.onRefundTap,
            ),
          1 => _MovementList(movements: widget.controller.movements),
          2 => _BankAccountsList(
              banks: widget.controller.banks,
              onAddBankTap: widget.onAddBankTap,
              onVerifyBankTap: widget.onVerifyBankTap,
            ),
          _ => _WithdrawalHistoryList(
              withdrawals: widget.controller.withdrawals,
            ),
        },
      ],
    );
  }
}

class _RefundList extends StatelessWidget {
  const _RefundList({required this.refunds, required this.onTap});

  final List<SPayRefundItem> refunds;
  final ValueChanged<SPayRefundItem> onTap;

  @override
  Widget build(BuildContext context) {
    if (refunds.isEmpty) {
      return const EmptyStateView(
        title: 'Belum Ada Riwayat Refund',
        message: 'Pengembalian dana dari pembatalan atau garansi akan muncul di sini.',
        icon: PhosphorIconsRegular.arrowCounterClockwise,
      );
    }
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      children: [
        for (final item in refunds) ...[
          InkWell(
            onTap: () => onTap(item),
            borderRadius: AppRadius.cardAll,
            child: GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          item.referenceNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        StatusBadge(
                          label: item.status.labelId,
                          tone: RefundDetailSheet.resolveStatusTone(item.status),
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    item.title,
                    style: textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.source.labelId} · ${item.createdAtLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.caption.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '+${CurrencyFormatter.formatIdr(item.amount)}',
                        style: AppTypography.tabularStyle(
                          textTheme.bodyPrimary.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _MovementList extends StatelessWidget {
  const _MovementList({required this.movements});

  final List<SPayMovementItem> movements;

  @override
  Widget build(BuildContext context) {
    if (movements.isEmpty) {
      return const EmptyStateView(
        title: 'Mutasi Ledger Kosong',
        message: 'Belum ada kredit refund maupun debit pencairan tercatat.',
        icon: PhosphorIconsRegular.listBullets,
      );
    }
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      children: [
        for (final item in movements) ...[
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  item.type.isCredit
                      ? PhosphorIconsFill.arrowCircleDownLeft
                      : PhosphorIconsFill.arrowCircleUpRight,
                  size: 24,
                  color: item.type.isCredit ? colors.success : colors.error,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${item.referenceCode} · ${item.createdAtLabel}',
                        style: textTheme.caption.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Saldo akhir: ${CurrencyFormatter.formatIdr(item.balanceAfter)}',
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  item.type.isCredit
                      ? '+${CurrencyFormatter.formatIdr(item.amount)}'
                      : '-${CurrencyFormatter.formatIdr(item.amount)}',
                  style: AppTypography.tabularStyle(
                    textTheme.bodyPrimary.copyWith(
                      color: item.type.isCredit ? colors.success : colors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _BankAccountsList extends StatelessWidget {
  const _BankAccountsList({
    required this.banks,
    required this.onAddBankTap,
    required this.onVerifyBankTap,
  });

  final List<BankDestinationModel> banks;
  final VoidCallback onAddBankTap;
  final ValueChanged<BankDestinationModel> onVerifyBankTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioButton.outline(
          label: 'Tambah Rekening',
          icon: PhosphorIconsBold.plus,
          onPressed: onAddBankTap,
        ),
        const SizedBox(height: AppSpacing.md),
        if (banks.isEmpty)
          const EmptyStateView(
            title: 'Belum Ada Rekening Bank',
            message: 'Tambahkan rekening bank tujuan untuk mencairkan saldo S-Pay.',
            icon: PhosphorIconsRegular.bank,
          )
        else
          for (final bank in banks) ...[
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        Text(
                          '${bank.bank.shortName} · ${bank.maskedAccountNumber}',
                          style: textTheme.h3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        StatusBadge(
                          label: bank.verificationStatus.labelId,
                          tone: switch (bank.verificationStatus) {
                            BankVerificationStatus.verified =>
                              StatusBadgeTone.success,
                            BankVerificationStatus.pendingVerification =>
                              StatusBadgeTone.warning,
                            BankVerificationStatus.rejected =>
                              StatusBadgeTone.error,
                          },
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    bank.accountHolderName,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  if (bank.verificationStatus ==
                      BankVerificationStatus.pendingVerification) ...[
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.secondary(
                      label: 'Verifikasi (Demo)',
                      icon: PhosphorIconsBold.checkCircle,
                      onPressed: () => onVerifyBankTap(bank),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _WithdrawalHistoryList extends StatelessWidget {
  const _WithdrawalHistoryList({required this.withdrawals});

  final List<WithdrawalRequestModel> withdrawals;

  @override
  Widget build(BuildContext context) {
    if (withdrawals.isEmpty) {
      return const EmptyStateView(
        title: 'Belum Ada Riwayat Pencairan',
        message: 'Pengajuan pencairan saldo ke rekening bank akan tercatat di sini.',
        icon: PhosphorIconsRegular.paperPlaneTilt,
      );
    }
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      children: [
        for (final item in withdrawals) ...[
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        item.referenceNumber,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      StatusBadge(
                        label: item.status.labelId,
                        tone: switch (item.status) {
                          WithdrawalStatus.succeeded => StatusBadgeTone.success,
                          WithdrawalStatus.processing ||
                          WithdrawalStatus.requested => StatusBadgeTone.info,
                          WithdrawalStatus.failed ||
                          WithdrawalStatus.rejected => StatusBadgeTone.error,
                        },
                        compact: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${item.bankLabel} ${item.maskedAccountNumber} · ${item.accountHolderName}',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tarik ${CurrencyFormatter.formatIdr(item.grossAmount)} · '
                  'Admin ${CurrencyFormatter.formatIdr(item.transferFee)} · '
                  'Bersih ${CurrencyFormatter.formatIdr(item.netAmount)}',
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(color: colors.textSecondary),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${item.railLabelSafe} · ${item.createdAtLabel}',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

extension on WithdrawalRequestModel {
  String get railLabelSafe => 'BI-FAST Instant · $stepUpReference';
}
