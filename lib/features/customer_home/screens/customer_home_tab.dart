import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../account/controllers/account_hub_controller.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../after_sales/models/after_sales_models.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/widgets/service_detail_sections.dart';
import '../../service_orders/controllers/service_order_controller.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';
import '../../spay/controllers/spay_wallet_controller.dart';
import '../widgets/active_order_banner.dart';
import '../widgets/home_domain_chips.dart';
import '../widgets/home_popular_services_carousel.dart';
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
    this.catalogController,
    this.afterSalesController,
    this.onActiveOrderTap,
    this.isFeedLoading = false,
    this.cartTargetKey,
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
  final DiscoveryCatalogController? catalogController;
  final AfterSalesController? afterSalesController;
  final ValueChanged<ServiceOrderModel>? onActiveOrderTap;
  final bool isFeedLoading;
  final GlobalKey? cartTargetKey;

  @override
  State<CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<CustomerHomeTab> {
  final GlobalKey _catalogSectionKey = GlobalKey();
  bool _isRefreshing = false;

  Future<void> _handleRefresh() async {
    setState(() => _isRefreshing = true);
    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      final loc = widget.locationController.activeLocation;
      await catalog.refreshCatalog(
        lat: loc.latitude,
        lng: loc.longitude,
        cityCode: loc.cityCode,
      );
    } else {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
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
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.session,
        if (widget.catalogController != null) widget.catalogController!,
      ]),
      builder: (context, _) {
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
              onPopularQueryTap: (q) =>
                  _pushNamed(RouteNames.searchWith(query: q)),
              onActivateGpsTap: () {
                widget.locationController.detectMockGps();
                FloatingToast.show(
                  context,
                  message: 'Lokasi GPS Jakarta Selatan diaktifkan.',
                  type: ToastType.info,
                );
              },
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
                      widget.spayWalletController?.availableBalance ?? 0,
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
                spayBalance:
                    widget.spayWalletController?.availableBalance ?? 0,
                loyaltyPoints:
                    widget.accountHubController?.loyaltyWallet.coins ?? 4250,
                onSpayTap: () => _pushNamed(RouteNames.spay),
                onLoyaltyTap: () => _pushNamed(RouteNames.loyalty),
                onWarrantiesTap: () => _pushNamed(RouteNames.warranties),
              ),
            const SizedBox(height: AppSpacing.md),
            _HomeWarrantyAndAssetsStrip(
              afterSalesController: widget.afterSalesController,
              onOpenWarranties: () => _pushNamed(RouteNames.warranties),
              onOpenMyAssets: () => _pushNamed(RouteNames.maintenance),
            ),
            const SizedBox(height: AppSpacing.md),
            _buildLiveOrderBanner(),
          ],
          const SizedBox(height: AppSpacing.md),
          HomeDomainChips(
            catalogController: widget.catalogController,
            onDomainTap: (domain) =>
                _pushNamed(RouteNames.searchWith(category: domain.id)),
            onProductsTap: () => _pushNamed(RouteNames.products),
            onAllCategoriesTap: () => _pushNamed(RouteNames.categories),
          ),
          const SizedBox(height: AppSpacing.lg),
          ListenableBuilder(
            listenable:
                widget.catalogController ?? const AlwaysStoppedAnimation(0),
            builder: (context, _) => HomePopularServicesCarousel(
              services: widget.catalogController?.services ?? const [],
              isLoading: widget.catalogController?.isLoading ?? false,
              onServiceTap: (service) =>
                  _pushNamed(RouteNames.serviceDetail(service.id)),
              onViewAllTap: () => _pushNamed(RouteNames.services),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            key: _catalogSectionKey,
            child: HomeCatalogFeed(
              locationController: widget.locationController,
              cartController: widget.cartController,
              catalogController: widget.catalogController,
              isLoading: widget.isFeedLoading ||
                  _isRefreshing ||
                  (widget.catalogController?.isLoading ?? false),
              cartTargetKey: widget.cartTargetKey,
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
      },
    );
  }
}

class _HomeWarrantyAndAssetsStrip extends StatelessWidget {
  const _HomeWarrantyAndAssetsStrip({
    this.afterSalesController,
    required this.onOpenWarranties,
    required this.onOpenMyAssets,
  });

  final AfterSalesController? afterSalesController;
  final VoidCallback onOpenWarranties;
  final VoidCallback onOpenMyAssets;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final source =
        afterSalesController?.allWarranties ?? const <WarrantyCardModel>[];
    final activeList = source
        .where((WarrantyCardModel w) => w.isActive && !w.needsActivation)
        .toList(growable: false);
    final lead = activeList.isNotEmpty ? activeList.first : null;

    return Row(
      children: [
        Expanded(
          child: GlassContainer(
            key: const ValueKey('home_active_warranty_card'),
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.cardAll,
              child: InkWell(
                onTap: onOpenWarranties,
                borderRadius: AppRadius.cardAll,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsFill.shieldCheck,
                            size: 16,
                            color: colors.success,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Garansi Aktif',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        lead != null
                            ? '${activeList.length} Aktif · Sisa ${lead.remainingDays} Hari'
                            : 'Belum Ada Garansi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabularStyle(
                          textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: GlassContainer(
            key: const ValueKey('home_my_assets_tile'),
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            child: Material(
              type: MaterialType.transparency,
              borderRadius: AppRadius.cardAll,
              child: InkWell(
                onTap: onOpenMyAssets,
                borderRadius: AppRadius.cardAll,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsFill.houseLine,
                            size: 16,
                            color: colors.primaryBright,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              'Aset Rumah Saya',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const StatusBadge(
                        label: 'Jadwal Perawatan >',
                        tone: StatusBadgeTone.primary,
                        compact: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
