import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/screens/recommendations_screen.dart';
import 'package:servio_mobile/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/models/ai_diagnosis_models.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_structured_result_card.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/models/product_model.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

http.Response _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: const {'content-type': 'application/json'},
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('AiApiService', () {
    test(
      'diagnose posts JSON payload with Bearer token, parses structured response, and resolves relative media URLs',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-cust-123');

        final mockClient = MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.toString(), '${ApiConfig.aiBaseUrl}/diagnose');
          expect(request.headers['Authorization'], 'Bearer tok-cust-123');
          expect(request.headers.containsKey('X-Gateway-Key'), isFalse);

          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          expect(payload['sessionId'], 'diag-sess-1');
          expect(payload['message'], 'AC ruang tamu bunyi berisik');
          expect(payload['customerUserId'], 'usr-77');
          expect((payload['attachments'] as List).length, 1);

          return _jsonResponse({
            'ok': true,
            'sessionId': 'diag-sess-1',
            'fallbackNotice': 'Mode cadangan aktif sementara.',
            'userMessage': {
              'id': 'msg-u-1',
              'media': [
                {
                  'id': 'med-1',
                  'url': '/api/ai/media/med-1',
                },
              ],
            },
            'assistantMessage': {
              'id': 'msg-a-1',
              'contentText': 'Kompresor dan blower kotor.',
              'aiProvider': 'GEMINI',
              'structuredResponse': {
                'summary': 'Kompresor dan blower kotor.',
                'deviceCategory': 'AC Split Inverter',
                'urgency': 'HIGH',
                'causes': ['Debu menumpuk di blower'],
                'solutions': ['Cuci evaporator menyeluruh'],
                'safetyWarning': 'Matikan MCB AC sebelum cek filter.',
                'clarifyingQuestion': 'Apakah bunyi muncul saat outdoor menyala?',
                'quickReplies': ['Ya saat outdoor menyala'],
                'recommendedServices': [
                  {
                    'id': 'srv-live-900',
                    'title': 'Cuci & Kalibrasi AC Inverter',
                    'providerName': 'Sejuk Pro Live',
                    'providerOrgId': 'prv-live-1',
                    'minPriceIdr': 135000,
                    'maxPriceIdr': 220000,
                    'estimatedCostLabel': 'Rp 135.000 - Rp 220.000',
                    'durationLabel': '60 Menit',
                    'warrantyLabel': 'Garansi 30 Hari',
                    'primaryMediaUrl': '/api/v1/service-media/srv-900',
                  },
                ],
                'recommendedProducts': [
                  {
                    'id': 'prd-live-901',
                    'name': 'Kapasitor AC 30uF Original',
                    'brandName': 'Daikin',
                    'merchantName': 'Sparepart Utama',
                    'priceMinIdr': 95000,
                    'priceMaxIdr': 110000,
                    'totalStock': 12,
                    'variantSummary': '30uF / 450VAC',
                    'primaryMediaUrl': '/api/v1/product-media/prd-901',
                  },
                ],
              },
            },
          });
        });

        final service = AiApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        );

        final result = await service.diagnose(
          sessionId: 'diag-sess-1',
          message: 'AC ruang tamu bunyi berisik',
          customerUserId: 'usr-77',
          attachments: const [
            AiAttachmentItem(
              id: 'att-1',
              name: 'outdoor.jpg',
              type: AiAttachmentType.photo,
              base64Data: 'AAAA',
              mimeType: 'image/jpeg',
            ),
          ],
        );

        expect(result.sessionId, 'diag-sess-1');
        expect(result.messageId, 'msg-a-1');
        expect(result.fallbackNotice, 'Mode cadangan aktif sementara.');
        expect(
          result.userMediaUrls.single,
          '${ApiConfig.webBaseUrl}/api/ai/media/med-1',
        );
        expect(result.diagnosis.urgency, AiDiagnosisUrgency.high);
        expect(result.diagnosis.deviceCategory, 'AC Split Inverter');
        expect(result.diagnosis.recommendedServiceIds, ['srv-live-900']);
        expect(result.diagnosis.recommendedProductIds, ['prd-live-901']);
        expect(result.embeddedServices.single.title, 'Cuci & Kalibrasi AC Inverter');
        expect(
          result.embeddedProducts.single.media.first.urlOrKey,
          '${ApiConfig.webBaseUrl}/api/v1/product-media/prd-901',
        );
      },
    );

    test('sendFeedback posts UP/DOWN vote to /api/ai/feedback', () async {
      final tokenStorage = TokenStorage();
      await tokenStorage.saveToken('tok-fb-1');

      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.toString(), '${ApiConfig.aiBaseUrl}/feedback');
        expect(request.headers['Authorization'], 'Bearer tok-fb-1');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['sessionId'], 'diag-sess-2');
        expect(payload['messageId'], 'msg-a-2');
        expect(payload['feedback'], 'UP');
        return _jsonResponse({'ok': true});
      });

      final service = AiApiService(
        httpClient: mockClient,
        tokenStorage: tokenStorage,
      );
      final ok = await service.sendFeedback(
        sessionId: 'diag-sess-2',
        messageId: 'msg-a-2',
        feedback: AiFeedbackVote.up,
      );
      expect(ok, isTrue);
    });

    test(
      'fetchRecommendations uses GET without extra context and POST with context, sending Bearer token',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-rec-1');
        var callCount = 0;

        final mockClient = MockClient((request) async {
          callCount += 1;
          expect(request.headers['Authorization'], 'Bearer tok-rec-1');
          expect(request.headers.containsKey('X-Gateway-Key'), isFalse);

          if (callCount == 1) {
            expect(request.method, 'GET');
            expect(request.url.path, '/api/ai/recommendations');
            expect(request.url.queryParameters['city'], 'Jakarta');
            expect(request.url.queryParameters['limit'], '6');
            return _jsonResponse({
              'ok': true,
              'providerMode': 'RULE_FALLBACK',
              'items': [
                {
                  'id': 'rec-svc-1',
                  'assetName': 'AC Split',
                  'title': 'Cuci AC Rutin',
                  'rationale': 'Hemat energi hingga 15%.',
                  'estimatedSavingsIdr': 75000,
                  'linkedServiceId': 'srv-live-ac',
                  'linkedProductId': null,
                  'targetType': 'SERVICE',
                  'category': 'Pendingin',
                  'feedback': null,
                },
              ],
            });
          }

          expect(request.method, 'POST');
          expect(request.url.toString(), '${ApiConfig.aiBaseUrl}/recommendations');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['symptoms'], 'AC menetes');
          expect(body['favoriteTargetIds'], ['prd-live-2']);
          return _jsonResponse({
            'ok': true,
            'providerMode': 'GEMINI',
            'items': [
              {
                'id': 'rec-prd-2',
                'assetName': 'Filter Udara',
                'title': 'Ganti Filter HEPA AC',
                'rationale': 'Mencegah bau apek.',
                'estimatedSavingsIdr': 45000,
                'linkedServiceId': null,
                'linkedProductId': 'prd-live-2',
                'targetType': 'PRODUCT',
                'category': 'Suku Cadang',
                'feedback': true,
              },
            ],
          });
        });

        final service = AiApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        );

        final getItems = await service.fetchRecommendations(city: 'Jakarta');
        expect(getItems.single.id, 'rec-svc-1');
        expect(getItems.single.targetType, 'SERVICE');
        expect(getItems.single.linkedServiceId, 'srv-live-ac');

        final postResult = await service.fetchRecommendationsResult(
          symptoms: 'AC menetes',
          favoriteTargetIds: const ['prd-live-2'],
        );
        expect(postResult.providerMode, 'GEMINI');
        expect(postResult.items.single.id, 'rec-prd-2');
        expect(postResult.items.single.targetType, 'PRODUCT');
        expect(postResult.items.single.linkedProductId, 'prd-live-2');
        expect(postResult.items.single.feedback, isTrue);
      },
    );

    test(
      'sendRecommendationFeedback posts recommendationId and isHelpful with Bearer token',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-rec-fb');

        final mockClient = MockClient((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.toString(),
            '${ApiConfig.aiBaseUrl}/recommendations/feedback',
          );
          expect(request.headers['Authorization'], 'Bearer tok-rec-fb');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['recommendationId'], 'rec-svc-1');
          expect(body['isHelpful'], isFalse);
          return _jsonResponse({'ok': true});
        });

        final service = AiApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        );
        final ok = await service.sendRecommendationFeedback(
          recommendationId: 'rec-svc-1',
          isHelpful: false,
        );
        expect(ok, isTrue);
      },
    );
  });

  group('AiDiagnosisController & AiStructuredResultCard live integration', () {
    test(
      'AiDiagnosisController uses live AiApiService, keeps sessionId, posts feedback, and falls back on network error',
      () async {
        var shouldFail = false;
        var feedbackPosted = false;

        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/feedback')) {
            feedbackPosted = true;
            return _jsonResponse({'ok': true});
          }
          if (shouldFail) {
            throw http.ClientException('Connection refused');
          }
          return _jsonResponse({
            'ok': true,
            'sessionId': 'live-sess-42',
            'fallbackNotice': 'Menggunakan model cadangan.',
            'assistantMessage': {
              'id': 'msg-live-a1',
              'contentText': 'Analisa live berhasil.',
              'structuredResponse': {
                'summary': 'Analisa live berhasil.',
                'deviceCategory': 'Instalasi Listrik',
                'urgency': 'MEDIUM',
                'causes': ['MCB lemah'],
                'solutions': ['Cek panel'],
                'quickReplies': ['Lanjut cek'],
                'recommendedServiceIds': ['srv-listrik-mcb'],
                'recommendedProductIds': ['prd-mcb-schneider'],
              },
            },
          });
        });

        final aiService = AiApiService(httpClient: mockClient);
        final controller = AiDiagnosisController(
          aiService: aiService,
          canUseRemote: () => true,
          customerIdProvider: () => 'cust-42',
          thinkingDelay: Duration.zero,
        );
        addTearDown(controller.dispose);

        await controller.sendMessage('MCB sering turun');
        expect(controller.activeSessionId, 'live-sess-42');
        expect(controller.fallbackNotice, 'Menggunakan model cadangan.');
        expect(controller.remoteErrorMessage, isNull);
        final aiMsg = controller.messages.last;
        expect(aiMsg.id, 'msg-live-a1');
        expect(aiMsg.diagnosis?.deviceCategory, 'Instalasi Listrik');

        controller.toggleFeedback('msg-live-a1', AiFeedbackVote.up);
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(feedbackPosted, isTrue);

        shouldFail = true;
        await controller.sendMessage('AC tidak dingin');
        expect(controller.remoteErrorMessage, isNotNull);
        expect(controller.messages.last.diagnosis, isNull);
        expect(controller.messages.last.text, contains('server AI terputus'));
      },
    );

    testWidgets(
      'AiStructuredResultCard resolves live DiscoveryCatalogController service and product IDs not in Mock data',
      (tester) async {
        final discoveryMockClient = MockClient((request) async {
          if (request.url.path.endsWith('/categories/tree')) {
            return _jsonResponse({'success': true, 'data': []});
          }
          if (request.url.path.endsWith('/services')) {
            return _jsonResponse({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'srv-live-ac-99',
                    'display_name': 'Overhaul AC Sentral Live',
                    'description': 'Servis lengkap live.',
                    'provider': {
                      'organization_id': 'prv-live-1',
                      'store_name': 'Bengkel Udara Live',
                      'office_city': 'Bandung',
                    },
                    'pricing': {
                      'min_price_idr': 250000,
                      'max_price_idr': 400000,
                    },
                  },
                ],
              },
            });
          }
          if (request.url.path.endsWith('/products')) {
            return _jsonResponse({
              'success': true,
              'data': [
                {
                  'id': 'prd-live-cap-88',
                  'name': 'Kapasitor Kompresor Live 45uF',
                  'brand_name': 'Panasonic',
                  'merchant': {
                    'organization_id': 'mrc-live-1',
                    'store_name': 'Toko Dingin Live',
                    'city': 'Bandung',
                  },
                  'variants': [
                    {
                      'id': 'var-88',
                      'name': '45uF',
                      'price_idr': 89000,
                      'stock': 10,
                    },
                  ],
                },
              ],
            });
          }
          return _jsonResponse({'data': {}});
        });

        final catalogController = DiscoveryCatalogController(
          apiService: DiscoveryApiService(httpClient: discoveryMockClient),
          useRemoteApi: true,
        );
        addTearDown(catalogController.dispose);
        await catalogController.loadInitialCatalog();

        ServiceItemModel? tappedService;
        ProductItemModel? tappedProduct;

        const diagnosis = AiStructuredDiagnosis(
          deviceCategory: 'AC Sentral',
          urgency: AiDiagnosisUrgency.medium,
          summary: 'Perlu overhaul dan penggantian kapasitor.',
          causes: ['Kapasitor lemah'],
          solutions: ['Overhaul unit'],
          quickReplies: ['Jadwalkan survei'],
          recommendedServiceIds: ['srv-live-ac-99'],
          recommendedProductIds: ['prd-live-cap-88'],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: AiStructuredResultCard(
                  diagnosis: diagnosis,
                  catalogController: catalogController,
                  onQuickReplyTap: (_) {},
                  onServiceTap: (s) => tappedService = s,
                  onProductTap: (p) => tappedProduct = p,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final svcFinder = find.byKey(const ValueKey('ai_rec_service_srv-live-ac-99'));
        final prdFinder = find.byKey(const ValueKey('ai_rec_product_prd-live-cap-88'));
        expect(svcFinder, findsOneWidget);
        expect(prdFinder, findsOneWidget);
        expect(find.text('Overhaul AC Sentral Live'), findsOneWidget);
        expect(find.text('Kapasitor Kompresor Live 45uF'), findsOneWidget);

        await tester.tap(svcFinder);
        await tester.tap(prdFinder);
        expect(tappedService?.id, 'srv-live-ac-99');
        expect(tappedProduct?.id, 'prd-live-cap-88');
      },
    );
  });

  group('AccountHubController & RecommendationsScreen live integration', () {
    testWidgets(
      'RecommendationsScreen loads live recommendations, syncs feedback, and routes PRODUCT vs SERVICE items',
      (tester) async {
        var feedbackCalls = 0;
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/recommendations/feedback')) {
            feedbackCalls += 1;
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['recommendationId'], 'rec-live-prd-1');
            expect(body['isHelpful'], isTrue);
            return _jsonResponse({'ok': true});
          }
          return _jsonResponse({
            'ok': true,
            'providerMode': 'GEMINI',
            'items': [
              {
                'id': 'rec-live-prd-1',
                'assetName': 'Filter AC',
                'title': 'Ganti Filter Carbon AC Split',
                'rationale': 'Menjaga aliran udara bersih dan hemat listrik.',
                'estimatedSavingsIdr': 60000,
                'linkedServiceId': null,
                'linkedProductId': 'prd-filter-ac',
                'targetType': 'PRODUCT',
                'category': 'Suku Cadang',
                'feedback': null,
              },
              {
                'id': 'rec-live-svc-2',
                'assetName': 'Panel Listrik',
                'title': 'Audit Grounding & MCB Rumah',
                'rationale': 'Mencegah korsleting saat beban puncak.',
                'estimatedSavingsIdr': 120000,
                'linkedServiceId': 'srv-listrik-mcb',
                'linkedProductId': null,
                'targetType': 'SERVICE',
                'category': 'Kelistrikan',
                'feedback': null,
              },
            ],
          });
        });

        final accountController = AccountHubController(
          aiService: AiApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(accountController.dispose);

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              if (settings.name != null) pushedRoutes.add(settings.name!);
              return MaterialPageRoute<void>(
                builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
              );
            },
            home: RecommendationsScreen(controller: accountController),
          ),
        );
        await tester.pumpAndSettle();

        expect(accountController.recommendationProviderMode, 'GEMINI');
        expect(find.text('Ganti Filter Carbon AC Split'), findsOneWidget);
        expect(find.text('Audit Grounding & MCB Rumah'), findsOneWidget);

        await tester.tap(find.byTooltip('Bermanfaat').first);
        await tester.pumpAndSettle();
        expect(feedbackCalls, 1);
        expect(accountController.recommendations.first.feedback, isTrue);

        await tester.tap(find.text('Lihat Suku Cadang').first);
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.productDetail('prd-filter-ac')));
      },
    );

    testWidgets(
      'RecommendationsScreen displays retry banner on live error without injecting mock recommendations',
      (tester) async {
        final mockClient = MockClient((_) async {
          return http.Response('{"message":"Server AI sibuk"}', 503);
        });

        final accountController = AccountHubController(
          aiService: AiApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(accountController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: RecommendationsScreen(controller: accountController),
          ),
        );
        await tester.pumpAndSettle();

        expect(accountController.recommendationsError, isNotNull);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(accountController.recommendations, isEmpty);
      },
    );

    testWidgets(
      'RecommendationsScreen Coba Lagi retries load and setRecommendationFeedbackRemote syncs remote vote',
      (tester) async {
        var attempt = 0;
        var remoteFbCount = 0;
        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/recommendations/feedback')) {
            remoteFbCount += 1;
            return _jsonResponse({'ok': true});
          }
          attempt += 1;
          if (attempt == 1) {
            return http.Response('{"message":"Timeout sementara"}', 504);
          }
          return _jsonResponse({
            'ok': true,
            'providerMode': 'RULE_FALLBACK',
            'items': [
              {
                'id': 'rec-retry-1',
                'assetName': 'Pompa Air',
                'title': 'Cek Seal Pompa Air Rumah',
                'rationale': 'Menghindari kebocoran dinamo.',
                'estimatedSavingsIdr': 90000,
                'linkedServiceId': 'srv-pompa-air',
                'linkedProductId': null,
                'targetType': 'SERVICE',
                'category': 'Plumbing',
                'feedback': null,
              },
            ],
          });
        });

        final accountController = AccountHubController(
          aiService: AiApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(accountController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: RecommendationsScreen(controller: accountController),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Coba Lagi'), findsOneWidget);
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(accountController.recommendationsError, isNull);
        expect(find.text('Cek Seal Pompa Air Rumah'), findsOneWidget);

        await accountController.setRecommendationFeedbackRemote(
          'rec-retry-1',
          false,
        );
        expect(remoteFbCount, 1);
        expect(accountController.recommendations.first.feedback, isFalse);
      },
    );

    testWidgets(
      'AiDiscoveryTab surfaces fallbackNotice banner and passes catalogController to structured cards',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final aiClient = MockClient((request) async {
          return _jsonResponse({
            'ok': true,
            'sessionId': 'tab-sess-1',
            'fallbackNotice': 'Mode AI cadangan aktif.',
            'assistantMessage': {
              'id': 'msg-tab-1',
              'contentText': 'Hasil analisa tab.',
              'structuredResponse': {
                'summary': 'Hasil analisa tab.',
                'deviceCategory': 'AC Split',
                'urgency': 'ROUTINE',
                'causes': ['Debu filter'],
                'solutions': ['Bersihkan filter'],
                'quickReplies': ['Pesan cuci AC'],
                'recommendedServices': [
                  {
                    'id': 'srv-cuci-ac',
                    'title': 'Cuci AC Split & Cek Freon',
                    'providerName': 'Sejuk Jaya',
                    'providerOrgId': 'prv-1',
                    'minPriceIdr': 100000,
                    'maxPriceIdr': 150000,
                  },
                ],
                'recommendedProducts': [],
              },
            },
          });
        });

        final aiController = AiDiagnosisController(
          aiService: AiApiService(httpClient: aiClient),
          canUseRemote: () => true,
          thinkingDelay: Duration.zero,
        );
        final catalogController = createSeededDiscoveryController();
        addTearDown(() {
          session.dispose();
          aiController.dispose();
          catalogController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: AiDiscoveryTab(
                session: session,
                controller: aiController,
                catalogController: catalogController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('ai_composer_text_field')),
          'AC berdebu',
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('ai_send_button')));
        await tester.pumpAndSettle();

        expect(find.text('Mode AI cadangan aktif.'), findsOneWidget);
        expect(find.byKey(const ValueKey('ai_rec_service_srv-cuci-ac')), findsOneWidget);
      },
    );
  });
}
