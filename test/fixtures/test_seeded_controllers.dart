import 'package:servio_mobile/core/state/app_controller_registry.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/services/favorites_api_service.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/services/after_sales_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/services/chat_api_service.dart';
import 'package:servio_mobile/features/chat/services/reverb_socket_client.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/models/review_model.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/location/services/address_api_service.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/services/order_barang_api_service.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';

import 'mock_ai_diagnosis.dart';
import 'mock_categories_domains.dart';
import 'mock_chat_conversations.dart';
import 'mock_notifications.dart';
import 'mock_product_orders_05a.dart';
import 'mock_products.dart';
import 'mock_providers_merchants.dart';
import 'mock_service_cycle_docs.dart';
import 'mock_service_orders.dart';
import 'mock_services.dart';
import 'mock_spay_wallet.dart';
import 'test_account_features.dart';
import 'test_after_sales.dart';

const List<SavedAddress> testSeededAddresses = [
  SavedAddress(
    id: 'addr-jaksel-1',
    label: 'Rumah',
    recipientName: 'Nadia Putri',
    phone: '081298765432',
    province: 'DKI Jakarta',
    city: 'Jakarta Selatan',
    district: 'Kebayoran Baru',
    village: 'Melawai',
    postalCode: '12160',
    streetAddress: 'Jl. Dharmawangsa Raya No. 18',
    rtRw: '003/005',
    landmark: 'Sebelah Apotek Dharmawangsa',
    latitude: -6.2442,
    longitude: 106.7988,
    isDefault: true,
    cityCode: 'JKT-SELATAN',
  ),
  SavedAddress(
    id: 'addr-jakbar-2',
    label: 'Kantor',
    recipientName: 'Nadia Putri',
    phone: '081298765432',
    province: 'DKI Jakarta',
    city: 'Jakarta Barat',
    district: 'Palmerah',
    village: 'Kemanggisan',
    postalCode: '11480',
    streetAddress: 'Jl. Kemanggisan Raya No. 45',
    rtRw: '004/002',
    landmark: 'Gedung Graha Tekno Lt. 3',
    latitude: -6.2019,
    longitude: 106.7815,
    isDefault: false,
    cityCode: 'JKT-BARAT',
  ),
];

LocationController createSeededLocationController({
  AddressApiService? addressService,
  bool Function()? canUseRemote,
}) => LocationController(
  addressService: addressService,
  canUseRemote: canUseRemote,
  initialSavedAddresses: testSeededAddresses,
);

ServiceOrderController createSeededServiceOrderController({
  OrderJasaApiService? apiService,
  FinanceApiService? financeApiService,
  bool Function()? canUseRemote,
}) => ServiceOrderController(
  apiService: apiService,
  financeApiService: financeApiService,
  canUseRemote: canUseRemote,
  initialOrders: MockServiceOrders.createInitialOrders(),
  initialQuotations: MockServiceCycleDocs.createInitialQuotations(),
  initialProofReviews: MockServiceCycleDocs.createInitialProofReviews(),
  initialProductOrders: MockServiceCycleDocs.createInitialProductOrders(),
);

SPayWalletController createSeededSPayWalletController({
  FinanceApiService? apiService,
  bool Function()? canUseRemote,
}) => SPayWalletController(
  apiService: apiService,
  canUseRemote: canUseRemote,
  initialAvailableBalance: MockSpayWallet.initialAvailableBalance,
  initialWithdrawalLocked: MockSpayWallet.initialWithdrawalLocked,
  initialRefunds: MockSpayWallet.createInitialRefunds(),
  initialMovements: MockSpayWallet.createInitialMovements(),
  initialBanks: MockSpayWallet.createInitialBanks(),
  initialWithdrawals: MockSpayWallet.createInitialWithdrawals(),
);

AfterSalesController createSeededAfterSalesController({
  SPayWalletController? spayWalletController,
  AfterSalesApiService? apiService,
  bool Function()? canUseRemote,
}) => AfterSalesController(
  spayWalletController: spayWalletController,
  apiService: apiService,
  canUseRemote: canUseRemote,
  initialWarranties: TestAfterSales.createInitialWarranties(),
  initialCases: TestAfterSales.createInitialCases(),
  initialReturns: TestAfterSales.createInitialReturns(),
  initialReviews: TestAfterSales.createInitialReviews(),
);

ProductOrderController createSeededProductOrderController({
  SPayWalletController? spayWalletController,
  AfterSalesController? afterSalesController,
  OrderBarangApiService? apiService,
  FinanceApiService? financeApiService,
  bool Function()? canUseRemote,
}) => ProductOrderController(
  spayWalletController: spayWalletController,
  afterSalesController: afterSalesController,
  apiService: apiService,
  financeApiService: financeApiService,
  canUseRemote: canUseRemote,
  initialOrders: MockProductOrders05a.createInitialOrders(),
  initialCheckouts: MockProductOrders05a.createInitialCheckouts(),
);

DiscoveryCatalogController createSeededDiscoveryController({
  DiscoveryApiService? apiService,
  bool useRemoteApi = false,
}) {
  final serviceReviews = <String, List<ReviewItemModel>>{};
  for (final s in MockServices.all) {
    final list = MockProvidersMerchants.reviewsForService(s.id);
    if (list.isNotEmpty) serviceReviews[s.id] = list;
  }
  final productReviews = <String, List<ReviewItemModel>>{};
  for (final p in MockProducts.all) {
    final list = MockProvidersMerchants.reviewsForProduct(p.id);
    if (list.isNotEmpty) productReviews[p.id] = list;
  }
  final businessReviews = <String, List<ReviewItemModel>>{};
  for (final prov in MockProvidersMerchants.providers) {
    final list = MockProvidersMerchants.reviewsForBusiness(prov.id);
    if (list.isNotEmpty) businessReviews[prov.id] = list;
  }
  for (final m in MockProvidersMerchants.merchants) {
    final list = MockProvidersMerchants.reviewsForBusiness(m.id);
    if (list.isNotEmpty) businessReviews[m.id] = list;
  }
  return DiscoveryCatalogController(
    apiService: apiService,
    useRemoteApi: useRemoteApi,
    initialCategories: MockCategoriesDomains.allCategories,
    initialServices: MockServices.all,
    initialProducts: MockProducts.all,
    initialProviders: MockProvidersMerchants.providers,
    initialMerchants: MockProvidersMerchants.merchants,
    initialServiceReviews: serviceReviews,
    initialProductReviews: productReviews,
    initialBusinessReviews: businessReviews,
  );
}

AccountHubController createSeededAccountHubController({
  AuthApiService? authService,
  AiApiService? aiService,
  FavoritesApiService? favoritesService,
  OrderJasaApiService? orderJasaApiService,
  bool Function()? canUseRemote,
}) => AccountHubController(
  authService: authService,
  aiService: aiService,
  favoritesService: favoritesService,
  orderJasaApiService: orderJasaApiService,
  canUseRemote: canUseRemote,
  initialDeviceSessions: TestAccountFeatures.createInitialDeviceSessions(),
  initialLogbook: TestAccountFeatures.createInitialLogbook(),
  initialFavorites: TestAccountFeatures.createInitialFavorites(),
  initialRecommendations: TestAccountFeatures.createInitialRecommendations(),
);

ChatController createSeededChatController({
  ChatApiService? apiService,
  ReverbSocketClient? reverbClient,
  bool Function()? canUseRemote,
  String? Function()? currentUserIdProvider,
}) => ChatController(
  seedFactory: MockChatConversations.createInitialConversations,
  apiService: apiService,
  reverbClient: reverbClient,
  canUseRemote: canUseRemote,
  currentUserIdProvider: currentUserIdProvider,
);

CustomerNotificationController createSeededNotificationController({
  NotificationsApiService? apiService,
  bool Function()? canUseRemote,
}) => CustomerNotificationController(
  apiService: apiService,
  canUseRemote: canUseRemote,
  initialNotifications: MockNotifications.createInitialNotifications(),
);

AiDiagnosisController createSeededAiController({
  AiApiService? aiService,
  bool Function()? canUseRemote,
  String? Function()? customerIdProvider,
  Duration thinkingDelay = const Duration(milliseconds: 180),
}) => AiDiagnosisController(
  aiService: aiService,
  canUseRemote: canUseRemote,
  customerIdProvider: customerIdProvider,
  thinkingDelay: thinkingDelay,
  offlineAnalyzer: MockAiDiagnosis.analyzeSymptom,
);

/// Builds a test-only [AppControllerRegistry] seeded from `test/fixtures/`.
AppControllerRegistry createTestSeededRegistry({
  AppSessionController? sessionController,
}) {
  final spay = createSeededSPayWalletController();
  final afterSales = createSeededAfterSalesController(spayWalletController: spay);
  return AppControllerRegistry(
    injectedSessionController: sessionController,
    injectedDiscoveryController: createSeededDiscoveryController(),
    injectedLocationController: createSeededLocationController(),
    injectedAiController: createSeededAiController(),
    injectedServiceOrderController: createSeededServiceOrderController(),
    injectedSpayWalletController: spay,
    injectedAfterSalesController: afterSales,
    injectedProductOrderController: createSeededProductOrderController(
      spayWalletController: spay,
      afterSalesController: afterSales,
    ),
    injectedNotificationController: createSeededNotificationController(),
    injectedChatController: createSeededChatController(),
    injectedAccountHubController: createSeededAccountHubController(),
    injectedWorkerPortalController: WorkerPortalController(),
    injectedWorkerChatController: ChatController.forWorker(),
  );
}
