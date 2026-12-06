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
import 'spay_movement_detail_sheet.dart';

/// Four-tab ledger section for `SPayWalletScreen` (`CUST-21`).
class SPayTabsSection extends StatefulWidget {
  const SPayTabsSection({
    super.key,
    required this.controller,
    required this.onRefundTap,
    required this.onAddBankTap,
    required this.onVerifyBankTap,
    this.selectedTab,
    this.onTabChanged,
  });

  final SPayWalletController controller;
  final ValueChanged<SPayRefundItem> onRefundTap;
  final VoidCallback onAddBankTap;
  final ValueChanged<BankDestinationModel> onVerifyBankTap;
  final int? selectedTab;
  final ValueChanged<int>? onTabChanged;

  @override
  State<SPayTabsSection> createState() => _SPayTabsSectionState();
}

class _SPayTabsSectionState extends State<SPayTabsSection> {
  int _internalSelectedTab = 0;

  int get _activeTab => widget.selectedTab ?? _internalSelectedTab;

  void _selectTab(int idx) {
    if (widget.onTabChanged != null) {
      widget.onTabChanged!(idx);
    } else {
      setState(() => _internalSelectedTab = idx);
    }
  }

  List<String> get _tabLabels => [
    'Riwayat Refund (${widget.controller.refunds.length})',
    'Riwayat Mutasi (${widget.controller.movements.length})',
    'Rekening Bank (${widget.controller.banks.length})',
    'Pencairan (${widget.controller.withdrawals.length})',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final labels = _tabLabels;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                InkWell(
                  onTap: () => _selectTab(i),
                  borderRadius: AppRadius.pillAll,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _activeTab == i
                          ? colors.primary
                          : colors.surfaceCard,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: _activeTab == i
                            ? colors.primary
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      style: textTheme.caption.copyWith(
                        color: _activeTab == i
                            ? ServioColorTokens.onPrimary
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                if (i < labels.length - 1) const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        switch (_activeTab) {
          0 => _RefundList(
              refunds: widget.controller.refunds,
              onTap: widget.onRefundTap,
            ),
          1 => SPayMovementTabView(movements: widget.controller.movements),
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
        message:
            'Pengembalian dana dari pembatalan atau garansi akan muncul di sini.',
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
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            if (item.caseId != null)
                              StatusBadge(
                                label: 'Kasus #${item.caseId}',
                                tone: StatusBadgeTone.info,
                                compact: true,
                              ),
                            StatusBadge(
                              label: item.status.labelId,
                              tone: RefundDetailSheet.resolveStatusTone(
                                item.status,
                              ),
                              compact: true,
                            ),
                          ],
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
                            color: item.isReversed
                                ? colors.error
                                : colors.success,
                            fontWeight: FontWeight.w700,
                            decoration: item.isReversed
                                ? TextDecoration.lineThrough
                                : null,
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
            message:
                'Tambahkan rekening bank tujuan untuk mencairkan saldo S-Pay.',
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
        message:
            'Pengajuan pencairan saldo ke rekening bank akan tercatat di sini.',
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
