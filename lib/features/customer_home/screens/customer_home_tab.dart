import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../account/controllers/account_hub_controller.dart';
import '../../discovery/widgets/service_detail_sections.dart';
import '../../service_orders/controllers/service_order_controller.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';
import '../../spay/controllers/spay_wallet_controller.dart';
import '../widgets/active_order_banner.dart';
import '../widgets/ai_promo_sandbox_card.dart';
import '../widgets/big_category_grid.dart';
import '../widgets/guest_home_hero_card.dart';
import '../widgets/home_catalog_feed.dart';
import '../widgets/home_wallet_loyalty_strip.dart';

/// Complete Super-Home Tab 0 combining Gojek 2x4 Big Categories and Shopee catalog feed (`CUST-01`).
class CustomerHomeTab extends StatefulWidget {
  const CustomerHomeTab({
    super.key,
    required this.session,
    required this.locationController,
    required this.cartController,
    required this.onOpenAiTab,
    this.onOpenAiWithQuery,
    required this.onOpenOrdersTab,
    required this.onOpenLocationPicker,
    this.serviceOrderController,
    this.spayWalletController,
    this.accountHubController,
    this.onActiveOrderTap,
    this.isFeedLoading = false,
  });

  final AppSessionController session;
  final LocationController locationController;
  final CartController cartController;
  final VoidCallback onOpenAiTab;
  final ValueChanged<String?>? onOpenAiWithQuery;
  final VoidCallback onOpenOrdersTab;
  final VoidCallback onOpenLocationPicker;
  final ServiceOrderController? serviceOrderController;
  final SPayWalletController? spayWalletController;
  final AccountHubController? accountHubController;
  final ValueChanged<ServiceOrderModel>? onActiveOrderTap;
  final bool isFeedLoading;

  @override
  State<CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<CustomerHomeTab> {
  final GlobalKey _catalogSectionKey = GlobalKey();
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  void _scrollToCatalog() {
    final targetContext = _catalogSectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _pushNamed(String routeName, {Object? arguments}) {
    Navigator.of(context).pushNamed(routeName, arguments: arguments);
  }

  Widget _buildLiveOrderBanner() {
    final controller = widget.serviceOrderController;
    if (controller == null) {
      return ActiveOrderBanner(onTap: widget.onOpenOrdersTab);
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final activeOrder = _resolvePrimaryActiveOrder(controller.orders);
        if (activeOrder == null) {
          return const SizedBox.shrink();
        }
        return ActiveOrderBanner.fromOrder(
          activeOrder,
          onTap: () {
            if (widget.onActiveOrderTap != null) {
              widget.onActiveOrderTap!(activeOrder);
            } else {
              widget.onOpenOrdersTab();
            }
          },
        );
      },
    );
  }

  static ServiceOrderModel? _resolvePrimaryActiveOrder(
    List<ServiceOrderModel> orders,
  ) {
    ServiceOrderModel? best;
    var bestPriority = 999;

    for (final order in orders) {
      if (order.subStatus.isTerminal) continue;
      final priority = switch (order.mainStatus) {
        ServiceOrderMainStatus.inProgress =>
          (order.subStatus == ServiceOrderSubStatus.workerOtw ||
                  order.trackingActive)
              ? 0
              : (order.subStatus ==
                        ServiceOrderSubStatus.waitingCustomerConsent ||
                    order.subStatus ==
                        ServiceOrderSubStatus.awaitingCustomerConfirmation)
              ? 1
              : 2,
        ServiceOrderMainStatus.pendingPayment => 3,
        ServiceOrderMainStatus.scheduled => 4,
        ServiceOrderMainStatus.completed ||
        ServiceOrderMainStatus.cancelled => 999,
      };
      if (priority < bestPriority) {
        best = order;
        bestPriority = priority;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final isGuest = widget.session.isGuest;
    final user = widget.session.currentUser;

    return RefreshIndicator(
      onRefresh: _handleRefresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.bottomNavClearance(context),
        ),
        children: [
          if (isGuest)
            GuestHomeHeroCard(
              onLoginTap: () => _pushNamed(RouteNames.login),
              onRegisterTap: () => _pushNamed(RouteNames.register),
              onExploreCatalogTap: _scrollToCatalog,
              onTryAiTap: widget.onOpenAiTab,
            )
          else ...[
            if (widget.spayWalletController != null ||
                widget.accountHubController != null)
              ListenableBuilder(
                listenable: Listenable.merge([
                  if (widget.spayWalletController != null)
                    widget.spayWalletController!,
                  if (widget.accountHubController != null)
                    widget.accountHubController!,
                ]),
                builder: (context, _) => HomeWalletLoyaltyStrip(
                  user: user,
                  spayBalance:
                      widget.spayWalletController?.availableBalance ?? 125000,
                  loyaltyPoints:
                      widget.accountHubController?.loyaltyWallet.coins ?? 4250,
                  onSpayTap: () => _pushNamed(RouteNames.spay),
                  onLoyaltyTap: () => _pushNamed(RouteNames.loyalty),
                  onWarrantiesTap: () => _pushNamed(RouteNames.warranties),
                ),
              )
            else
              HomeWalletLoyaltyStrip(
                user: user,
                onSpayTap: () => _pushNamed(RouteNames.spay),
                onLoyaltyTap: () => _pushNamed(RouteNames.loyalty),
                onWarrantiesTap: () => _pushNamed(RouteNames.warranties),
              ),
            const SizedBox(height: AppSpacing.md),
            _buildLiveOrderBanner(),
          ],
          const SizedBox(height: AppSpacing.lg),
          BigCategoryGrid(
            onDomainTap: (domain) =>
                _pushNamed(RouteNames.searchWith(category: domain.id)),
            onProductsTap: () => _pushNamed(RouteNames.products),
            onAllCategoriesTap: () => _pushNamed(RouteNames.categories),
          ),
          const SizedBox(height: AppSpacing.lg),
          AiPromoSandboxCard(
            onOpenFullAi: (query) {
              if (widget.onOpenAiWithQuery != null) {
                widget.onOpenAiWithQuery!(query);
              } else {
                widget.onOpenAiTab();
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            key: _catalogSectionKey,
            child: HomeCatalogFeed(
              locationController: widget.locationController,
              cartController: widget.cartController,
              isLoading: widget.isFeedLoading || _isRefreshing,
              onServiceTap: (service) =>
                  _pushNamed(RouteNames.serviceDetail(service.id)),
              onProductTap: (product) =>
                  _pushNamed(RouteNames.productDetail(product.id)),
              onProviderTap: (provider) =>
                  _pushNamed(RouteNames.providerStorefront(provider.id)),
              onProviderBookTap: (provider) {
                if (!widget.session.isAuthenticated || widget.session.isGuest) {
                  showGuestBookingGateSheet(
                    context,
                    subtitle: 'Teknisi: ${provider.name}',
                  );
                  return;
                }
                _pushNamed(RouteNames.bookingsNewWith(providerId: provider.id));
              },
              onMerchantTap: (merchantId) =>
                  _pushNamed(RouteNames.merchantStorefront(merchantId)),
              onViewAllTap: (tab) => switch (tab) {
                HomeFeedTab.services => _pushNamed(RouteNames.services),
                HomeFeedTab.products => _pushNamed(RouteNames.products),
                HomeFeedTab.providers =>
                  _pushNamed(RouteNames.searchWith(category: 'providers')),
              },
              onChangeLocationTap: widget.onOpenLocationPicker,
            ),
          ),
        ],
      ),
    );
  }
}
