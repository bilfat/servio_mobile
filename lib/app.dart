import 'dart:async';

import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/network/api_client.dart';
import 'core/network/token_storage.dart';
import 'core/router/app_router.dart';
import 'core/router/route_names.dart';
import 'core/state/app_controller_registry.dart';
import 'core/state/app_session_controller.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_controller.dart';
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
import 'features/account/services/favorites_api_service.dart';
import 'features/after_sales/screens/complaint_mediation_screen.dart';
import 'features/after_sales/screens/order_review_screen.dart';
import 'features/after_sales/screens/return_detail_screen.dart';
import 'features/after_sales/screens/return_eligibility_screen.dart';
import 'features/after_sales/screens/warranties_hub_screen.dart';
import 'features/after_sales/screens/warranty_detail_screen.dart';
import 'features/ai_diagnosis/services/ai_api_service.dart';
import 'features/auth/screens/forgot_password_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/register_customer_screen.dart';
import 'features/auth/screens/reset_password_screen.dart';
import 'features/auth/screens/worker_invitation_screen.dart';
import 'features/auth/screens/worker_quick_activate_screen.dart';
import 'features/bookings/screens/booking_wizard_screen.dart';
import 'features/bookings/screens/bookings_list_screen.dart';
import 'features/cart/screens/cart_screen.dart';
import 'features/chat/screens/chat_inbox_screen.dart';
import 'features/chat/screens/chat_room_screen.dart';
import 'features/checkout/screens/product_checkout_screen.dart';
import 'features/checkout/screens/product_payment_screen.dart';
import 'features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'features/discovery/controllers/discovery_catalog_controller.dart';
import 'features/discovery/screens/categories_screen.dart';
import 'features/discovery/screens/category_detail_screen.dart';
import 'features/discovery/screens/merchant_storefront_screen.dart';
import 'features/discovery/screens/product_detail_screen.dart';
import 'features/discovery/screens/products_catalog_screen.dart';
import 'features/discovery/screens/provider_storefront_screen.dart';
import 'features/discovery/screens/service_detail_screen.dart';
import 'features/discovery/screens/services_catalog_screen.dart';
import 'features/discovery/screens/unified_search_screen.dart';
import 'features/notifications/screens/customer_notifications_screen.dart';
import 'features/onboarding/screens/onboarding_screen.dart';
import 'features/product_orders/screens/product_order_detail_screen.dart';
import 'features/product_orders/screens/shipment_tracking_screen.dart';
import 'features/service_orders/models/order_hub_filters.dart';
import 'features/service_orders/screens/live_service_tracking_screen.dart';
import 'features/service_orders/screens/orders_hub_tab.dart';
import 'features/service_orders/screens/proof_review_screen.dart';
import 'features/service_orders/screens/quotation_review_screen.dart';
import 'features/service_orders/screens/service_completion_screen.dart';
import 'features/service_orders/screens/service_order_detail_screen.dart';
import 'features/service_orders/screens/service_payment_screen.dart';
import 'features/spay/screens/spay_wallet_screen.dart';
import 'features/splash/screens/splash_screen.dart';
import 'features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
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
    this.discoveryController,
    this.favoritesService,
    this.aiService,
    this.apiClient,
    this.tokenStorage,
    this.controllerRegistry,
  });

  final ThemeController? themeController;
  final AppSessionController? sessionController;
  final DiscoveryCatalogController? discoveryController;
  final FavoritesApiService? favoritesService;
  final AiApiService? aiService;
  final ApiClient? apiClient;
  final TokenStorage? tokenStorage;
  final AppControllerRegistry? controllerRegistry;

  @override
  State<ServioApp> createState() => _ServioAppState();
}

class _ServioAppState extends State<ServioApp> {
  late final ThemeController _themeController;
  late final bool _ownsThemeController;
  late final AppControllerRegistry _reg;
  late final AppRouter _router;

  @override
  void initState() {
    super.initState();
    _ownsThemeController = widget.themeController == null;
    _themeController = widget.themeController ?? ThemeController();
    _reg = (widget.controllerRegistry ??
        AppControllerRegistry(
          injectedSessionController: widget.sessionController,
          injectedDiscoveryController: widget.discoveryController,
          injectedFavoritesService: widget.favoritesService,
          injectedAiService: widget.aiService,
          injectedApiClient: widget.apiClient,
          injectedTokenStorage: widget.tokenStorage,
        ))
      ..init();

    if (_ownsThemeController) {
      _themeController.load();
    }

    _router = AppRouter(
      sessionController: _reg.sessionController,
      themeController: _themeController,
      builders: _buildRouteBuilders(),
    );
  }

  ServioRouteBuilders _buildRouteBuilders() {
    return ServioRouteBuilders(
      splash: (_, _) => SplashScreen(session: _reg.sessionController),
      onboarding: (_, _) => OnboardingScreen(session: _reg.sessionController),
      login: (_, args) => LoginScreen(
        session: _reg.sessionController,
        returnUrl: args.queryParameters['returnUrl'],
      ),
      register: (_, _) =>
          RegisterCustomerScreen(session: _reg.sessionController),
      forgotPassword: (_, _) =>
          ForgotPasswordScreen(session: _reg.sessionController),
      workerInvitation: (_, args) => WorkerInvitationScreen(
        session: _reg.sessionController,
        initialToken:
            args.queryParameters['token'] ??
            (args.extra is String ? args.extra as String : null),
      ),
      workerActivate: (_, args) => WorkerQuickActivateScreen(
        session: _reg.sessionController,
        initialToken:
            args.queryParameters['token'] ??
            (args.extra is String ? args.extra as String : null),
      ),
      customerHome: (_, _) => _buildCustomerShell(tabIndex: 0),
      workerDashboard: (_, _) => _buildWorkerShell(tabIndex: 0),
      extraBuilders: _buildExtraRoutes(),
      patternBuilders: _buildPatternRoutes(),
    );
  }

  Map<String, ServioRouteBuilder> _buildExtraRoutes() {
    return {
      RouteNames.loginAlias: (_, args) => LoginScreen(
        session: _reg.sessionController,
        returnUrl: args.queryParameters['returnUrl'],
      ),
      RouteNames.registerAlias: (_, _) =>
          RegisterCustomerScreen(session: _reg.sessionController),
      RouteNames.resetPassword: (_, args) => ResetPasswordScreen(
        session: _reg.sessionController,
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
        session: _reg.sessionController,
        serviceOrderController: _reg.serviceOrderController,
        productOrderController: _reg.productOrderController,
        initialDomain: args.queryParameters['domain'] == 'product'
            ? OrderHubDomain.product
            : OrderHubDomain.service,
      ),
      RouteNames.notifications: (_, _) => CustomerNotificationsScreen(
        showScaffoldAppBar: true,
        session: _reg.sessionController,
        controller: _reg.notificationController,
      ),
      RouteNames.customerAccount: (_, _) => _buildCustomerShell(tabIndex: 4),
      RouteNames.customerSettings: (ctx, _) => CustomerSettingsScreen(
        session: _reg.sessionController,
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
        controller: _reg.workerNotifController,
      ),
      RouteNames.categories: (_, args) => CategoriesScreen(
        initialDomainId: args.queryParameters['domain'],
        catalogController: _reg.discoveryController,
      ),
      RouteNames.services: (_, _) => ServicesCatalogScreen(
        session: _reg.sessionController,
        locationController: _reg.locationController,
        catalogController: _reg.discoveryController,
      ),
      RouteNames.products: (_, args) => ProductsCatalogScreen(
        session: _reg.sessionController,
        locationController: _reg.locationController,
        cartController: _reg.cartController,
        catalogController: _reg.discoveryController,
        initialMerchantId: args.queryParameters['merchantId'],
      ),
      RouteNames.search: (_, args) => UnifiedSearchScreen(
        initialQuery: args.queryParameters['q'],
        initialCategory: args.queryParameters['category'],
        session: _reg.sessionController,
        locationController: _reg.locationController,
        cartController: _reg.cartController,
        catalogController: _reg.discoveryController,
      ),
      RouteNames.bookings: (_, _) => BookingsListScreen(
        serviceOrderController: _reg.serviceOrderController,
      ),
      RouteNames.bookingsNew: (_, args) => _buildBookingWizard(args),
      RouteNames.cart: (_, _) => CartScreen(
        cartController: _reg.cartController,
        session: _reg.sessionController,
      ),
      RouteNames.checkoutProducts: (_, args) => ProductCheckoutScreen(
        cartController: _reg.cartController,
        locationController: _reg.locationController,
        session: _reg.sessionController,
        productOrderController: _reg.productOrderController,
        selectedItemKeys: args.queryParameters['items'],
      ),
      RouteNames.spay: (_, _) => SPayWalletScreen(
        controller: _reg.spayWalletController,
        productOrderController: _reg.productOrderController,
        serviceOrderController: _reg.serviceOrderController,
      ),
      RouteNames.chat: (_, args) => ChatInboxScreen(
        controller: _reg.chatController,
        initialQueryParams: _mergeChatQueryParams(args),
      ),
      RouteNames.warranties: (_, args) {
        final initialTab = switch (args.queryParameters['tab']) {
          'submissions' => 1,
          'refund' => 2,
          'history' => 3,
          _ => 0,
        };
        return WarrantiesHubScreen(
          controller: _reg.afterSalesController,
          initialTab: initialTab,
        );
      },
      RouteNames.returns: (_, _) => WarrantiesHubScreen(
        controller: _reg.afterSalesController,
        initialTab: 2,
      ),
      RouteNames.returnsNew: (_, args) => ReturnEligibilityScreen(
        controller: _reg.afterSalesController,
        initialOrderId: args.queryParameters['orderId'] ?? 'prd-ord-204',
      ),
      RouteNames.loyalty: (_, _) => LoyaltyWalletScreen(
        controller: _reg.accountHubController,
      ),
      RouteNames.maintenance: (_, _) => MaintenanceListScreen(
        controller: _reg.accountHubController,
      ),
      RouteNames.history: (_, _) => ServiceLogbookScreen(
        controller: _reg.accountHubController,
      ),
      RouteNames.favorites: (_, _) => FavoritesScreen(
        controller: _reg.accountHubController,
      ),
      RouteNames.recommendations: (_, _) => RecommendationsScreen(
        controller: _reg.accountHubController,
      ),
      RouteNames.customerProfile: (_, _) => ProfileDetailScreen(
        session: _reg.sessionController,
        locationController: _reg.locationController,
      ),
      RouteNames.profileAddresses: (_, _) => ProfileDetailScreen(
        session: _reg.sessionController,
        locationController: _reg.locationController,
      ),
      RouteNames.security: (ctx, _) => SecurityScreen(
        session: _reg.sessionController,
        accountController: _reg.accountHubController,
        onLoggedOutAll: () =>
            _handleCustomerLogout(ctx, skipRemoteLogout: true),
      ),
      RouteNames.support: (_, _) => const SupportHubScreen(),
      RouteNames.howItWorks: (_, _) => const HowItWorksScreen(),
      RouteNames.faq: (_, _) => const FaqScreen(),
      RouteNames.contact: (_, _) => ContactUsScreen(
        controller: _reg.accountHubController,
      ),
    };
  }

  List<ServioPatternRoute> _buildPatternRoutes() {
    return [
      ServioPatternRoute(
        pattern: '/worker/jobs/:jobId/materials',
        builder: (_, args) => WorkerMaterialsScreen(
          jobId: args.pathParameters['jobId'] ?? '',
          controller: _reg.workerPortalController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/worker/jobs/:jobId/proof',
        builder: (_, args) => WorkerProofReadingsScreen(
          jobId: args.pathParameters['jobId'] ?? '',
          controller: _reg.workerPortalController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/worker/jobs/:jobId',
        builder: (_, args) => WorkerJobDetailScreen(
          jobId: args.pathParameters['jobId'] ?? '',
          controller: _reg.workerPortalController,
          chatController: _reg.workerChatController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/chat/:id',
        builder: (_, args) => ChatRoomScreen(
          conversationId: args.pathParameters['id'] ?? '',
          controller: _reg.chatController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/warranties/:id',
        builder: (_, args) => WarrantyDetailScreen(
          warrantyId: args.pathParameters['id'] ?? '',
          controller: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/returns/:id',
        builder: (_, args) => ReturnDetailScreen(
          returnId: args.pathParameters['id'] ?? '',
          controller: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/complaints/:id',
        builder: (_, args) => ComplaintMediationScreen(
          caseId: args.pathParameters['id'] ?? '',
          controller: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/reviews/:id',
        builder: (_, args) => OrderReviewScreen(
          orderId: args.pathParameters['id'] ?? '',
          controller: _reg.afterSalesController,
          productOrderController: _reg.productOrderController,
          serviceOrderController: _reg.serviceOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/maintenance/:id',
        builder: (_, args) => MaintenanceDetailScreen(
          planId: args.pathParameters['id'] ?? '',
          controller: _reg.accountHubController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/payments/products/:paymentId',
        builder: (_, args) => ProductPaymentScreen(
          paymentId: args.pathParameters['paymentId'] ?? '',
          productOrderController: _reg.productOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/orders/products/:orderId',
        builder: (_, args) => ProductOrderDetailScreen(
          orderId: args.pathParameters['orderId'] ?? '',
          productOrderController: _reg.productOrderController,
          afterSalesController: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/tracking/shipment/:shipmentId',
        builder: (_, args) => ShipmentTrackingScreen(
          shipmentId: args.pathParameters['shipmentId'] ?? '',
          productOrderController: _reg.productOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/bookings/:id',
        builder: (_, args) => ServiceOrderDetailScreen(
          orderId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
          afterSalesController: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/orders/:id',
        builder: (_, args) => ServiceOrderDetailScreen(
          orderId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
          afterSalesController: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/tracking/service/:id',
        builder: (_, args) => LiveServiceTrackingScreen(
          orderId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/quotations/:id',
        builder: (_, args) => QuotationReviewScreen(
          quotationId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/proof/:id',
        builder: (_, args) => ProofReviewScreen(
          orderId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/completion/:id',
        builder: (_, args) => ServiceCompletionScreen(
          orderId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
          afterSalesController: _reg.afterSalesController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/payments/:id',
        builder: (_, args) => ServicePaymentScreen(
          paymentId: args.pathParameters['id'] ?? '',
          serviceOrderController: _reg.serviceOrderController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/categories/:id',
        builder: (_, args) => CategoryDetailScreen(
          categoryId: args.pathParameters['id'] ?? '',
          initialSubcategoryId:
              args.queryParameters['subcategory'] ??
              args.queryParameters['sub'],
          locationController: _reg.locationController,
          cartController: _reg.cartController,
          catalogController: _reg.discoveryController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/services/:id',
        builder: (ctx, args) {
          final id = args.pathParameters['id'] ?? '';
          return ServiceDetailScreen(
            serviceId: id,
            initialCityCode: args.queryParameters['city'],
            session: _reg.sessionController,
            locationController: _reg.locationController,
            cartController: _reg.cartController,
            catalogController: _reg.discoveryController,
            accountController: _reg.accountHubController,
            onRequireAuth: () =>
                _pushLoginWithReturn(ctx, RouteNames.serviceDetail(id)),
          );
        },
      ),
      ServioPatternRoute(
        pattern: '/products/:id',
        builder: (ctx, args) {
          final id = args.pathParameters['id'] ?? '';
          return ProductDetailScreen(
            productId: id,
            session: _reg.sessionController,
            locationController: _reg.locationController,
            cartController: _reg.cartController,
            catalogController: _reg.discoveryController,
            accountController: _reg.accountHubController,
            onRequireAuth: () =>
                _pushLoginWithReturn(ctx, RouteNames.productDetail(id)),
          );
        },
      ),
      ServioPatternRoute(
        pattern: '/providers/:id/storefront',
        builder: (_, args) => ProviderStorefrontScreen(
          providerId: args.pathParameters['id'] ?? '',
          session: _reg.sessionController,
          locationController: _reg.locationController,
          catalogController: _reg.discoveryController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/providers/:id',
        builder: (_, args) => ProviderStorefrontScreen(
          providerId: args.pathParameters['id'] ?? '',
          session: _reg.sessionController,
          locationController: _reg.locationController,
          catalogController: _reg.discoveryController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/merchants/:id/storefront',
        builder: (_, args) => MerchantStorefrontScreen(
          merchantId: args.pathParameters['id'] ?? '',
          session: _reg.sessionController,
          locationController: _reg.locationController,
          cartController: _reg.cartController,
          catalogController: _reg.discoveryController,
        ),
      ),
      ServioPatternRoute(
        pattern: '/merchants/:id',
        builder: (_, args) => MerchantStorefrontScreen(
          merchantId: args.pathParameters['id'] ?? '',
          session: _reg.sessionController,
          locationController: _reg.locationController,
          cartController: _reg.cartController,
          catalogController: _reg.discoveryController,
        ),
      ),
    ];
  }

  Map<String, String> _mergeChatQueryParams(RouteArguments args) {
    final merged = Map<String, String>.from(args.queryParameters);
    final extra = args.extra;
    if (extra is String && extra.trim().isNotEmpty) {
      merged.putIfAbsent('partnerId', () => extra.trim());
    } else if (extra is Map) {
      for (final entry in extra.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value?.toString().trim();
        if (key.isNotEmpty && value != null && value.isNotEmpty) {
          merged.putIfAbsent(key, () => value);
        }
      }
    }
    if (!merged.containsKey('partnerId') &&
        merged.containsKey('organizationId')) {
      merged['partnerId'] = merged['organizationId']!;
    }
    if (!merged.containsKey('partnerName') && merged.containsKey('target')) {
      merged['partnerName'] = merged['target']!;
    }
    return merged;
  }

  void _pushLoginWithReturn(BuildContext context, String returnUrl) {
    Navigator.of(context).pushNamed(
      Uri(
        path: RouteNames.login,
        queryParameters: {'returnUrl': returnUrl},
      ).toString(),
    );
  }

  BookingWizardScreen _buildBookingWizard(RouteArguments args) {
    final seed = _reg.resolveBookingSeed(
      query: args.queryParameters,
      extra: args.extra,
    );
    return BookingWizardScreen(
      serviceOrderController: _reg.serviceOrderController,
      locationController: _reg.locationController,
      catalogController: _reg.discoveryController,
      serviceId: seed.serviceId,
      providerId: seed.providerId,
      cityCode: seed.cityCode,
      rebookOrderId: seed.rebookOrderId,
    );
  }

  Future<void> _handleCustomerLogout(
    BuildContext context, {
    bool skipRemoteLogout = false,
  }) async {
    final navigator = Navigator.of(context);
    _reg.resetForLogout();
    if (!skipRemoteLogout) {
      await _reg.sessionController.logout();
    }
    if (!mounted) return;
    navigator.pushNamedAndRemoveUntil(RouteNames.login, (_) => false);
  }

  CustomerPhase1ShellScreen _buildCustomerShell({
    required int tabIndex,
    String? initialAiQuery,
  }) {
    return CustomerPhase1ShellScreen(
      session: _reg.sessionController,
      themeController: _themeController,
      locationController: _reg.locationController,
      cartController: _reg.cartController,
      aiController: _reg.aiController,
      serviceOrderController: _reg.serviceOrderController,
      productOrderController: _reg.productOrderController,
      spayWalletController: _reg.spayWalletController,
      notificationController: _reg.notificationController,
      chatController: _reg.chatController,
      afterSalesController: _reg.afterSalesController,
      accountHubController: _reg.accountHubController,
      catalogController: _reg.discoveryController,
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
      session: _reg.sessionController,
      themeController: _themeController,
      workerController: _reg.workerPortalController,
      notificationController: _reg.workerNotifController,
      chatController: _reg.workerChatController,
      initialTabIndex: tabIndex,
      initialJobsTab: initialJobsTab,
      initialChatParams: chatParams,
    );
  }

  @override
  void dispose() {
    _reg.dispose();
    if (_ownsThemeController) {
      _themeController.dispose();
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
