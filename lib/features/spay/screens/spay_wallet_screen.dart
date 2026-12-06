import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../controllers/spay_wallet_controller.dart';
import '../models/spay_models.dart';
import '../widgets/add_bank_account_sheet.dart';
import '../widgets/refund_detail_sheet.dart';
import '../widgets/spay_balance_hero_card.dart';
import '../widgets/spay_tabs_section.dart';
import '../widgets/spay_withdraw_sheet.dart';

/// Full-focus refund-only S-Pay wallet screen (`/spay`, `CUST-21`).
class SPayWalletScreen extends StatefulWidget {
  const SPayWalletScreen({super.key, this.controller});

  final SPayWalletController? controller;

  @override
  State<SPayWalletScreen> createState() => _SPayWalletScreenState();
}

class _SPayWalletScreenState extends State<SPayWalletScreen> {
  SPayWalletController? _ownedController;
  bool _isBalanceHidden = false;

  SPayWalletController get _controller =>
      widget.controller ?? (_ownedController ??= SPayWalletController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _openRefundDetail(SPayRefundItem refund) {
    RefundDetailSheet.show(
      context,
      refund: refund,
      onOpenOrder: (orderId) {
        final target = orderId.startsWith('prd-')
            ? RouteNames.productOrderDetail(orderId)
            : RouteNames.orderDetail(orderId);
        Navigator.of(context).pushNamed(target);
      },
      onOpenWarranty: (_) {
        Navigator.of(context).pushNamed(RouteNames.warranties);
      },
    );
  }

  void _verifyBank(BankDestinationModel bank) {
    final verified = _controller.verifyBankAccount(bank.id);
    if (verified == null) return;
    FloatingToast.show(
      context,
      message: 'Rekening ${verified.bank.shortName} berhasil diverifikasi.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Dompet S-Pay Refund',
      subtitle: 'Khusus saldo pengembalian dana & pencairan bank',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SPayBalanceHeroCard(
                  availableBalance: _controller.availableBalance,
                  pendingRefundTotal: _controller.pendingRefundTotal,
                  withdrawalLocked: _controller.withdrawalLocked,
                  hasVerifiedBank: _controller.verifiedBanks.isNotEmpty,
                  isBalanceHidden: _isBalanceHidden,
                  onToggleHidden: () =>
                      setState(() => _isBalanceHidden = !_isBalanceHidden),
                  onWithdrawTap: () => SPayWithdrawSheet.show(
                    context,
                    controller: _controller,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SPayTabsSection(
                  controller: _controller,
                  onRefundTap: _openRefundDetail,
                  onAddBankTap: () => AddBankAccountSheet.show(
                    context,
                    controller: _controller,
                  ),
                  onVerifyBankTap: _verifyBank,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
