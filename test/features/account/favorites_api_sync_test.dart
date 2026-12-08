import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/account/screens/favorites_screen.dart';
import 'package:servio_mobile/features/account/services/favorites_api_service.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/service_detail_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_account_features.dart';
import '../../fixtures/test_seeded_controllers.dart';

http.Response _jsonResponse(Map<String, dynamic> body, {int status = 200}) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: const {'content-type': 'application/json'},
  );
}

Widget _wrapTest({
  required Widget child,
  List<String>? pushedRoutes,
  RouteFactory? onGenerateRoute,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    onGenerateRoute:
        onGenerateRoute ??
        (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              body: Text('Dest: ${settings.name ?? ''}'),
            ),
          );
        },
    home: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('FavoriteItemModel & FavoritesApiService', () {
    test('parses backend snake_case favorite payload defensively', () {
      final serviceFav = FavoriteItemModel.fromBackendJson({
        'id': 'fav-uuid-1',
        'target_type': 'SERVICE',
        'target_id': 'srv-cuci-ac',
        'is_service': true,
        'title': 'Cuci AC Split & Inverter',
        'partner_name': 'Sejuk Jaya Teknik',
        'price_idr': 120000,
        'rating': 4.9,
        'default_mode': 'HOME_SERVICE',
        'technician_name': 'Ahmad Teknisi',
        'last_booked_date': '22 Nov 2026',
      });

      expect(serviceFav.id, 'fav-uuid-1');
      expect(serviceFav.targetType, 'SERVICE');
      expect(serviceFav.targetId, 'srv-cuci-ac');
      expect(serviceFav.isService, isTrue);
      expect(serviceFav.priceIdr, 120000);
      expect(serviceFav.rating, 4.9);
      expect(serviceFav.technicianName, 'Ahmad Teknisi');

      final productFav = FavoriteItemModel.fromBackendJson({
        'id': 'fav-uuid-2',
        'target_type': 'PRODUCT',
        'target_id': 'prd-freon-r32',
        'title': 'Freon R32',
        'partner_name': null,
        'price_idr': '340000',
        'rating': null,
      });

      expect(productFav.targetType, 'PRODUCT');
      expect(productFav.isService, isFalse);
      expect(productFav.priceIdr, 340000);
      expect(productFav.rating, 0.0);
    });

    test(
      'listFavorites, saveFavorite, toggleFavorite, and removeFavorite send Bearer auth without X-Gateway-Key',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-fav-123');
        final requests = <http.Request>[];

        final mockClient = MockClient((request) async {
          requests.add(request);
          expect(request.headers['Authorization'], 'Bearer tok-fav-123');
          expect(request.headers.containsKey('X-Gateway-Key'), isFalse);

          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/favorites')) {
            expect(request.url.queryParameters['target_type'], 'SERVICE');
            return _jsonResponse({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'fav-srv-1',
                    'target_type': 'SERVICE',
                    'target_id': 'srv-cuci-ac',
                    'is_service': true,
                    'title': 'Cuci AC Split',
                    'partner_name': 'Sejuk Jaya Teknik',
                    'price_idr': 120000,
                    'rating': 4.9,
                    'default_mode': 'HOME_SERVICE',
                  },
                ],
              },
            });
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/favorites')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['target_type'], 'PRODUCT');
            expect(body['target_id'], 'prd-freon-r32');
            return _jsonResponse({
              'success': true,
              'data': {
                'favorite': {
                  'id': 'fav-prd-1',
                  'target_type': 'PRODUCT',
                  'target_id': 'prd-freon-r32',
                  'is_service': false,
                  'title': 'Freon R32',
                  'partner_name': 'Sentra HVAC',
                  'price_idr': 340000,
                  'rating': 4.8,
                },
              },
            }, status: 201);
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/favorites/toggle')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['target_id'] == 'srv-listrik-mcb') {
              return _jsonResponse({
                'success': true,
                'data': {
                  'favorited': true,
                  'favorite': {
                    'id': 'fav-srv-2',
                    'target_type': 'SERVICE',
                    'target_id': 'srv-listrik-mcb',
                    'is_service': true,
                    'title': 'Perbaikan MCB Listrik',
                    'partner_name': 'Voltase Aman',
                    'price_idr': 150000,
                    'rating': 4.9,
                  },
                },
              }, status: 201);
            }
            return _jsonResponse({
              'success': true,
              'data': {'favorited': false, 'favorite': null},
            });
          }

          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/me/favorites/srv-cuci-ac')) {
            expect(request.url.queryParameters['target_type'], 'SERVICE');
            return _jsonResponse({
              'success': true,
              'data': {'deleted': true},
            });
          }

          return _jsonResponse({'success': false}, status: 404);
        });

        final service = FavoritesApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
          baseUrl: ApiConfig.buildBaseUrl(8001, host: '127.0.0.1'),
        );

        final list = await service.listFavorites(targetType: 'service');
        expect(list, hasLength(1));
        expect(list.first.targetId, 'srv-cuci-ac');

        final saved = await service.saveFavorite(
          targetType: 'PRODUCT',
          targetId: 'prd-freon-r32',
          title: 'Freon R32',
          partnerName: 'Sentra HVAC',
          priceIdr: 340000,
          rating: 4.8,
        );
        expect(saved.id, 'fav-prd-1');
        expect(saved.isService, isFalse);

        final toggledOn = await service.toggleFavorite(
          targetType: 'SERVICE',
          targetId: 'srv-listrik-mcb',
          title: 'Perbaikan MCB Listrik',
          partnerName: 'Voltase Aman',
          priceIdr: 150000,
          rating: 4.9,
        );
        expect(toggledOn.favorited, isTrue);
        expect(toggledOn.favorite?.id, 'fav-srv-2');

        final toggledOff = await service.toggleFavorite(
          targetType: 'SERVICE',
          targetId: 'srv-cuci-ac',
          title: 'Cuci AC Split',
        );
        expect(toggledOff.favorited, isFalse);
        expect(toggledOff.favorite, isNull);

        await service.removeFavorite('srv-cuci-ac', targetType: 'SERVICE');
        expect(requests, hasLength(5));
      },
    );
  });

  group('AccountHubController Favorites Sync & Disposal Safety', () {
    test(
      'loadFavorites, toggleFavorite, and removeFavoriteRemote rollback cleanly on API error',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-cust-1');
        var failNextMutation = false;

        final mockClient = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/favorites')) {
            return _jsonResponse({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'fav-remote-1',
                    'target_type': 'SERVICE',
                    'target_id': 'srv-cuci-ac',
                    'is_service': true,
                    'title': 'Cuci AC Split Live',
                    'partner_name': 'Sejuk Jaya Teknik',
                    'price_idr': 125000,
                    'rating': 4.9,
                  },
                ],
              },
            });
          }

          if (failNextMutation) {
            return _jsonResponse({
              'success': false,
              'error': {'code': 'SERVER_ERROR', 'message': 'Server sibuk'},
            }, status: 500);
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/favorites/toggle')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return _jsonResponse({
              'success': true,
              'data': {
                'favorited': true,
                'favorite': {
                  'id': 'fav-remote-2',
                  'target_type': body['target_type'],
                  'target_id': body['target_id'],
                  'is_service': body['target_type'] == 'SERVICE',
                  'title': body['title'],
                  'partner_name': body['partner_name'],
                  'price_idr': body['price_idr'],
                  'rating': body['rating'],
                },
              },
            }, status: 201);
          }

          if (request.method == 'DELETE') {
            return _jsonResponse({
              'success': true,
              'data': {'deleted': true},
            });
          }

          return _jsonResponse({'success': false}, status: 404);
        });

        final favService = FavoritesApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        );
        final controller = AccountHubController(
          favoritesService: favService,
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        await controller.loadFavorites();
        expect(controller.favorites, hasLength(1));
        expect(controller.favorites.first.title, 'Cuci AC Split Live');
        expect(
          controller.isTargetFavorited('srv-cuci-ac', isService: true),
          isTrue,
        );

        // Toggle on a new product
        final added = await controller.toggleFavorite(
          targetType: 'PRODUCT',
          targetId: 'prd-mcb-schneider',
          title: 'MCB Schneider 1 Phase',
          partnerName: 'Panel Listrik',
          priceIdr: 78000,
          rating: 4.9,
        );
        expect(added, isTrue);
        expect(controller.favorites, hasLength(2));
        expect(
          controller.isTargetFavorited('prd-mcb-schneider', isService: false),
          isTrue,
        );

        // Rollback toggle on error
        failNextMutation = true;
        final afterFailedToggle = await controller.toggleFavorite(
          targetType: 'PRODUCT',
          targetId: 'prd-mcb-schneider',
          title: 'MCB Schneider 1 Phase',
        );
        expect(afterFailedToggle, isTrue);
        expect(controller.favoritesError, 'Server sibuk');
        expect(controller.favorites, hasLength(2));

        // Rollback removeFavoriteRemote on error
        final removedFailed = await controller.removeFavoriteRemote(
          'fav-remote-1',
        );
        expect(removedFailed, isFalse);
        expect(controller.favorites, hasLength(2));

        // Succeed removeFavoriteRemote when server recovers
        failNextMutation = false;
        final removedOk = await controller.removeFavoriteRemote('fav-remote-1');
        expect(removedOk, isTrue);
        expect(controller.favorites, hasLength(1));
        expect(controller.favorites.single.targetId, 'prd-mcb-schneider');
      },
    );

    test(
      'disposing AccountHubController mid-flight during loadRecommendations or loadFavorites never throws FlutterError',
      () async {
        final recCompleter = Completer<http.Response>();
        final favCompleter = Completer<http.Response>();

        final mockClient = MockClient((request) async {
          if (request.url.path.contains('/recommendations')) {
            return recCompleter.future;
          }
          if (request.url.path.contains('/me/favorites')) {
            return favCompleter.future;
          }
          return _jsonResponse({'ok': true});
        });

        final controller = AccountHubController(
          aiService: AiApiService(httpClient: mockClient),
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );

        final recFuture = controller.loadRecommendations(city: 'Jakarta');
        final favFuture = controller.loadFavorites();

        // Dispose immediately while both async requests are still pending
        controller.dispose();

        recCompleter.complete(
          _jsonResponse({
            'ok': true,
            'providerMode': 'GEMINI',
            'items': [
              {
                'id': 'rec-late',
                'assetName': 'AC Split',
                'title': 'Cuci Rutin',
                'rationale': 'Efisien',
                'estimatedSavingsIdr': 100000,
                'linkedServiceId': 'srv-cuci-ac',
              },
            ],
          }),
        );
        favCompleter.complete(
          _jsonResponse({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'fav-late',
                  'target_type': 'SERVICE',
                  'target_id': 'srv-cuci-ac',
                  'is_service': true,
                  'title': 'Cuci AC',
                  'partner_name': 'Mitra',
                  'price_idr': 100000,
                  'rating': 4.8,
                },
              ],
            },
          }),
        );

        await Future.wait<void>([recFuture, favFuture]);
      },
    );

    test(
      'double-tap toggleFavorite on same target while first is in flight fires only 1 HTTP request',
      () async {
        final completer = Completer<http.Response>();
        var toggleCalls = 0;

        final mockClient = MockClient((request) async {
          if (request.url.path.endsWith('/me/favorites/toggle')) {
            toggleCalls++;
            return completer.future;
          }
          return _jsonResponse({'success': false}, status: 404);
        });

        final controller = AccountHubController(
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        final first = controller.toggleFavorite(
          targetType: 'SERVICE',
          targetId: 'srv-double-tap',
          title: 'Servis Double Tap',
        );
        final second = controller.toggleFavorite(
          targetType: 'SERVICE',
          targetId: 'srv-double-tap',
          title: 'Servis Double Tap',
        );

        await Future<void>.delayed(Duration.zero);
        expect(toggleCalls, 1);

        completer.complete(
          _jsonResponse({
            'success': true,
            'data': {
              'favorited': true,
              'favorite': {
                'id': 'fav-dt-1',
                'target_type': 'SERVICE',
                'target_id': 'srv-double-tap',
                'is_service': true,
                'title': 'Servis Double Tap',
                'partner_name': 'Mitra',
                'price_idr': 100000,
                'rating': 4.8,
              },
            },
          }, status: 201),
        );

        final results = await Future.wait([first, second]);
        expect(results, [true, true]);
        await Future<void>.delayed(Duration.zero);
        expect(toggleCalls, 1);
        expect(
          controller.isTargetFavorited('srv-double-tap', isService: true),
          isTrue,
        );
      },
    );

    test(
      'failed toggleFavorite for item A while item B succeeds concurrently rolls back only item A and preserves item B',
      () async {
        final completerA = Completer<http.Response>();
        final completerB = Completer<http.Response>();

        final mockClient = MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (body['target_id'] == 'srv-item-a') {
            return completerA.future;
          }
          if (body['target_id'] == 'prd-item-b') {
            return completerB.future;
          }
          return _jsonResponse({'success': false}, status: 404);
        });

        final controller = AccountHubController(
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        final futureA = controller.toggleFavorite(
          targetType: 'SERVICE',
          targetId: 'srv-item-a',
          title: 'Item A',
        );
        final futureB = controller.toggleFavorite(
          targetType: 'PRODUCT',
          targetId: 'prd-item-b',
          title: 'Item B',
        );

        // Item B succeeds first
        completerB.complete(
          _jsonResponse({
            'success': true,
            'data': {
              'favorited': true,
              'favorite': {
                'id': 'fav-b-uuid',
                'target_type': 'PRODUCT',
                'target_id': 'prd-item-b',
                'is_service': false,
                'title': 'Item B',
                'partner_name': 'Toko B',
                'price_idr': 50000,
                'rating': 4.9,
              },
            },
          }, status: 201),
        );
        expect(await futureB, isTrue);

        // Item A fails after B already committed
        completerA.complete(
          _jsonResponse({
            'success': false,
            'error': {'code': 'ERR_A', 'message': 'Gagal A'},
          }, status: 500),
        );
        expect(await futureA, isFalse);

        expect(
          controller.isTargetFavorited('srv-item-a', isService: true),
          isFalse,
        );
        expect(
          controller.isTargetFavorited('prd-item-b', isService: false),
          isTrue,
        );
        expect(
          controller.favorites.any((f) => f.id == 'fav-b-uuid'),
          isTrue,
        );
      },
    );

    test(
      'earlier in-flight loadFavorites resolving after toggleFavorite does not overwrite mutated list',
      () async {
        final loadCompleter = Completer<http.Response>();

        final mockClient = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/favorites')) {
            return loadCompleter.future;
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/favorites/toggle')) {
            return _jsonResponse({
              'success': true,
              'data': {
                'favorited': true,
                'favorite': {
                  'id': 'fav-newer-1',
                  'target_type': 'PRODUCT',
                  'target_id': 'prd-newer',
                  'is_service': false,
                  'title': 'Produk Baru',
                  'partner_name': 'Toko Baru',
                  'price_idr': 75000,
                  'rating': 5.0,
                },
              },
            }, status: 201);
          }
          return _jsonResponse({'success': false}, status: 404);
        });

        final controller = AccountHubController(
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        final loadFuture = controller.loadFavorites();
        final toggled = await controller.toggleFavorite(
          targetType: 'PRODUCT',
          targetId: 'prd-newer',
          title: 'Produk Baru',
        );
        expect(toggled, isTrue);

        // Now stale initial load resolves with an empty list
        loadCompleter.complete(
          _jsonResponse({
            'success': true,
            'data': {'items': <dynamic>[]},
          }),
        );
        await loadFuture;

        expect(
          controller.isTargetFavorited('prd-newer', isService: false),
          isTrue,
        );
        expect(
          controller.favorites.any((f) => f.id == 'fav-newer-1'),
          isTrue,
        );
        expect(controller.isLoadingFavorites, isFalse);
      },
    );
  });

  group('FavoritesScreen & Detail Screen Heart Sync Widgets', () {
    testWidgets(
      'ServiceDetailScreen & ProductDetailScreen toggle heart into AccountHubController and persist to FavoritesScreen',
      (tester) async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('tok-widget-sync');
        final remoteRows = <Map<String, dynamic>>[];

        final mockClient = MockClient((request) async {
          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/favorites')) {
            return _jsonResponse({
              'success': true,
              'data': {'items': remoteRows},
            });
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/favorites/toggle')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            final existingIdx = remoteRows.indexWhere(
              (r) =>
                  r['target_type'] == body['target_type'] &&
                  r['target_id'] == body['target_id'],
            );
            if (existingIdx >= 0) {
              remoteRows.removeAt(existingIdx);
              return _jsonResponse({
                'success': true,
                'data': {'favorited': false, 'favorite': null},
              });
            }
            final row = {
              'id': 'fav-${remoteRows.length + 1}',
              'target_type': body['target_type'],
              'target_id': body['target_id'],
              'is_service': body['target_type'] == 'SERVICE',
              'title': body['title'],
              'partner_name': body['partner_name'],
              'price_idr': body['price_idr'],
              'rating': body['rating'],
              'default_mode': body['default_mode'],
            };
            remoteRows.insert(0, row);
            return _jsonResponse({
              'success': true,
              'data': {'favorited': true, 'favorite': row},
            }, status: 201);
          }

          return _jsonResponse({'success': false}, status: 404);
        });

        final accountController = AccountHubController(
          favoritesService: FavoritesApiService(
            httpClient: mockClient,
            tokenStorage: tokenStorage,
          ),
          canUseRemote: () => true,
        );
        await accountController.loadFavorites();

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final location = createSeededLocationController();
        final cart = CartController();
        final catalog = createSeededDiscoveryController();
        addTearDown(() {
          accountController.dispose();
          session.dispose();
          location.dispose();
          cart.dispose();
          catalog.dispose();
        });

        // 1) Toggle heart on ServiceDetailScreen
        await tester.pumpWidget(
          _wrapTest(
            child: ServiceDetailScreen(
              serviceId: 'srv-cuci-ac',
              session: session,
              locationController: location,
              cartController: cart,
              catalogController: catalog,
              accountController: accountController,
              isGuest: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(PhosphorIconsRegular.heart), findsOneWidget);
        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();
        expect(find.byIcon(PhosphorIconsFill.heart), findsOneWidget);
        expect(
          accountController.isTargetFavorited('srv-cuci-ac', isService: true),
          isTrue,
        );

        // 2) Toggle heart on ProductDetailScreen
        await tester.pumpWidget(
          _wrapTest(
            child: ProductDetailScreen(
              productId: 'prd-freon-r32',
              session: session,
              locationController: location,
              cartController: cart,
              catalogController: catalog,
              accountController: accountController,
              isGuest: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();
        expect(
          accountController.isTargetFavorited(
            'prd-freon-r32',
            isService: false,
          ),
          isTrue,
        );

        // 3) Render FavoritesScreen and verify both synced favorites appear & route cleanly
        final pushedRoutes = <String>[];
        await tester.pumpWidget(
          _wrapTest(
            pushedRoutes: pushedRoutes,
            child: FavoritesScreen(controller: accountController),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Freon R32 Eco Refrigerant Murni 99.9%'),
          findsOneWidget,
        );
        expect(find.text('Cuci AC Split & Cek Tekanan Freon'), findsOneWidget);

        await tester.tap(find.text('Freon R32 Eco Refrigerant Murni 99.9%'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.productDetail('prd-freon-r32')));
      },
    );

    testWidgets(
      'FavoritesScreen routes service favorite card tap to /services/:id and renders safely at 360px 1.3x Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final accountController = createSeededAccountHubController();
        addTearDown(accountController.dispose);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            onGenerateRoute: (settings) {
              if (settings.name != null) {
                pushedRoutes.add(settings.name!);
              }
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => Scaffold(body: Text('Dest: ${settings.name}')),
              );
            },
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 740),
                textScaler: TextScaler.linear(1.3),
              ),
              child: FavoritesScreen(controller: accountController),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Cuci AC Split & Cek Tekanan Freon'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.serviceDetail('srv-cuci-ac')));
      },
    );

    testWidgets(
      'Guest tapping Favorite on ServiceDetailScreen and ProductDetailScreen calls onRequireAuth without hitting :8001',
      (tester) async {
        var httpCalls = 0;
        final mockClient = MockClient((request) async {
          httpCalls++;
          return _jsonResponse({'success': false}, status: 401);
        });

        final accountController = AccountHubController(
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => false,
          initialFavorites: TestAccountFeatures.createInitialFavorites(),
        );
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        final catalog = createSeededDiscoveryController();
        addTearDown(() {
          accountController.dispose();
          session.dispose();
          location.dispose();
          cart.dispose();
          catalog.dispose();
        });

        var authPrompts = 0;

        await tester.pumpWidget(
          _wrapTest(
            child: ServiceDetailScreen(
              serviceId: 'srv-cuci-ac',
              session: session,
              locationController: location,
              cartController: cart,
              catalogController: catalog,
              accountController: accountController,
              isGuest: true,
              onRequireAuth: () => authPrompts++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Seeded AccountHubController includes srv-cuci-ac, yet Guest must see unfilled heart.
        expect(find.byIcon(PhosphorIconsRegular.heart), findsOneWidget);
        expect(find.byIcon(PhosphorIconsFill.heart), findsNothing);

        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();
        expect(authPrompts, 1);
        expect(httpCalls, 0);

        await tester.pumpWidget(
          _wrapTest(
            child: ProductDetailScreen(
              productId: 'prd-freon-r32',
              session: session,
              locationController: location,
              cartController: cart,
              catalogController: catalog,
              accountController: accountController,
              isGuest: true,
              onRequireAuth: () => authPrompts++,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Seeded AccountHubController includes prd-freon-r32, yet Guest must see unfilled heart.
        expect(find.byIcon(PhosphorIconsRegular.heart), findsOneWidget);
        expect(find.byIcon(PhosphorIconsFill.heart), findsNothing);

        await tester.tap(find.byTooltip('Favorit'));
        await tester.pumpAndSettle();
        expect(authPrompts, 2);
        expect(httpCalls, 0);
      },
    );

    testWidgets(
      'FavoritesScreen shows error banner with retry when loadFavorites fails',
      (tester) async {
        var shouldFail = true;
        final mockClient = MockClient((request) async {
          if (shouldFail) {
            return _jsonResponse({
              'success': false,
              'error': {'code': 'ERR', 'message': 'Koneksi favorit gagal'},
            }, status: 500);
          }
          return _jsonResponse({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'fav-ok',
                  'target_type': 'SERVICE',
                  'target_id': 'srv-cuci-ac',
                  'is_service': true,
                  'title': 'Cuci AC Pulih',
                  'partner_name': 'Sejuk Jaya',
                  'price_idr': 110000,
                  'rating': 4.9,
                },
              ],
            },
          });
        });

        final controller = AccountHubController(
          favoritesService: FavoritesApiService(httpClient: mockClient),
          canUseRemote: () => true,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _wrapTest(child: FavoritesScreen(controller: controller)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Koneksi favorit gagal'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        shouldFail = false;
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Cuci AC Pulih'), findsOneWidget);
        expect(find.text('Koneksi favorit gagal'), findsNothing);
      },
    );
  });
}
