import 'package:flutter/material.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/cart_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../shared/layouts/customer_shell_scaffold.dart';
import '../../../shared/widgets/fly_to_cart_overlay.dart';
import '../../../shared/widgets/shopee_top_header.dart';
import '../../account/controllers/account_hub_controller.dart';
import '../../account/screens/customer_account_hub_tab.dart';
import '../../after_sales/controllers/after_sales_controller.dart';
import '../../ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import '../../ai_diagnosis/screens/ai_discovery_tab.dart';
import '../../chat/controllers/chat_controller.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/screens/products_catalog_screen.dart';
import '../../discovery/screens/services_catalog_screen.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../../notifications/controllers/customer_notification_controller.dart';
import '../../product_orders/controllers/product_order_controller.dart';
import '../../service_orders/controllers/service_order_controller.dart';
import '../../service_orders/models/order_hub_filters.dart';
import '../../service_orders/models/product_order_summary_model.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../spay/controllers/spay_wallet_controller.dart';
import 'customer_home_tab.dart';

/// Persistent 5-tab Customer shell integrating Super-Home, Location, Cart, and Theme Switcher.
class CustomerPhase1ShellScreen extends StatefulWidget {
  const CustomerPhase1ShellScreen({
    super.key,
    required this.session,
    this.themeController,
    this.locationController,
    this.cartController,
    this.aiController,
    this.serviceOrderController,
    this.productOrderController,
    this.spayWalletController,
    this.notificationController,
    this.chatController,
    this.afterSalesController,
    this.accountHubController,
    this.catalogController,
    this.initialTabIndex = 0,
    this.initialAiQuery,
  });

  final AppSessionController session;
  final ThemeController? themeController;
  final LocationController? locationController;
  final CartController? cartController;
  final AiDiagnosisController? aiController;
  final ServiceOrderController? serviceOrderController;
  final ProductOrderController? productOrderController;
  final SPayWalletController? spayWalletController;
  final CustomerNotificationController? notificationController;
  final ChatController? chatController;
  final AfterSalesController? afterSalesController;
  final AccountHubController? accountHubController;
  final DiscoveryCatalogController? catalogController;
  final int initialTabIndex;
  final String? initialAiQuery;

  @override
  State<CustomerPhase1ShellScreen> createState() =>
      _CustomerPhase1ShellScreenState();
}

class _CustomerPhase1ShellScreenState extends State<CustomerPhase1ShellScreen> {
  final GlobalKey _cartHeaderKey = GlobalKey();
  late int _currentIndex;
  String? _pendingAiQuery;
  ThemeController? _ownedThemeController;
  LocationController? _ownedLocationController;
  CartController? _ownedCartController;
  AiDiagnosisController? _ownedAiController;
  ServiceOrderController? _ownedServiceOrderController;
  SPayWalletController? _ownedSPayWalletController;
  CustomerNotificationController? _ownedNotificationController;
  ChatController? _ownedChatController;
  AfterSalesController? _ownedAfterSalesController;
  AccountHubController? _ownedAccountHubController;

  ThemeController get _themeController =>
      widget.themeController ?? (_ownedThemeController ??= ThemeController());

  LocationController get _locationController =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  CartController get _cartController =>
      widget.cartController ?? (_ownedCartController ??= CartController());

  AiDiagnosisController get _aiController =>
      widget.aiController ?? (_ownedAiController ??= AiDiagnosisController());

  ServiceOrderController get _serviceOrderController =>
      widget.serviceOrderController ??
      (_ownedServiceOrderController ??= ServiceOrderController());

  SPayWalletController get _spayWalletController =>
      widget.spayWalletController ??
      (_ownedSPayWalletController ??= SPayWalletController());

  CustomerNotificationController get _notificationController =>
      widget.notificationController ??
      (_ownedNotificationController ??= CustomerNotificationController());

  ChatController get _chatController =>
      widget.chatController ?? (_ownedChatController ??= ChatController());

  AfterSalesController get _afterSalesController =>
      widget.afterSalesController ??
      (_ownedAfterSalesController ??= AfterSalesController(
        spayWalletController: _spayWalletController,
      ));

  AccountHubController get _accountHubController =>
      widget.accountHubController ??
      (_ownedAccountHubController ??= AccountHubController());

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTabIndex.clamp(0, 4);
    _pendingAiQuery = widget.initialAiQuery;
  }

  @override
  void dispose() {
    _ownedThemeController?.dispose();
    _ownedLocationController?.dispose();
    _ownedCartController?.dispose();
    _ownedAiController?.dispose();
    _ownedServiceOrderController?.dispose();
    _ownedSPayWalletController?.dispose();
    _ownedNotificationController?.dispose();
    _ownedChatController?.dispose();
    _ownedAfterSalesController?.dispose();
    _ownedAccountHubController?.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    _cartController.clear();
    _serviceOrderController.resetForLogout();
    widget.productOrderController?.resetForLogout();
    _spayWalletController.resetForLogout();
    _notificationController.resetForLogout();
    _chatController.resetForLogout();
    _afterSalesController.resetForLogout();
    _accountHubController.resetForLogout();
    await widget.session.logout();
    if (!mounted) return;
    Navigator.of(
      context,
    ).pushNamedAndRemoveUntil(RouteNames.login, (_) => false);
  }

  void _navigateToHomeTab() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.popUntil((route) => route.isFirst);
      return;
    }
    setState(() {
      _pendingAiQuery = null;
      _currentIndex = 0;
    });
  }

  Future<void> _openLocationPicker() {
    return LocationPickerSheet.show(
      context,
      locationController: _locationController,
      isCustomer: !widget.session.isGuest,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.session,
        _locationController,
        _cartController,
        _serviceOrderController,
        _spayWalletController,
        _notificationController,
        _chatController,
        _afterSalesController,
        _accountHubController,
        if (widget.productOrderController != null)
          widget.productOrderController!,
      ]),
      builder: (context, _) {
        final isGuest = widget.session.isGuest;
        final activeLocation = _locationController.activeLocation;
        final productSummaries =
            widget.productOrderController?.orderSummaries ??
            _serviceOrderController.productOrders;
        final activeOrdersCount = isGuest
            ? 0
            : _serviceOrderController.orders
                      .where((o) => !o.subStatus.isTerminal)
                      .length +
                  productSummaries
                      .where(
                        (p) =>
                            p.status != ProductOrderStatus.selesai &&
                            p.status != ProductOrderStatus.batal &&
                            p.status != ProductOrderStatus.penilaian,
                      )
                      .length;

        final body = switch (_currentIndex) {
          0 => CustomerHomeTab(
            session: widget.session,
            locationController: _locationController,
            cartController: _cartController,
            serviceOrderController: _serviceOrderController,
            spayWalletController: _spayWalletController,
            accountHubController: _accountHubController,
            catalogController: widget.catalogController,
            afterSalesController: _afterSalesController,
            cartTargetKey: _cartHeaderKey,
            onOpenAiTab: () => setState(() => _currentIndex = 2),
            onOpenAiWithQuery: (query) => setState(() {
              _pendingAiQuery = query;
              _currentIndex = 2;
            }),
            onOpenOrdersTab: () =>
                Navigator.of(context).pushNamed(RouteNames.customerOrders),
            onActiveOrderTap: (order) {
              final targetRoute =
                  (order.trackingActive ||
                      order.subStatus == ServiceOrderSubStatus.workerOtw)
                  ? RouteNames.trackingService(order.id)
                  : order.mainStatus == ServiceOrderMainStatus.pendingPayment
                  ? RouteNames.servicePayment(order.id)
                  : RouteNames.orderDetail(order.id);
              Navigator.of(context).pushNamed(targetRoute);
            },
            onOpenLocationPicker: _openLocationPicker,
          ),
          1 => ServicesCatalogScreen(
            embeddedInShell: true,
            session: widget.session,
            locationController: _locationController,
            catalogController: widget.catalogController,
          ),
          2 => AiDiscoveryTab(
            session: widget.session,
            controller: _aiController,
            catalogController: widget.catalogController,
            initialQuery: _pendingAiQuery,
            onInitialQueryConsumed: () {
              if (mounted && _pendingAiQuery != null) {
                setState(() => _pendingAiQuery = null);
              }
            },
            onBackToHome: _navigateToHomeTab,
          ),
          3 => ProductsCatalogScreen(
            embeddedInShell: true,
            session: widget.session,
            locationController: _locationController,
            cartController: _cartController,
            catalogController: widget.catalogController,
            cartTargetKey: _cartHeaderKey,
          ),
          _ => CustomerAccountHubTab(
            session: widget.session,
            themeController: _themeController,
            accountController: _accountHubController,
            unreadNotifCount: isGuest ? 0 : _notificationController.unreadCount,
            cartCount: _cartController.totalItemCount,
            chatUnreadCount: isGuest ? 0 : _chatController.totalUnreadCount,
            onOpenOrdersTab: () =>
                Navigator.of(context).pushNamed(RouteNames.customerOrders),
            onProductOrdersTap: () => Navigator.of(
              context,
            ).pushNamed(RouteNames.customerOrdersWith(domain: 'product')),
            onServiceOrdersTap: () => Navigator.of(
              context,
            ).pushNamed(RouteNames.customerOrdersWith(domain: 'service')),
            productOrderCount: isGuest
                ? 0
                : productSummaries
                      .where(
                        (p) =>
                            p.status != ProductOrderStatus.selesai &&
                            p.status != ProductOrderStatus.batal,
                      )
                      .length,
            serviceOrderCount: isGuest
                ? 0
                : _serviceOrderController.orders
                      .where((o) => !o.subStatus.isTerminal)
                      .length,
            onLogin: () => Navigator.of(context).pushNamed(RouteNames.login),
            onRegister: () =>
                Navigator.of(context).pushNamed(RouteNames.register),
            onLogout: _logout,
            unpaidCount: isGuest
                ? 0
                : _serviceOrderController.orders
                          .where(ServiceOrderHubTab.belumBayar.matches)
                          .length +
                      productSummaries
                          .where(
                            (p) => p.status == ProductOrderStatus.belumBayar,
                          )
                          .length,
            processingCount: isGuest
                ? 0
                : productSummaries
                      .where((p) => p.status == ProductOrderStatus.diproses)
                      .length,
            activeDeliveryCount: isGuest
                ? 0
                : _serviceOrderController.orders
                          .where(ServiceOrderHubTab.berlangsung.matches)
                          .length +
                      productSummaries
                          .where((p) => p.status == ProductOrderStatus.dikirim)
                          .length,
            reviewCount: isGuest
                ? 0
                : _serviceOrderController.orders
                          .where(ServiceOrderHubTab.penilaian.matches)
                          .length +
                      productSummaries
                          .where((p) => p.status == ProductOrderStatus.penilaian)
                          .length,
            warrantyCount: isGuest
                ? 0
                : _afterSalesController.activeSubmissions.length,
          ),
        };

        final showTopHeader =
            _currentIndex == 0 || _currentIndex == 1 || _currentIndex == 3;

        return CustomerShellScaffold(
          currentIndex: _currentIndex,
          onTabTap: (index) {
            if (index == 0 && Navigator.of(context).canPop()) {
              _navigateToHomeTab();
              return;
            }
            setState(() {
              if (index != 2) {
                _pendingAiQuery = null;
              }
              _currentIndex = index;
            });
          },
          navItems: CustomerShellScaffold.defaultNavItems(
            activeOrdersCount: activeOrdersCount,
            unreadNotifCount: isGuest ? 0 : _notificationController.unreadCount,
            accountActionDot: isGuest,
          ),
          topHeader: showTopHeader
              ? ShopeeTopHeader(
                  showSearch: _currentIndex != 0,
                  locationLabel: activeLocation.label,
                  cartCount: _cartController.totalItemCount,
                  chatUnreadCount: isGuest
                      ? 0
                      : _chatController.totalUnreadCount,
                  cartIconKey: _cartHeaderKey,
                  cartBounceListenable: FlyToCartOverlay.cartBounceTick,
                  onSearchTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.search),
                  onAiCameraTap: () => setState(() => _currentIndex = 2),
                  onCartTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.cart),
                  onChatTap: () =>
                      Navigator.of(context).pushNamed(RouteNames.chat),
                  onLocationTap: _openLocationPicker,
                )
              : null,
          body: body,
        );
      },
    );
  }
}
