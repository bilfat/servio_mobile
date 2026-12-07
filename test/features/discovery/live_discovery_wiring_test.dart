import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/account/screens/favorites_screen.dart';
import 'package:servio_mobile/features/account/screens/recommendations_screen.dart';
import 'package:servio_mobile/features/account/services/favorites_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_structured_result_card.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/models/discovery_filter_models.dart';
import 'package:servio_mobile/features/discovery/models/product_filter_models.dart';
import 'package:servio_mobile/features/discovery/screens/categories_screen.dart';
import 'package:servio_mobile/features/discovery/screens/category_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/merchant_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/products_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/provider_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/screens/service_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/unified_search_screen.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: const {'content-type': 'application/json'},
  );
}

class _LiveBackendHarness {
  final List<http.Request> requests = [];
  final List<Map<String, dynamic>> favorites = [
    {
      'id': 'fav-live-initial',
      'target_type': 'PRODUCT',
      'target_id': 'live-prd-existing',
      'is_service': false,
      'title': 'Live Termostat Digital WiFi',
      'partner_name': 'Live Toko Part Utama',
      'price_idr': 275000,
      'rating': 4.8,
      'default_mode': 'STORE_PICKUP',
    },
  ];
  bool isFavoritedService = false;
  int catalogFetchCount = 0;

  MockClient buildClient({Completer<http.Response>? categoryTreeGate}) {
    return MockClient((request) async {
      requests.add(request);
      final path = request.url.path;

      // :8001 Identity & Auth & Favorites
      if (path.endsWith('/auth/login') && request.method == 'POST') {
        return _json({
          'success': true,
          'data': {
            'token': 'live-bearer-token',
            'role': 'CUSTOMER',
            'user': {
              'id': 'cust-live-1',
              'full_name': 'Nadia Pelanggan Live',
              'email': 'nadia@servio.id',
              'phone': '08123456789',
              'role': 'CUSTOMER',
              'is_verified': true,
            },
          },
        });
      }
      if (path.endsWith('/auth/me')) {
        return _json({
          'success': true,
          'data': {
            'user': {
              'id': 'cust-live-1',
              'full_name': 'Nadia Pelanggan Live',
              'email': 'nadia@servio.id',
              'phone': '08123456789',
              'role': 'CUSTOMER',
            },
          },
        });
      }
      if (path.endsWith('/auth/sessions')) {
        return _json({'success': true, 'data': {'sessions': []}});
      }
      if (path.endsWith('/me/addresses')) {
        return _json({'success': true, 'data': {'items': []}});
      }
      if (path.endsWith('/me/favorites/toggle') && request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final targetId = body['target_id']?.toString() ?? '';
        final targetType = body['target_type']?.toString() ?? 'SERVICE';
        final existingIdx = favorites.indexWhere(
          (f) => f['target_id'] == targetId && f['target_type'] == targetType,
        );
        if (existingIdx >= 0) {
          favorites.removeAt(existingIdx);
          if (targetId == 'live-srv-1') isFavoritedService = false;
          return _json({
            'success': true,
            'data': {'favorited': false, 'favorite': null},
          });
        }
        final created = {
          'id': 'fav-live-$targetId',
          'target_type': targetType,
          'target_id': targetId,
          'is_service': targetType == 'SERVICE',
          'title': body['title'] ?? 'Item Live',
          'partner_name': body['partner_name'] ?? 'Mitra Live',
          'price_idr': body['price_idr'] ?? 150000,
          'rating': body['rating'] ?? 4.9,
          'default_mode': body['default_mode'] ?? 'HOME_SERVICE',
        };
        favorites.insert(0, created);
        if (targetId == 'live-srv-1') isFavoritedService = true;
        return _json({
          'success': true,
          'data': {'favorited': true, 'favorite': created},
        });
      }
      if (path.endsWith('/me/favorites') && request.method == 'GET') {
        return _json({
          'success': true,
          'data': {'items': favorites},
        });
      }

      // :8002 Category Tree
      if (path.endsWith('/categories/tree')) {
        if (categoryTreeGate != null) {
          return categoryTreeGate.future;
        }
        return _json({
          'success': true,
          'data': [
            {
              'code': 'JASA',
              'categories': [
                {
                  'id': 'live-cat-ac',
                  'name': 'Live Servis AC & Pendingin',
                  'description': 'Perawatan AC live backend',
                  'domain_id': 'repair',
                  'icon_name': 'fan',
                  'subcategories': [
                    {
                      'id': 'live-sub-cuci',
                      'category_id': 'live-cat-ac',
                      'name': 'Cuci AC Inverter',
                      'description': 'Cuci menyeluruh',
                    },
                  ],
                },
              ],
            },
            {
              'code': 'PRODUK',
              'categories': [
                {
                  'id': 'live-cat-part',
                  'name': 'Live Suku Cadang HVAC',
                  'description': 'Komponen resmi live backend',
                  'domain_id': 'sparepart',
                  'icon_name': 'package',
                  'subcategories': [],
                },
              ],
            },
          ],
        });
      }

      // :8004 Services List, Detail, Provider Storefront
      if (path.endsWith('/providers/live-prv-1/services')) {
        return _json({
          'success': true,
          'data': {
            'provider_public_profile': {
              'organization_id': 'live-prv-1',
              'store_name': 'Live Bengkel Dingin Nusantara',
              'city': 'Jakarta Selatan',
              'city_code': 'JKT-SELATAN',
              'latitude': -6.2615,
              'longitude': 106.8106,
              'rating': 4.9,
              'review_count': 88,
              'completed_jobs': 210,
              'domain_ids': ['repair'],
              'specialties': ['AC Inverter', 'Vakum Pipa'],
              'public_description': 'Mitra live tersertifikasi SERVIO.',
            },
            'items': [_liveServiceJson],
          },
        });
      }
      if (path.endsWith('/services') && request.method == 'GET') {
        catalogFetchCount++;
        final search = (request.url.queryParameters['search'] ?? '').toLowerCase();
        final allServices = [_liveServiceJson];
        final filtered = search.isEmpty
            ? allServices
            : allServices
                  .where((s) => s['display_name'].toString().toLowerCase().contains(search))
                  .toList();
        return _json({'success': true, 'data': {'items': filtered}});
      }
      if (path.endsWith('/services/live-srv-1')) {
        return _json({
          'success': true,
          'data': {
            ..._liveServiceJson,
            'description':
                'Deskripsi live backend cuci AC inverter lengkap dengan vakum.',
            'sop_steps': ['Cek ampere live', 'Cuci evaporator live'],
            'related_services': [],
            'other_provider_services': [],
          },
        });
      }

      // :8003 Products List, Detail, Merchant Storefront
      if (path.endsWith('/products') && request.method == 'GET') {
        final search = (request.url.queryParameters['search'] ?? '').toLowerCase();
        final allProducts = [_liveProductJson];
        final filtered = search.isEmpty
            ? allProducts
            : allProducts
                  .where((p) => p['name'].toString().toLowerCase().contains(search))
                  .toList();
        return _json({'success': true, 'data': filtered});
      }
      if (path.endsWith('/products/live-prd-1')) {
        return _json({
          'success': true,
          'data': {
            ..._liveProductJson,
            'description':
                'Kapasitor kompressor live original 35uF tahan panas.',
            'related_products': [],
            'same_store_products': [],
          },
        });
      }
      if (path.endsWith('/merchants/live-mrc-1/storefront')) {
        return _json({
          'success': true,
          'data': {
            'merchant': {
              'organization_id': 'live-mrc-1',
              'store_name': 'Live Toko Part Utama',
              'city': 'Jakarta Selatan',
              'city_code': 'JKT-SELATAN',
              'latitude': -6.2615,
              'longitude': 106.8106,
              'delivery_enabled': true,
              'max_delivery_radius_km': 30,
              'rating': 4.8,
              'review_count': 64,
              'sold_count': 320,
              'brand_specialties': ['Daikin', 'Panasonic'],
              'public_description': 'Merchant live suku cadang resmi.',
            },
            'items': [_liveProductJson],
          },
        });
      }

      // :8005 Delivery Check
      if (path.endsWith('/order-barang/delivery-check')) {
        return _json({
          'success': true,
          'data': {
            'merchant_org_id': 'live-mrc-1',
            'is_enabled': true,
            'is_deliverable': true,
            'is_within_range': true,
            'distance_km': 4.2,
            'maximum_distance_km': 30,
            'store_name': 'Live Toko Part Utama',
            'origin_city': 'Jakarta Selatan',
          },
        });
      }

      // :8008 Ratings & Reviews
      if (path.endsWith('/after-sales/catalog/ratings/summary')) {
        return _json({
          'success': true,
          'data': {
            'live-srv-1': {'average_rating': 4.9, 'total_reviews': 42},
            'live-prd-1': {'average_rating': 4.8, 'total_reviews': 19},
          },
        });
      }
      if (path.contains('/after-sales/') && path.endsWith('/reviews')) {
        return _json({
          'success': true,
          'data': [
            {
              'id': 'rev-live-1',
              'customer_display_name': 'Budi Santoso Live',
              'rating': 5,
              'review_text': 'Teknisi datang tepat waktu dan hasil sangat dingin!',
              'submitted_at': '2026-12-01T10:00:00Z',
            },
          ],
          'meta': {
            'summary': {'average': 4.9, 'total': 1, 'stars': {'5': 1}},
          },
        });
      }
      if (path.contains('/after-sales/businesses/') && path.endsWith('/reputation')) {
        return _json({
          'success': true,
          'data': {
            'average': 4.9,
            'total': 1,
            'stars': {'5': 1},
          },
        });
      }

      // :3000 Next.js /api/ai/*
      if (path.endsWith('/api/ai/diagnose') && request.method == 'POST') {
        return _json({
          'ok': true,
          'sessionId': 'ai-sess-live-1',
          'assistantMessage': {
            'id': 'ai-msg-live-1',
            'aiProvider': 'GEMINI',
            'contentText': 'Analisa Live Gemini: Kompresor AC perlu perawatan & cek kapasitor.',
            'structuredResponse': {
              'deviceCategory': 'Live Diagnosa AC Inverter',
              'urgency': 'MEDIUM',
              'summary': 'Analisa Live Gemini: Kompresor AC perlu perawatan & cek kapasitor.',
              'causes': ['Debu evaporator menumpuk', 'Kapasitor mulai lemah'],
              'solutions': ['Cuci AC Inverter menyeluruh', 'Siapkan pengganti kapasitor 35uF'],
              'recommendedServiceIds': ['live-srv-1'],
              'recommendedProductIds': ['live-prd-1'],
              'quickReplies': ['Apakah perlu tambah freon?'],
            },
          },
        });
      }
      if (path.endsWith('/api/ai/recommendations')) {
        return _json({
          'ok': true,
          'providerMode': 'GEMINI',
          'items': [
            {
              'id': 'rec-live-1',
              'assetName': 'AC Split Ruang Tamu',
              'title': 'Live Jadwal Cuci AC Kuartalan',
              'rationale': 'Rekomendasi pintar dari Gemini berdasarkan riwayat cuaca lembab.',
              'estimatedSavingsIdr': 125000,
              'linkedServiceId': 'live-srv-1',
              'targetType': 'SERVICE',
              'category': 'Pendingin',
            },
          ],
        });
      }
      if (path.endsWith('/api/ai/recommendations/feedback')) {
        return _json({'ok': true, 'recommendationId': 'rec-live-1', 'isHelpful': true});
      }

      return _json({'success': true, 'data': {}});
    });
  }
}

const Map<String, dynamic> _liveServiceJson = {
  'id': 'live-srv-1',
  'category_id': 'live-cat-ac',
  'subcategory_id': 'live-sub-cuci',
  'domain_id': 'repair',
  'display_name': 'Live Cuci AC Inverter Pro',
  'description': 'Servis live dari backend microservice.',
  'provider': {
    'organization_id': 'live-prv-1',
    'store_name': 'Live Bengkel Dingin Nusantara',
    'office_city': 'Jakarta Selatan',
    'latitude': -6.2615,
    'longitude': 106.8106,
  },
  'pricing': {'min_price_idr': 115000, 'max_price_idr': 175000},
  'survey': {'requirement': 'FREE', 'fee_idr': 0},
  'duration': {'min_minutes': 45, 'max_minutes': 60},
  'rating': 4.9,
  'completed_jobs': 210,
  'service_modes': ['HOME_SERVICE'],
  'supported_cities': ['JKT-SELATAN', 'JKT-PUSAT'],
  'status': 'ACTIVE',
  'is_featured': true,
};

const Map<String, dynamic> _liveProductJson = {
  'id': 'live-prd-1',
  'name': 'Live Kapasitor 35uF Premium',
  'brand_name': 'Panasonic',
  'category_id': 'live-cat-part',
  'subcategory_id': '',
  'domain_id': 'sparepart',
  'merchant': {
    'organization_id': 'live-mrc-1',
    'store_name': 'Live Toko Part Utama',
    'city': 'Jakarta Selatan',
    'latitude': -6.2615,
    'longitude': 106.8106,
    'max_delivery_radius_km': 30,
  },
  'display_price': {'min_idr': 98000, 'max_idr': 98000},
  'variants': [
    {'id': 'var-live-1', 'name': '35uF 450V', 'price_idr': 98000, 'stock': 14, 'sku': 'CAP-35-LIVE'},
  ],
  'rating': 4.8,
  'review_count': 19,
  'sold_count': 75,
  'is_featured': true,
};

Future<void> _pumpAuthenticatedLiveApp(
  WidgetTester tester,
  _LiveBackendHarness harness, {
  bool asGuest = false,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final tokenStorage = TokenStorage();
  final mockClient = harness.buildClient();
  final apiClient = ApiClient(httpClient: mockClient, tokenStorage: tokenStorage);
  final themeController = ThemeController();
  final sessionController = AppSessionController(
    authService: AuthApiService(client: apiClient, tokenStorage: tokenStorage),
    tokenStorage: tokenStorage,
    enableLocalDemoFallback: false,
  );
  if (!asGuest) {
    final loginRes = await sessionController.loginWithCredentials(
      email: 'nadia@servio.id',
      password: 'Password123!',
    );
    expect(loginRes.isSuccess, isTrue);
    await sessionController.markOnboardingSeen();
  } else {
    SharedPreferences.setMockInitialValues({});
  }

  final discoveryController = DiscoveryCatalogController(
    apiService: DiscoveryApiService(
      httpClient: mockClient,
      tokenStorage: tokenStorage,
    ),
    useRemoteApi: true,
  );
  final favoritesService = FavoritesApiService(
    httpClient: mockClient,
    tokenStorage: tokenStorage,
  );
  final aiService = AiApiService(
    httpClient: mockClient,
    tokenStorage: tokenStorage,
  );

  addTearDown(() {
    themeController.dispose();
    sessionController.dispose();
    discoveryController.dispose();
    favoritesService.close();
    aiService.close();
    apiClient.close();
  });

  await tester.pumpWidget(
    ServioApp(
      themeController: themeController,
      sessionController: sessionController,
      discoveryController: discoveryController,
      favoritesService: favoritesService,
      aiService: aiService,
      apiClient: apiClient,
      tokenStorage: tokenStorage,
    ),
  );
  // Splash (2s) + initial async catalog/session sync
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpAndSettle();
  if (asGuest) {
    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
  }
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({'servio_has_seen_onboarding': true});
  });

  tearDown(FloatingToast.dismiss);

  group('Phase 2 Live Backend Wiring (ServioApp + Discovery + AI + Favorites)', () {
    testWidgets(
      'Home -> Services -> ServiceDetail -> Favorite -> FavoritesScreen & Provider/Product/Merchant/Search/AI/Recommendations',
      (tester) async {
        final harness = _LiveBackendHarness();
        await _pumpAuthenticatedLiveApp(tester, harness);

        // 1. CustomerHomeTab shows live service & product from MockClient
        expect(find.byType(CustomerHomeTab), findsOneWidget);

        // Pull-to-refresh calls refreshCatalog()
        final countBeforeRefresh = harness.catalogFetchCount;
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, 320),
          1000,
        );
        await tester.pumpAndSettle();
        expect(harness.catalogFetchCount, greaterThan(countBeforeRefresh));

        await tester.scrollUntilVisible(
          find.text('Live Cuci AC Inverter Pro'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);

        final homeNav = Navigator.of(tester.element(find.byType(CustomerHomeTab)));

        // 1b. CategoriesScreen shows live :8002 category tree
        homeNav.pushNamed(RouteNames.categories);
        await tester.pumpAndSettle();
        expect(find.byType(CategoriesScreen), findsOneWidget);
        expect(find.text('Live Servis AC & Pendingin'), findsOneWidget);
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();

        // 2. Navigate to ServicesCatalogScreen & tap live service -> ServiceDetailScreen
        homeNav.pushNamed(RouteNames.services);
        await tester.pumpAndSettle();
        expect(find.byType(ServicesCatalogScreen), findsOneWidget);
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);

        await tester.tap(find.byType(ServiceCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(ServiceDetailScreen), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(
            'Deskripsi live backend cuci AC inverter lengkap dengan vakum.',
          ),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text(
            'Deskripsi live backend cuci AC inverter lengkap dengan vakum.',
          ),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Budi Santoso Live'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Budi Santoso Live'), findsOneWidget);

        // Toggle ♥ Favorite -> calls :8001/me/favorites/toggle
        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();
        expect(harness.isFavoritedService, isTrue);
        FloatingToast.dismiss();

        // Open ProviderStorefrontScreen from ServiceDetail
        await tester.scrollUntilVisible(
          find.text('Lihat Toko'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lihat Toko'));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderStorefrontScreen), findsOneWidget);
        expect(find.text('Live Bengkel Dingin Nusantara'), findsWidgets);

        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();

        // 3. Open ProductsCatalogScreen -> ProductDetailScreen -> MerchantStorefrontScreen
        homeNav.pushNamed(RouteNames.products);
        await tester.pumpAndSettle();
        expect(find.byType(ProductsCatalogScreen), findsOneWidget);
        expect(find.text('Live Kapasitor 35uF Premium'), findsOneWidget);

        await tester.tap(find.byType(ProductCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(ProductDetailScreen), findsOneWidget);
        // Live :8005 delivery check distance 4.2 km renders cleanly
        await tester.scrollUntilVisible(
          find.textContaining('4.2 km'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('4.2 km'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Kapasitor kompressor live original 35uF tahan panas.'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(
          find.text('Kapasitor kompressor live original 35uF tahan panas.'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Kunjungi Toko'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kunjungi Toko'));
        await tester.pumpAndSettle();
        expect(find.byType(MerchantStorefrontScreen), findsOneWidget);
        expect(find.text('Live Toko Part Utama'), findsWidgets);

        // Pop back to Home shell
        homeNav.popUntil((r) => r.isFirst);
        await tester.pumpAndSettle();

        // 4. UnifiedSearchScreen searches live catalog & fires remote search
        homeNav.pushNamed(RouteNames.search);
        await tester.pumpAndSettle();
        expect(find.byType(UnifiedSearchScreen), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Kapasitor');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Live Kapasitor 35uF Premium'), findsOneWidget);

        homeNav.popUntil((r) => r.isFirst);
        await tester.pumpAndSettle();

        // 5. AiDiscoveryTab -> POST /api/ai/diagnose -> AiStructuredResultCard resolves live IDs
        await tester.tap(find.text('Tanya AI'));
        await tester.pumpAndSettle();
        expect(find.byType(AiDiscoveryTab), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('ai_composer_text_field')),
          'AC inverter tidak dingin',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('ai_send_button')));
        await tester.pumpAndSettle();

        expect(find.byType(AiStructuredResultCard), findsOneWidget);
        expect(find.text('Live Diagnosa AC Inverter'), findsOneWidget);
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);
        expect(find.text('Live Kapasitor 35uF Premium'), findsOneWidget);

        // 6. FavoritesScreen shows both initial & newly toggled live favorite
        homeNav.pushNamed(RouteNames.favorites);
        await tester.pumpAndSettle();
        expect(find.byType(FavoritesScreen), findsOneWidget);
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);
        expect(find.text('Live Termostat Digital WiFi'), findsOneWidget);
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();

        // 7. RecommendationsScreen shows live Gemini recommendation from _refreshLiveSessionSync()
        homeNav.pushNamed(RouteNames.recommendations);
        await tester.pumpAndSettle();
        expect(find.byType(RecommendationsScreen), findsOneWidget);
        expect(find.text('Live Jadwal Cuci AC Kuartalan'), findsOneWidget);
        await tester.tap(find.byTooltip('Kembali'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'Guest tapping Favorite on ServiceDetailScreen routes to LoginScreen without hitting :8001',
      (tester) async {
        final harness = _LiveBackendHarness();
        await _pumpAuthenticatedLiveApp(tester, harness, asGuest: true);

        final homeNav = Navigator.of(tester.element(find.byType(CustomerHomeTab)));
        homeNav.pushNamed(RouteNames.serviceDetail('live-srv-1'));
        await tester.pumpAndSettle();
        expect(find.byType(ServiceDetailScreen), findsOneWidget);

        final reqCountBefore = harness.requests.length;
        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        final favCalls = harness.requests
            .skip(reqCountBefore)
            .where((r) => r.url.path.contains('/me/favorites'));
        expect(favCalls, isEmpty);
      },
    );

    testWidgets(
      'Removing active filter chips and clearing SelectedMerchantBanner re-fetch remote catalog',
      (tester) async {
        final harness = _LiveBackendHarness();
        final client = harness.buildClient();
        final catalog = DiscoveryCatalogController(
          apiService: DiscoveryApiService(httpClient: client),
          useRemoteApi: true,
        );
        addTearDown(catalog.dispose);

        await catalog.loadInitialCatalog();

        // ServicesCatalogScreen: tap active badge '4.5★+ ×' -> triggers GET /services
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ServicesCatalogScreen(
              catalogController: catalog,
              initialCriteria: const ServiceFilterCriteria(minRating: 4.5),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final svcCallsBefore = harness.requests
            .where((r) => r.url.path.endsWith('/services'))
            .length;
        await tester.tap(find.text('4.5★+ ×'));
        await tester.pumpAndSettle();
        final svcCallsAfter = harness.requests
            .where((r) => r.url.path.endsWith('/services'))
            .length;
        expect(svcCallsAfter, greaterThan(svcCallsBefore));

        // ProductsCatalogScreen: tap 'Stok Ready ×' then clear merchant banner -> triggers GET /products
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ProductsCatalogScreen(
              catalogController: catalog,
              initialMerchantId: 'live-mrc-1',
              initialCriteria: const ProductFilterCriteria(
                readyStockOnly: true,
                withinRadiusOnly: false,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final prdCallsBeforeChip = harness.requests
            .where((r) => r.url.path.endsWith('/products'))
            .length;
        await tester.tap(find.text('Stok Ready ×'));
        await tester.pumpAndSettle();
        final prdCallsAfterChip = harness.requests
            .where((r) => r.url.path.endsWith('/products'))
            .length;
        expect(prdCallsAfterChip, greaterThan(prdCallsBeforeChip));

        await tester.tap(find.byKey(const ValueKey('clear_merchant_filter')));
        await tester.pumpAndSettle();
        final prdCallsAfterClearMerchant = harness.requests
            .where((r) => r.url.path.endsWith('/products'))
            .length;
        expect(prdCallsAfterClearMerchant, greaterThan(prdCallsAfterChip));
      },
    );

    testWidgets(
      'CategoryDetailScreen switches active tab to PRODUK when live PRODUK category loads asynchronously',
      (tester) async {
        final harness = _LiveBackendHarness();
        final treeCompleter = Completer<http.Response>();
        final client = harness.buildClient(categoryTreeGate: treeCompleter);

        final catalog = DiscoveryCatalogController(
          apiService: DiscoveryApiService(httpClient: client),
          useRemoteApi: true,
        );
        addTearDown(catalog.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: CategoryDetailScreen(
              categoryId: 'live-cat-part',
              catalogController: catalog,
            ),
          ),
        );
        await tester.pump();

        treeCompleter.complete(
          _json({
            'success': true,
            'data': [
              {
                'code': 'PRODUK',
                'categories': [
                  {
                    'id': 'live-cat-part',
                    'name': 'Live Suku Cadang HVAC',
                    'description': 'Komponen resmi live backend',
                    'domain_id': 'sparepart',
                    'icon_name': 'package',
                    'subcategories': [],
                  },
                ],
              },
            ],
          }),
        );
        await tester.pumpAndSettle();

        expect(find.text('Live Suku Cadang HVAC'), findsWidgets);
        expect(find.text('Live Kapasitor 35uF Premium'), findsOneWidget);
      },
    );

    test(
      'Disposing DiscoveryCatalogController mid-flight during loadInitialCatalog does not throw',
      () async {
        final gate = Completer<http.Response>();
        final client = MockClient((_) => gate.future);
        final controller = DiscoveryCatalogController(
          apiService: DiscoveryApiService(httpClient: client),
          useRemoteApi: true,
        );

        final loadFuture = controller.loadInitialCatalog();
        controller.dispose();
        gate.complete(_json({'success': true, 'data': []}));
        await loadFuture;
        expect(controller.hasLoadedInitial, isFalse);
      },
    );

    testWidgets(
      'Searching "Kapasitor" on UnifiedSearchScreen and filtering ServicesCatalogScreen preserve global catalog on CustomerHomeTab',
      (tester) async {
        final harness = _LiveBackendHarness();
        await _pumpAuthenticatedLiveApp(tester, harness);

        final homeNav = Navigator.of(tester.element(find.byType(CustomerHomeTab)));

        // Verify global catalog is visible on Home before search
        await tester.scrollUntilVisible(
          find.text('Live Cuci AC Inverter Pro'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);

        // 1. Open UnifiedSearchScreen and search "Kapasitor" (remote /services returns empty [])
        homeNav.pushNamed(RouteNames.search);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, 'Kapasitor');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Live Kapasitor 35uF Premium'), findsOneWidget);

        // Pop back to Home -> CustomerHomeTab MUST still show full global service catalog!
        homeNav.popUntil((r) => r.isFirst);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerHomeTab), findsOneWidget);
        final homeTab = tester.widget<CustomerHomeTab>(find.byType(CustomerHomeTab));
        expect(
          homeTab.catalogController?.services.map((s) => s.id),
          contains('live-srv-1'),
        );
        await tester.scrollUntilVisible(
          find.text('Live Cuci AC Inverter Pro'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);

        // 2. Open ServicesCatalogScreen, search "Kapasitor" (empty result), then reset -> global service returns
        homeNav.pushNamed(RouteNames.services);
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Kapasitor');
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(find.text('Layanan Tidak Ditemukan'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);

        homeNav.popUntil((r) => r.isFirst);
        await tester.pumpAndSettle();
        expect(find.text('Live Cuci AC Inverter Pro'), findsOneWidget);
      },
    );
  });
}
