import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/services/after_sales_api_service.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/bookings/models/booking_wizard_prefill.dart';
import 'package:servio_mobile/features/bookings/models/booking_wizard_state.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_json_mappers.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues(<String, Object>{
      TokenStorage.tokenKey: 'live-audit-token',
    });
  });

  group('Superpowers Audit Gap Regression Fixes', () {
    testWidgets(
      'CustomerHomeTab displays live SPayWallet balance and AfterSales active warranties',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final location = LocationController();
        final cart = CartController();
        final spay = SPayWalletController(initialAvailableBalance: 750000);
        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/warranties')) {
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'id': 'wrm-live-1',
                    'order_id': 'uuid-ord-1',
                    'order_number': '#SRV-LIVE-1',
                    'item_title': 'Garansi Live AC',
                    'owner_org_id': 'prv-live-1',
                    'organization_name': 'Mitra Live',
                    'source_kind': 'SERVICE',
                    'status': 'ACTIVE',
                    'remaining_days': 29,
                    'expires_at': DateTime.now()
                        .add(const Duration(days: 29, hours: 12))
                        .toIso8601String(),
                    'quantity': 1,
                    'claimed_quantity': 0,
                  },
                ],
              }),
              200,
            );
          }
          return http.Response('{"success":true,"data":[]}', 200);
        });
        final afterSales = AfterSalesController(
          spayWalletController: spay,
          apiService: AfterSalesApiService(
            client: ApiClient(httpClient: mockHttp),
          ),
          canUseRemote: () => true,
        );
        await afterSales.syncFromRemote();
        final accountHub = AccountHubController();
        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
          spay.dispose();
          afterSales.dispose();
          accountHub.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: CustomerHomeTab(
                session: session,
                locationController: location,
                cartController: cart,
                spayWalletController: spay,
                afterSalesController: afterSales,
                accountHubController: accountHub,
                onOpenAiTab: () {},
                onOpenOrdersTab: () {},
                onOpenLocationPicker: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Rp 750.000'), findsOneWidget);
        expect(find.text('1 Aktif · Sisa 29 Hari'), findsOneWidget);
      },
    );

    test(
      'BookingWizardState & Prefill resolve live UUID service & provider from DiscoveryCatalogController',
      () {
        const liveUuidService = '9f0c1d2e-1111-4000-8000-000000000001';
        const liveUuidProvider = '9f0c1d2e-2222-4000-8000-000000000002';

        final catalog = DiscoveryCatalogController(
          apiService: DiscoveryApiService(),
          useRemoteApi: true,
        );
        final location = LocationController();
        final orderCtrl = ServiceOrderController();
        addTearDown(() {
          catalog.dispose();
          location.dispose();
          orderCtrl.dispose();
        });

        const liveService = ServiceItemModel(
          id: liveUuidService,
          categoryId: 'cat-ac',
          subcategoryId: 'sub-ac-cuci',
          domainId: 'ac',
          title: 'Cuci AC Live Backend',
          description: 'Service live UUID',
          providerId: liveUuidProvider,
          providerName: 'Bengkel Live Sejahtera',
          providerCity: 'Jakarta Selatan',
          minPrice: 85000,
          maxPrice: 120000,
          surveyFee: 0,
          surveyRequirement: SurveyRequirement.gratis,
          durationLabel: '60 Menit',
          rating: 4.9,
          completedJobs: 40,
          warrantyDays: 30,
          warrantyName: 'Garansi 30 Hari',
          warrantyCoverage: 'Kebocoran pasca cuci',
          warrantyExclusions: 'Kerusakan kompresor lama',
          warrantyTerms: 'Aktif otomatis',
          sopSteps: <String>['Cek tekanan', 'Cuci evaporator'],
          includedItems: <String>['Cuci indoor & outdoor'],
          excludedItems: <String>['Tambah freon'],
          customerRequirements: <String>['Akses listrik'],
          supportedCities: <String>['JKT-SELATAN'],
          serviceModes: <String>[ServiceExecutionModes.homeService],
          latitude: -6.2442,
          longitude: 106.7988,
          imageIconKey: 'ac',
        );

        final state = BookingWizardState.initial(
          serviceId: liveUuidService,
          providerId: liveUuidProvider,
          catalogServices: <ServiceItemModel>[liveService],
        );
        expect(state.selectedService?.id, liveUuidService);
        expect(state.selectedService?.title, 'Cuci AC Live Backend');
        expect(state.diagnosisFee, 0);

        final prefill = BookingWizardPrefill.build(
          orderController: orderCtrl,
          locationController: location,
          catalogController: catalog,
          serviceId: liveUuidService,
        );
        expect(prefill.selectedServiceId, liveUuidService);
      },
    );

    test('RouteNames.chatWith builds clean deep-link query params', () {
      final url = RouteNames.chatWith(
        partnerId: 'org-uuid-123',
        partnerName: 'Toko Sparepart Live',
        partnerRole: 'merchant',
        organizationId: 'org-uuid-123',
        orderId: 'ord-uuid-456',
      );
      final uri = Uri.parse(url);
      expect(uri.path, '/chat');
      expect(uri.queryParameters['partnerId'], 'org-uuid-123');
      expect(uri.queryParameters['partnerName'], 'Toko Sparepart Live');
      expect(uri.queryParameters['partnerRole'], 'merchant');
      expect(uri.queryParameters['organizationId'], 'org-uuid-123');
      expect(uri.queryParameters['orderId'], 'ord-uuid-456');
    });

    test(
      'AfterSalesRemoteSync.submitOrderReviewRemote uses exact GOODS vs SERVICE target IDs on UUID orders',
      () async {
        final capturedBodies = <Map<String, dynamic>>[];
        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/reviews') && req.method == 'POST') {
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            capturedBodies.add(body);
            return http.Response(
              jsonEncode(<String, dynamic>{
                'success': true,
                'data': <String, dynamic>{
                  'source_kind': body['source_kind'],
                  'source_order_id': body['source_order_id'],
                  'submitted_at': DateTime.now().toIso8601String(),
                  'entries': (body['ratings'] as List)
                      .map(
                        (r) => <String, dynamic>{
                          'target_type': (r as Map)['target_type'],
                          'target_id': r['target_id'],
                          'rating': r['rating'],
                          'text': r['text'] ?? '',
                        },
                      )
                      .toList(),
                },
              }),
              201,
            );
          }
          return http.Response('{"success":true,"data":[]}', 200);
        });

        final controller = AfterSalesController(
          apiService: AfterSalesApiService(
            client: ApiClient(httpClient: mockHttp),
          ),
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        // UUID 05A Goods order must send PRODUCT + MERCHANT without WORKER
        await controller.submitOrderReviewRemote(
          orderId: 'e1234567-0000-4000-8000-000000000099',
          isService: false,
          sourceItemId: 'prod-uuid-555',
          partnerId: 'merchant-org-uuid-777',
          workerId: 'should-be-ignored-for-goods',
          itemRating: 5,
          partnerRating: 4,
          technicianRating: 5,
          comment: 'Barang original mantap',
        );

        expect(capturedBodies.length, 1);
        final goodsPayload = capturedBodies.first;
        expect(goodsPayload['source_kind'], 'GOODS');
        final goodsRatings = goodsPayload['ratings'] as List;
        expect(goodsRatings.length, 2);
        expect(goodsRatings[0]['target_type'], 'PRODUCT');
        expect(goodsRatings[0]['target_id'], 'prod-uuid-555');
        expect(goodsRatings[1]['target_type'], 'MERCHANT');
        expect(goodsRatings[1]['target_id'], 'merchant-org-uuid-777');

        // UUID 05B Service order with workerId sends SERVICE + PROVIDER + WORKER
        await controller.submitOrderReviewRemote(
          orderId: 'f1234567-0000-4000-8000-000000000088',
          isService: true,
          sourceItemId: 'srv-uuid-111',
          partnerId: 'prov-org-uuid-222',
          workerId: 'worker-uuid-333',
          itemRating: 5,
          partnerRating: 5,
          technicianRating: 5,
          comment: 'Teknisi rapi dan bersih',
        );

        expect(capturedBodies.length, 2);
        final servicePayload = capturedBodies[1];
        expect(servicePayload['source_kind'], 'SERVICE');
        final serviceRatings = servicePayload['ratings'] as List;
        expect(serviceRatings.length, 3);
        expect(serviceRatings[0]['target_type'], 'SERVICE');
        expect(serviceRatings[0]['target_id'], 'srv-uuid-111');
        expect(serviceRatings[1]['target_type'], 'PROVIDER');
        expect(serviceRatings[1]['target_id'], 'prov-org-uuid-222');
        expect(serviceRatings[2]['target_type'], 'WORKER');
        expect(serviceRatings[2]['target_id'], 'worker-uuid-333');
      },
    );

    test('mapServiceOrder extracts workerId from assigned_worker payload', () {
      final order = mapServiceOrder(<String, dynamic>{
        'id': 'ord-uuid-1',
        'order_no': '#SRV-2026-900',
        'status': 'WORKER_OTW',
        'service_offering_id': 'srv-1',
        'provider_org_id': 'prv-1',
        'provider_name': 'Mitra AC',
        'assigned_worker': <String, dynamic>{
          'worker_id': 'wrk-uuid-999',
          'name': 'Teknisi Andi',
          'phone': '08123456789',
        },
      });

      expect(order.workerId, 'wrk-uuid-999');
      expect(order.workerName, 'Teknisi Andi');
    });
  });
}
