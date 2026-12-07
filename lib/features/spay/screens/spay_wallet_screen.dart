import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../product_orders/controllers/product_order_controller.dart';
import '../../service_orders/controllers/service_order_controller.dart';
import '../controllers/spay_wallet_controller.dart';
import '../models/spay_models.dart';
import '../widgets/add_bank_account_sheet.dart';
import '../widgets/refund_detail_sheet.dart';
import '../widgets/spay_balance_hero_card.dart';
import '../widgets/spay_tabs_section.dart';
import '../widgets/spay_withdraw_sheet.dart';

/// Full-focus refund-only S-Pay wallet screen (`/spay`, `CUST-21`).
class SPayWalletScreen extends StatefulWidget {
  const SPayWalletScreen({
    super.key,
    this.controller,
    this.productOrderController,
    this.serviceOrderController,
  });

  final SPayWalletController? controller;
  final ProductOrderController? productOrderController;
  final ServiceOrderController? serviceOrderController;

  @override
  State<SPayWalletScreen> createState() => _SPayWalletScreenState();
}

class _SPayWalletScreenState extends State<SPayWalletScreen> {
  SPayWalletController? _ownedController;
  bool _isBalanceHidden = false;
  int _selectedTab = 0;

  SPayWalletController get _controller =>
      widget.controller ?? (_ownedController ??= SPayWalletController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.refreshWalletRemote());
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  Future<void> _handleRefresh() async {
    if (_controller.hasRemoteSupport) {
      await _controller.refreshWalletRemote();
      if (!mounted) return;
      FloatingToast.show(
        context,
        message: _controller.syncError ?? 'Saldo & mutasi S-Pay diperbarui.',
        type: _controller.syncError == null ? ToastType.success : ToastType.error,
      );
      return;
    }
    _controller.refreshWallet();
    FloatingToast.show(
      context,
      message: 'Saldo & mutasi S-Pay berhasil diperbarui.',
      type: ToastType.success,
    );
  }

  void _openWithdrawSheet() {
    SPayWithdrawSheet.show(context, controller: _controller);
  }

  void _openRefundDetail(SPayRefundItem refund) {
    RefundDetailSheet.show(
      context,
      refund: refund,
      canWithdraw:
          _controller.availableBalance >=
          SPayWalletController.minWithdrawalAmount,
      onOpenOrder: (orderId) {
        if (orderId.isEmpty) {
          Navigator.of(context).pushNamed(RouteNames.customerOrders);
          return;
        }
        final isKnownProduct =
            widget.productOrderController?.findOrderById(orderId) != null;
        final isKnownService =
            widget.serviceOrderController?.findOrderById(orderId) != null;
        final isProduct = isKnownProduct ||
            (!isKnownService &&
                (refund.source == SPayRefundSource.orderCancellation ||
                    orderId.startsWith('prd-')));
        final target = isProduct
            ? RouteNames.productOrderDetail(orderId)
            : RouteNames.orderDetail(orderId);
        Navigator.of(context).pushNamed(target);
      },
      onOpenWarranty: (claimId) {
        if (claimId.isNotEmpty) {
          Navigator.of(context).pushNamed(RouteNames.warrantyDetail(claimId));
        } else {
          Navigator.of(context).pushNamed(RouteNames.warranties);
        }
      },
      onOpenMovements: () => setState(() => _selectedTab = 1),
      onOpenWithdraw: _openWithdrawSheet,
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
      actions: [
        IconButton(
          onPressed: _handleRefresh,
          tooltip: 'Refresh',
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: const Icon(PhosphorIconsRegular.arrowsClockwise),
        ),
      ],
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
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _handleRefresh,
                    icon: const Icon(
                      PhosphorIconsRegular.arrowsClockwise,
                      size: 16,
                    ),
                    label: const Text('Refresh'),
                  ),
                ),
                SPayBalanceHeroCard(
                  availableBalance: _controller.availableBalance,
                  pendingRefundTotal: _controller.pendingRefundTotal,
                  withdrawalLocked: _controller.withdrawalLocked,
                  hasVerifiedBank: _controller.verifiedBanks.isNotEmpty,
                  isBalanceHidden: _isBalanceHidden,
                  onToggleHidden: () =>
                      setState(() => _isBalanceHidden = !_isBalanceHidden),
                  onWithdrawTap: _openWithdrawSheet,
                ),
                const SizedBox(height: AppSpacing.lg),
                SPayTabsSection(
                  controller: _controller,
                  selectedTab: _selectedTab,
                  onTabChanged: (idx) => setState(() => _selectedTab = idx),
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
