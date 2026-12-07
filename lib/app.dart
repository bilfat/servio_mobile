import 'dart:async';

import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'core/network/token_storage.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'core/state/app_session_controller.dart';
import 'core/state/cart_controller.dart';
import 'core/state/location_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
import 'features/auth/services/auth_api_service.dart';
import 'features/location/services/address_api_service.dart';
import 'data/mock/mock_providers_merchants.dart';
import 'data/mock/mock_services.dart';
import 'features/account/controllers/account_hub_controller.dart';
import 'features/account/screens/contact_us_screen.dart';
import 'features/account/screens/customer_settings_screen.dart';
import 'features/account/screens/faq_screen.dart';
import 'features/account/screens/favorites_screen.dart';
import 'features/account/screens/how_it_works_screen.dart';
import 'features/account/screens/loyalty_wallet_screen.dart';
import 'features/account/screens/maintenance_detail_screen.dart';
import 'features/account/screens/maintenance_list_screen.dart';
import 'features/account/screens/profile_detail_screen.dart';
import 'features/account/screens/recommendations_screen.dart';
import 'features/account/screens/security_screen.dart';
import 'features/account/screens/service_logbook_screen.dart';
import 'features/account/screens/support_hub_screen.dart';
import 'features/after_sales/controllers/after_sales_controller.dart';
import 'features/after_sales/screens/complaint_mediation_screen.dart';
import 'features/after_sales/screens/order_review_screen.dart';
import 'features/after_sales/screens/return_detail_screen.dart';
import 'features/after_sales/screens/return_eligibility_screen.dart';
import 'features/after_sales/screens/warranties_hub_screen.dart';
import 'features/after_sales/screens/warranty_detail_screen.dart';
import 'features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_customer_screen.dart';
import 'features/auth/screens/reset_password_screen.dart';
import 'features/auth/screens/worker_invitation_screen.dart';
import 'features/auth/screens/worker_quick_activate_screen.dart';
import 'features/bookings/screens/booking_wizard_screen.dart';
import 'features/bookings/screens/bookings_list_screen.dart';
import 'features/cart/screens/cart_screen.dart';
import 'features/chat/controllers/chat_controller.dart';
import 'features/chat/screens/chat_inbox_screen.dart';
import 'features/chat/screens/chat_room_screen.dart';
import 'features/checkout/screens/product_checkout_screen.dart';
import 'features/checkout/screens/product_payment_screen.dart';
import 'features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'features/discovery/screens/categories_screen.dart';
import 'features/discovery/screens/category_detail_screen.dart';
import 'features/discovery/screens/merchant_storefront_screen.dart';
import 'features/discovery/screens/product_detail_screen.dart';
import 'features/discovery/screens/products_catalog_screen.dart';
import 'features/discovery/screens/provider_storefront_screen.dart';
import 'features/discovery/screens/service_detail_screen.dart';
import 'features/discovery/screens/services_catalog_screen.dart';
import 'features/discovery/screens/unified_search_screen.dart';
import 'features/notifications/controllers/customer_notification_controller.dart';
import 'features/notifications/screens/customer_notifications_screen.dart';
import 'features/onboarding/screens/onboarding_screen.dart';
import 'features/product_orders/controllers/product_order_controller.dart';
import 'features/product_orders/screens/product_order_detail_screen.dart';
import 'features/product_orders/screens/shipment_tracking_screen.dart';
import 'features/service_orders/controllers/service_order_controller.dart';
import 'features/service_orders/models/order_hub_filters.dart';
import 'features/service_orders/screens/live_service_tracking_screen.dart';
import 'features/service_orders/screens/orders_hub_tab.dart';
import 'features/service_orders/screens/proof_review_screen.dart';
import 'features/service_orders/screens/quotation_review_screen.dart';
import 'features/service_orders/screens/service_completion_screen.dart';
import 'features/service_orders/screens/service_order_detail_screen.dart';
import 'features/service_orders/screens/service_payment_screen.dart';
import 'features/spay/controllers/spay_wallet_controller.dart';
import 'features/spay/screens/spay_wallet_screen.dart';
import 'features/splash/screens/splash_screen.dart';
import 'features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
import 'features/worker_portal/controllers/worker_notification_controller.dart';
import 'features/worker_portal/controllers/worker_portal_controller.dart';
import 'features/worker_portal/models/worker_portal_enums.dart';
import 'features/worker_portal/screens/worker_guide_screen.dart';
import 'features/worker_portal/screens/worker_job_detail_screen.dart';
import 'features/worker_portal/screens/worker_materials_screen.dart';
import 'features/worker_portal/screens/worker_notifications_screen.dart';
import 'features/worker_portal/screens/worker_proof_readings_screen.dart';

/// Root application widget wiring [ThemeController], [AppSessionController], and [AppRouter].
class ServioApp extends StatefulWidget {
  const ServioApp({
    super.key,
    this.themeController,
    this.sessionController,
  });

  final ThemeController? themeController;
  final AppSessionController? sessionController;

  @override
  State<ServioApp> createState() => _ServioAppState();
}

class _ServioAppState extends State<ServioApp> {
  late final ThemeController _themeController;
  late final AppSessionController _sessionController;
  late final LocationController _locationController;
  late final CartController _cartController;
  late final AiDiagnosisController _aiController;
  late final ServiceOrderController _serviceOrderController;
  late final SPayWalletController _spayWalletController;
  late final ProductOrderController _productOrderController;
  late final CustomerNotificationController _notificationController;
  late final ChatController _chatController;
  late final AfterSalesController _afterSalesController;
  late final AccountHubController _accountHubController;
  late final WorkerPortalController _workerPortalController;
  late final WorkerNotificationController _workerNotifController;
  late final ChatController _workerChatController;
  late final AppRouter _router;
  late final TokenStorage _tokenStorage;
  late final ApiClient _apiClient;
  late final bool _ownsThemeController;
  late final bool _ownsSessionController;
  bool _hasLiveSession = false;
  bool _wasAuthenticated = false;
  String? _syncedUserId;

  @override
  void initState() {
    super.initState();
    _tokenStorage = TokenStorage();
    _apiClient = ApiClient(
      tokenStorage: _tokenStorage,
      onUnauthorized: () => _sessionController.handleUnauthorized(),
    );
    _ownsThemeController = widget.themeController == null;
    _ownsSessionController = widget.sessionController == null;
    _themeController = widget.themeController ?? ThemeController();
    _sessionController = widget.sessionController ?? _createDefaultSession();
    _wasAuthenticated = _sessionController.isAuthenticated;
    _locationController = LocationController(
      addressService: AddressApiService(
        client: _apiClient,
        tokenStorage: _tokenStorage,
      ),
      canUseRemote: () => _hasLiveSession,
    );
    _cartController = CartController();
    _aiController = AiDiagnosisController();
    _serviceOrderController = ServiceOrderController();
    _spayWalletController = SPayWalletController();
    _afterSalesController = AfterSalesController(
      spayWalletController: _spayWalletController,
    );
    _productOrderController = ProductOrderController(
      spayWalletController: _spayWalletController,
      afterSalesController: _afterSalesController,
    );
    _notificationController = CustomerNotificationController();
    _chatController = ChatController();
    _accountHubController = AccountHubController(
      authService: _sessionController.authService,
      canUseRemote: () => _hasLiveSession,
    );
    _workerPortalController = WorkerPortalController();
    _workerNotifController = WorkerNotificationController();
    _workerChatController = ChatController.forWorker();

    _sessionController.addListener(_onSessionChanged);
    if (_sessionController.isAuthenticated) {
      unawaited(_refreshLiveSessionSync());
    }

    if (_ownsThemeController) {
      _themeController.load();
    }

    _router = AppRouter(
      sessionController: _sessionController,
      themeController: _themeController,
      builders: ServioRouteBuilders(
        splash: (_, _) => SplashScreen(session: _sessionController),
        onboarding: (_, _) => OnboardingScreen(session: _sessionController),
        login: (_, args) => LoginScreen(
          session: _sessionController,
          returnUrl: args.queryParameters['returnUrl'],
        ),
        register: (_, _) =>
            RegisterCustomerScreen(session: _sessionController),
        forgotPassword: (_, _) =>
            ForgotPasswordScreen(session: _sessionController),
        workerInvitation: (_, args) => WorkerInvitationScreen(
          session: _sessionController,
          initialToken:
              args.queryParameters['token'] ??
              (args.extra is String ? args.extra as String : null),
        ),
        workerActivate: (_, args) => WorkerQuickActivateScreen(
          session: _sessionController,
          initialToken:
              args.queryParameters['token'] ??
              (args.extra is String ? args.extra as String : null),
        ),
        customerHome: (_, _) => _buildCustomerShell(tabIndex: 0),
        workerDashboard: (_, _) => _buildWorkerShell(tabIndex: 0),
        extraBuilders: {
          RouteNames.loginAlias: (_, args) => LoginScreen(
            session: _sessionController,
            returnUrl: args.queryParameters['returnUrl'],
          ),
          RouteNames.registerAlias: (_, _) =>
              RegisterCustomerScreen(session: _sessionController),
          RouteNames.resetPassword: (_, args) => ResetPasswordScreen(
            session: _sessionController,
            token: args.queryParameters['token'],
            email: args.queryParameters['email'],
          ),
          RouteNames.smartDiscovery: (_, args) => _buildCustomerShell(
            tabIndex: 2,
            initialAiQuery:
                args.queryParameters['q'] ??
                (args.extra is String ? args.extra as String : null),
          ),
          RouteNames.customerOrders: (_, args) => OrdersHubTab(
            showScaffoldAppBar: true,
            session: _sessionController,
            serviceOrderController: _serviceOrderController,
            productOrderController: _productOrderController,
            initialDomain: args.queryParameters['domain'] == 'product'
                ? OrderHubDomain.product
                : OrderHubDomain.service,
          ),
          RouteNames.notifications: (_, _) => CustomerNotificationsScreen(
            showScaffoldAppBar: true,
            session: _sessionController,
            controller: _notificationController,
          ),
          RouteNames.customerAccount: (_, _) => _buildCustomerShell(tabIndex: 4),
          RouteNames.customerSettings: (ctx, _) => CustomerSettingsScreen(
            session: _sessionController,
            themeController: _themeController,
            onLogout: () => _handleCustomerLogout(ctx),
          ),
          RouteNames.workerJobs: (_, args) => _buildWorkerShell(
            tabIndex: 1,
            initialJobsTab: WorkerJobTab.fromQueryParam(
              args.queryParameters['tab'],
            ),
          ),
          RouteNames.workerChat: (_, args) => _buildWorkerShell(
            tabIndex: 2,
            chatParams: args.queryParameters,
          ),
          RouteNames.workerProfile: (_, _) => _buildWorkerShell(tabIndex: 4),
          RouteNames.workerGuide: (_, _) => const WorkerGuideScreen(),
          RouteNames.workerNotifications: (_, _) => WorkerNotificationsScreen(
            controller: _workerNotifController,
          ),
          RouteNames.categories: (_, args) => CategoriesScreen(
            initialDomainId: args.queryParameters['domain'],
          ),
          RouteNames.services: (_, _) => ServicesCatalogScreen(
            session: _sessionController,
            locationController: _locationController,
          ),
          RouteNames.products: (_, args) => ProductsCatalogScreen(
            session: _sessionController,
            locationController: _locationController,
            cartController: _cartController,
            initialMerchantId: args.queryParameters['merchantId'],
          ),
          RouteNames.search: (_, args) => UnifiedSearchScreen(
            initialQuery: args.queryParameters['q'],
            initialCategory: args.queryParameters['category'],
            session: _sessionController,
            locationController: _locationController,
            cartController: _cartController,
          ),
          RouteNames.bookings: (_, _) => BookingsListScreen(
            serviceOrderController: _serviceOrderController,
          ),
          RouteNames.bookingsNew: (_, args) => _buildBookingWizard(args),
          RouteNames.cart: (_, _) => CartScreen(
            cartController: _cartController,
            session: _sessionController,
          ),
          RouteNames.checkoutProducts: (_, args) => ProductCheckoutScreen(
            cartController: _cartController,
            locationController: _locationController,
            session: _sessionController,
            productOrderController: _productOrderController,
            selectedItemKeys: args.queryParameters['items'],
          ),
          RouteNames.spay: (_, _) => SPayWalletScreen(
            controller: _spayWalletController,
          ),
          RouteNames.chat: (_, args) => ChatInboxScreen(
            controller: _chatController,
            initialQueryParams: args.queryParameters,
          ),
          RouteNames.warranties: (_, args) {
            final initialTab = switch (args.queryParameters['tab']) {
              'submissions' => 1,
              'refund' => 2,
              'history' => 3,
              _ => 0,
            };
            return WarrantiesHubScreen(
              controller: _afterSalesController,
              initialTab: initialTab,
            );
          },
          RouteNames.returns: (_, _) => WarrantiesHubScreen(
            controller: _afterSalesController,
            initialTab: 2,
          ),
          RouteNames.returnsNew: (_, args) => ReturnEligibilityScreen(
            controller: _afterSalesController,
            initialOrderId: args.queryParameters['orderId'] ?? 'prd-ord-204',
          ),
          RouteNames.loyalty: (_, _) => LoyaltyWalletScreen(
            controller: _accountHubController,
          ),
          RouteNames.maintenance: (_, _) => MaintenanceListScreen(
            controller: _accountHubController,
          ),
          RouteNames.history: (_, _) => ServiceLogbookScreen(
            controller: _accountHubController,
          ),
          RouteNames.favorites: (_, _) => FavoritesScreen(
            controller: _accountHubController,
          ),
          RouteNames.recommendations: (_, _) => RecommendationsScreen(
            controller: _accountHubController,
          ),
          RouteNames.customerProfile: (_, _) => ProfileDetailScreen(
            session: _sessionController,
            locationController: _locationController,
          ),
          RouteNames.profileAddresses: (_, _) => ProfileDetailScreen(
            session: _sessionController,
            locationController: _locationController,
          ),
          RouteNames.security: (ctx, _) => SecurityScreen(
            session: _sessionController,
            accountController: _accountHubController,
            onLoggedOutAll: () =>
                _handleCustomerLogout(ctx, skipRemoteLogout: true),
          ),
          RouteNames.support: (_, _) => const SupportHubScreen(),
          RouteNames.howItWorks: (_, _) => const HowItWorksScreen(),
          RouteNames.faq: (_, _) => const FaqScreen(),
          RouteNames.contact: (_, _) => ContactUsScreen(
            controller: _accountHubController,
          ),
        },
        patternBuilders: [
          ServioPatternRoute(
            pattern: '/worker/jobs/:jobId/materials',
            builder: (_, args) => WorkerMaterialsScreen(
              jobId: args.pathParameters['jobId'] ?? '',
              controller: _workerPortalController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/worker/jobs/:jobId/proof',
            builder: (_, args) => WorkerProofReadingsScreen(
              jobId: args.pathParameters['jobId'] ?? '',
              controller: _workerPortalController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/worker/jobs/:jobId',
            builder: (_, args) => WorkerJobDetailScreen(
              jobId: args.pathParameters['jobId'] ?? '',
              controller: _workerPortalController,
              chatController: _workerChatController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/chat/:id',
            builder: (_, args) => ChatRoomScreen(
              conversationId: args.pathParameters['id'] ?? '',
              controller: _chatController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/warranties/:id',
            builder: (_, args) => WarrantyDetailScreen(
              warrantyId: args.pathParameters['id'] ?? '',
              controller: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/returns/:id',
            builder: (_, args) => ReturnDetailScreen(
              returnId: args.pathParameters['id'] ?? '',
              controller: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/complaints/:id',
            builder: (_, args) => ComplaintMediationScreen(
              caseId: args.pathParameters['id'] ?? '',
              controller: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/reviews/:id',
            builder: (_, args) => OrderReviewScreen(
              orderId: args.pathParameters['id'] ?? '',
              controller: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/maintenance/:id',
            builder: (_, args) => MaintenanceDetailScreen(
              planId: args.pathParameters['id'] ?? '',
              controller: _accountHubController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/payments/products/:paymentId',
            builder: (_, args) => ProductPaymentScreen(
              paymentId: args.pathParameters['paymentId'] ?? '',
              productOrderController: _productOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/orders/products/:orderId',
            builder: (_, args) => ProductOrderDetailScreen(
              orderId: args.pathParameters['orderId'] ?? '',
              productOrderController: _productOrderController,
              afterSalesController: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/tracking/shipment/:shipmentId',
            builder: (_, args) => ShipmentTrackingScreen(
              shipmentId: args.pathParameters['shipmentId'] ?? '',
              productOrderController: _productOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/bookings/:id',
            builder: (_, args) => ServiceOrderDetailScreen(
              orderId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
              afterSalesController: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/orders/:id',
            builder: (_, args) => ServiceOrderDetailScreen(
              orderId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
              afterSalesController: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/tracking/service/:id',
            builder: (_, args) => LiveServiceTrackingScreen(
              orderId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/quotations/:id',
            builder: (_, args) => QuotationReviewScreen(
              quotationId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/proof/:id',
            builder: (_, args) => ProofReviewScreen(
              orderId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/completion/:id',
            builder: (_, args) => ServiceCompletionScreen(
              orderId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
              afterSalesController: _afterSalesController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/payments/:id',
            builder: (_, args) => ServicePaymentScreen(
              paymentId: args.pathParameters['id'] ?? '',
              serviceOrderController: _serviceOrderController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/categories/:id',
            builder: (_, args) => CategoryDetailScreen(
              categoryId: args.pathParameters['id'] ?? '',
              initialSubcategoryId:
                  args.queryParameters['subcategory'] ??
                  args.queryParameters['sub'],
              locationController: _locationController,
              cartController: _cartController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/services/:id',
            builder: (_, args) => ServiceDetailScreen(
              serviceId: args.pathParameters['id'] ?? '',
              initialCityCode: args.queryParameters['city'],
              session: _sessionController,
              locationController: _locationController,
              cartController: _cartController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/products/:id',
            builder: (_, args) => ProductDetailScreen(
              productId: args.pathParameters['id'] ?? '',
              session: _sessionController,
              locationController: _locationController,
              cartController: _cartController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/providers/:id/storefront',
            builder: (_, args) => ProviderStorefrontScreen(
              providerId: args.pathParameters['id'] ?? '',
              session: _sessionController,
              locationController: _locationController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/providers/:id',
            builder: (_, args) => ProviderStorefrontScreen(
              providerId: args.pathParameters['id'] ?? '',
              session: _sessionController,
              locationController: _locationController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/merchants/:id/storefront',
            builder: (_, args) => MerchantStorefrontScreen(
              merchantId: args.pathParameters['id'] ?? '',
              session: _sessionController,
              locationController: _locationController,
              cartController: _cartController,
            ),
          ),
          ServioPatternRoute(
            pattern: '/merchants/:id',
            builder: (_, args) => MerchantStorefrontScreen(
              merchantId: args.pathParameters['id'] ?? '',
              session: _sessionController,
              locationController: _locationController,
              cartController: _cartController,
            ),
          ),
        ],
      ),
    );
  }

  AppSessionController _createDefaultSession() {
    return AppSessionController(
      authService: AuthApiService(
        client: _apiClient,
        tokenStorage: _tokenStorage,
      ),
      tokenStorage: _tokenStorage,
      enableLocalDemoFallback: true,
    );
  }

  void _onSessionChanged() {
    if (!_sessionController.isAuthenticated) {
      if (_wasAuthenticated) {
        _wasAuthenticated = false;
        _hasLiveSession = false;
        _syncedUserId = null;
        _locationController.resetToSeeded();
        _accountHubController.resetForLogout();
      }
      return;
    }
    _wasAuthenticated = true;
    unawaited(_refreshLiveSessionSync());
  }

  Future<void> _refreshLiveSessionSync() async {
    final token = await _tokenStorage.readToken();
    final nextLive =
        _sessionController.isLiveAuth &&
        _sessionController.isAuthenticated &&
        token != null &&
        token.isNotEmpty;
    _hasLiveSession = nextLive;
    final uid = _sessionController.currentUser?.id;
    if (nextLive && uid != null && _syncedUserId != uid) {
      _syncedUserId = uid;
      await Future.wait([
        _locationController.syncAddressesFromBackend(),
        _accountHubController.loadDeviceSessions(),
      ]);
    }
  }

  String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  BookingWizardScreen _buildBookingWizard(RouteArguments args) {
    final query = args.queryParameters;
    final extra = args.extra;
    final extraMap = extra is Map ? extra : null;

    var serviceId =
        _nonEmpty(query['serviceId']) ??
        _nonEmpty(extraMap?['serviceId']?.toString());
    var providerId =
        _nonEmpty(query['providerId']) ??
        _nonEmpty(extraMap?['providerId']?.toString());
    final cityCode =
        _nonEmpty(query['cityCode']) ??
        _nonEmpty(query['city']) ??
        _nonEmpty(extraMap?['cityCode']?.toString()) ??
        _nonEmpty(extraMap?['city']?.toString());
    var rebookOrderId =
        _nonEmpty(query['rebookOrderId']) ??
        _nonEmpty(query['rebook']) ??
        _nonEmpty(extraMap?['rebookOrderId']?.toString()) ??
        _nonEmpty(extraMap?['rebook']?.toString());

    if (extra is String && extra.trim().isNotEmpty) {
      final rawExtra = extra.trim();
      if (MockServices.findById(rawExtra) != null) {
        serviceId ??= rawExtra;
      } else if (MockProvidersMerchants.findProviderById(rawExtra) != null ||
          rawExtra.startsWith('prv-')) {
        providerId ??= rawExtra;
      } else if (rawExtra.startsWith('ord-')) {
        rebookOrderId ??= rawExtra;
      } else {
        serviceId ??= rawExtra;
      }
    }

    return BookingWizardScreen(
      serviceOrderController: _serviceOrderController,
      locationController: _locationController,
      serviceId: serviceId,
      providerId: providerId,
      cityCode: cityCode,
      rebookOrderId: rebookOrderId,
    );
  }

  Future<void> _handleCustomerLogout(
    BuildContext context, {
    bool skipRemoteLogout = false,
  }) async {
    final navigator = Navigator.of(context);
    _hasLiveSession = false;
    _syncedUserId = null;
    _cartController.clear();
    _locationController.resetToSeeded();
    _serviceOrderController.resetForLogout();
    _productOrderController.resetForLogout();
    _spayWalletController.resetForLogout();
    _notificationController.resetForLogout();
    _chatController.resetForLogout();
    _afterSalesController.resetForLogout();
    _accountHubController.resetForLogout();
    if (!skipRemoteLogout) {
      await _sessionController.logout();
    }
    if (!mounted) return;
    navigator.pushNamedAndRemoveUntil(RouteNames.login, (_) => false);
  }

  CustomerPhase1ShellScreen _buildCustomerShell({
    required int tabIndex,
    String? initialAiQuery,
  }) {
    return CustomerPhase1ShellScreen(
      session: _sessionController,
      themeController: _themeController,
      locationController: _locationController,
      cartController: _cartController,
      aiController: _aiController,
      serviceOrderController: _serviceOrderController,
      productOrderController: _productOrderController,
      spayWalletController: _spayWalletController,
      notificationController: _notificationController,
      chatController: _chatController,
      afterSalesController: _afterSalesController,
      accountHubController: _accountHubController,
      initialTabIndex: tabIndex,
      initialAiQuery: initialAiQuery,
    );
  }

  WorkerPhase1ShellScreen _buildWorkerShell({
    required int tabIndex,
    WorkerJobTab initialJobsTab = WorkerJobTab.incoming,
    Map<String, String>? chatParams,
  }) {
    return WorkerPhase1ShellScreen(
      session: _sessionController,
      themeController: _themeController,
      workerController: _workerPortalController,
      notificationController: _workerNotifController,
      chatController: _workerChatController,
      initialTabIndex: tabIndex,
      initialJobsTab: initialJobsTab,
      initialChatParams: chatParams,
    );
  }

  @override
  void dispose() {
    _sessionController.removeListener(_onSessionChanged);
    _apiClient.close();
    _locationController.dispose();
    _cartController.dispose();
    _aiController.dispose();
    _serviceOrderController.dispose();
    _productOrderController.dispose();
    _spayWalletController.dispose();
    _notificationController.dispose();
    _chatController.dispose();
    _afterSalesController.dispose();
    _accountHubController.dispose();
    _workerPortalController.dispose();
    _workerNotifController.dispose();
    _workerChatController.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
    }
    if (_ownsSessionController) {
      _sessionController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _themeController,
      builder: (context, _) {
        return MaterialApp(
          title: AppConstants.brandName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _themeController.themeMode,
          initialRoute: RouteNames.splash,
          onGenerateRoute: _router.onGenerateRoute,
        );
      },
    );
  }
}
