import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/app_controller_registry.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/notifications/screens/customer_notifications_screen.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_notifications_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

Future<AppSessionController> _createLiveSession({
  required ServioRole role,
  required TokenStorage tokenStorage,
  required http.Client httpClient,
  bool authenticated = true,
}) async {
  final user = role == ServioRole.worker
      ? const AppUser(
          id: 'wrk-1',
          name: 'Budi Teknisi',
          email: 'budi@servio.id',
          phone: '081234567899',
          role: ServioRole.worker,
          isVerified: true,
        )
      : const AppUser(
          id: 'usr-1',
          name: 'Rina',
          email: 'rina@servio.id',
          phone: '081234567890',
          role: ServioRole.customer,
          isVerified: true,
        );

  if (authenticated) {
    SharedPreferences.setMockInitialValues(<String, Object>{
      TokenStorage.tokenKey: 'live_tok_8010',
      AppSessionController.sessionUserStorageKey: jsonEncode(user.toJson()),
    });
  } else {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  }

  final session = AppSessionController(
    authService: AuthApiService(
      client: ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
      tokenStorage: tokenStorage,
      baseUrl: 'http://127.0.0.1:8001/api/v1',
    ),
    tokenStorage: tokenStorage,
    useMockAuthFallback: false,
  );
  await session.loadInitialState();
  return session;
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  tearDown(FloatingToast.dismiss);

  group('Notifications live widget integration (:8010)', () {
    testWidgets(
      'CustomerNotificationsScreen auto-fetches :8010 items on mount, updates unreadCount, filters, marks single & all read',
      (tester) async {
        final apiCalls = <String>[];
        final tokenStorage = TokenStorage();

        final mockClient = MockClient((req) async {
          apiCalls.add('${req.method} ${req.url.path}');
          if (req.method == 'GET' && req.url.path == '/api/v1/auth/me') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'usr-1',
                  'fullName': 'Rina',
                  'email': 'rina@servio.id',
                  'phone': '081234567890',
                  'role': 'CUSTOMER',
                  'status': 'ACTIVE',
                },
              }),
              200,
            );
          }
          if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'notif-1',
                      'category': 'ORDER',
                      'title': 'Teknisi Menuju Lokasi',
                      'summary': 'Teknisi sedang OTW untuk servis AC.',
                      'target_route': '/orders/ord-live-1',
                      'badge_label': 'Order #101',
                      'is_read': false,
                    },
                    {
                      'id': 'notif-2',
                      'category': 'PAYMENT',
                      'title': 'Refund S-Pay Cair',
                      'summary': 'Saldo Rp50.000 masuk ke S-Pay.',
                      'target_route': '/spay',
                      'badge_label': 'S-Pay',
                      'is_read': false,
                    },
                    {
                      'id': 'notif-3',
                      'category': 'PROMO',
                      'title': 'Promo Servis AC',
                      'summary': 'Diskon 20% perawatan rutin.',
                      'target_route': '/promos',
                      'is_read': true,
                    },
                  ],
                  'unread_count': 2,
                },
              }),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/notifications/notif-1/read')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'unread_count': 1},
              }),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/notifications/read-all')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'updated_count': 1, 'unread_count': 0},
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final session = await _createLiveSession(
          role: ServioRole.customer,
          tokenStorage: tokenStorage,
          httpClient: mockClient,
        );
        final apiService = NotificationsApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        );
        final controller = CustomerNotificationController(
          apiService: apiService,
          canUseRemote: () => session.isAuthenticated && session.isLiveAuth,
        );
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        String? navigatedRoute;
        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: CustomerNotificationsScreen(
                session: session,
                controller: controller,
                onNavigateRoute: (route) => navigatedRoute = route,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          apiCalls.where((c) => c == 'GET /api/v1/notifications'),
          hasLength(1),
        );
        expect(controller.hasSyncedRemote, isTrue);
        expect(controller.unreadCount, 2);
        expect(find.text('Teknisi Menuju Lokasi'), findsOneWidget);
        expect(find.text('Refund S-Pay Cair'), findsOneWidget);
        expect(find.text('Promo Servis AC'), findsOneWidget);
        expect(find.text('Order #101'), findsOneWidget);
        expect(find.text('S-Pay'), findsOneWidget);

        // Filter category pills
        await tester.tap(find.text('Garansi & S-Pay'));
        await tester.pumpAndSettle();
        expect(find.text('Refund S-Pay Cair'), findsOneWidget);
        expect(find.text('Teknisi Menuju Lokasi'), findsNothing);

        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();

        // Mark single item read
        await tester.tap(find.text('Teknisi Menuju Lokasi'));
        await tester.pumpAndSettle();
        expect(navigatedRoute, '/orders/ord-live-1');
        expect(
          apiCalls,
          contains('POST /api/v1/notifications/notif-1/read'),
        );
        expect(controller.unreadCount, 1);

        // Mark all read
        await tester.tap(find.text('Tandai Semua Dibaca'));
        await tester.pumpAndSettle();
        expect(apiCalls, contains('POST /api/v1/notifications/read-all'));
        expect(controller.unreadCount, 0);
      },
    );

    testWidgets(
      'CustomerNotificationsScreen renders Coba Lagi banner on 500 without retry loop, recovers on retry, and reloads on pull-to-refresh',
      (tester) async {
        var syncAttempt = 0;
        final tokenStorage = TokenStorage();

        final mockClient = MockClient((req) async {
          if (req.method == 'GET' && req.url.path == '/api/v1/auth/me') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'usr-1',
                  'fullName': 'Rina',
                  'email': 'rina@servio.id',
                  'phone': '081234567890',
                  'role': 'CUSTOMER',
                  'status': 'ACTIVE',
                },
              }),
              200,
            );
          }
          if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
            syncAttempt++;
            if (syncAttempt == 1) {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'message': 'Server notifikasi sedang sibuk.',
                }),
                500,
              );
            }
            if (syncAttempt == 2) {
              return http.Response(
                jsonEncode({
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'id': 'notif-a',
                        'category': 'ORDER',
                        'title': 'Update Awal',
                        'summary': 'Pesanan diproses.',
                        'target_route': '/orders/ord-1',
                        'is_read': false,
                      },
                    ],
                    'unread_count': 1,
                  },
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'notif-b',
                      'category': 'ORDER',
                      'title': 'Update Pull Refresh',
                      'summary': 'Teknisi selesai mengerjakan.',
                      'target_route': '/orders/ord-1',
                      'is_read': false,
                    },
                  ],
                  'unread_count': 1,
                },
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final session = await _createLiveSession(
          role: ServioRole.customer,
          tokenStorage: tokenStorage,
          httpClient: mockClient,
        );
        final apiService = NotificationsApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        );
        final controller = CustomerNotificationController(
          apiService: apiService,
          canUseRemote: () => session.isAuthenticated && session.isLiveAuth,
        );
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: CustomerNotificationsScreen(
                session: session,
                controller: controller,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Must only attempt once automatically (no infinite loop on error)
        expect(syncAttempt, 1);
        expect(find.text('Server notifikasi sedang sibuk.'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);
        expect(find.text('Belum Ada Notifikasi'), findsOneWidget);

        // Tap Coba Lagi -> recovers cleanly
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();
        expect(syncAttempt, 2);
        expect(find.text('Coba Lagi'), findsNothing);
        expect(find.text('Update Awal'), findsOneWidget);

        // Pull-to-refresh -> reloads notifications
        await tester.fling(
          find.byType(ListView),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();
        expect(syncAttempt, 3);
        expect(find.text('Update Pull Refresh'), findsOneWidget);
      },
    );

    testWidgets(
      'CustomerNotificationsScreen syncs automatically when guest logs in while mounted',
      (tester) async {
        var notifGetCount = 0;
        final tokenStorage = TokenStorage();

        final mockClient = MockClient((req) async {
          if (req.method == 'POST' && req.url.path == '/api/v1/auth/login') {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'token': 'fresh_tok_123',
                  'user': {
                    'id': 'usr-1',
                    'fullName': 'Rina',
                    'email': 'rina@servio.id',
                    'phone': '081234567890',
                    'role': 'CUSTOMER',
                    'status': 'ACTIVE',
                  },
                },
              }),
              200,
            );
          }
          if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
            notifGetCount++;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'notif-login',
                      'category': 'WARRANTY',
                      'title': 'Garansi Aktif',
                      'summary': 'Garansi 30 hari aktif.',
                      'target_route': '/warranties',
                      'is_read': false,
                    },
                  ],
                  'unread_count': 1,
                },
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final session = await _createLiveSession(
          role: ServioRole.customer,
          tokenStorage: tokenStorage,
          httpClient: mockClient,
          authenticated: false,
        );
        final apiService = NotificationsApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        );
        final controller = CustomerNotificationController(
          apiService: apiService,
          canUseRemote: () => session.isAuthenticated && session.isLiveAuth,
        );
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: CustomerNotificationsScreen(
                session: session,
                controller: controller,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Masuk untuk Lihat Notifikasi'), findsOneWidget);
        expect(notifGetCount, 0);

        final loginResult = await session.loginWithCredentials(
          email: 'rina@servio.id',
          password: 'Password123!',
        );
        expect(loginResult.isSuccess, isTrue);
        await tester.pumpAndSettle();

        expect(notifGetCount, 1);
        expect(find.text('Garansi Aktif'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkerNotificationsScreen auto-fetches WORKER_TECHNICIAN notifications, displays categories, and persists markAsRead & markAllRead',
      (tester) async {
        final apiCalls = <String>[];
        var failNextGet = false;
        final tokenStorage = TokenStorage();
        SharedPreferences.setMockInitialValues(<String, Object>{
          TokenStorage.tokenKey: 'worker_tok_8010',
        });

        final mockClient = MockClient((req) async {
          apiCalls.add('${req.method} ${req.url.path}');
          if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
            if (failNextGet) {
              failNextGet = false;
              return http.Response(
                jsonEncode({'success': false, 'message': 'Gagal sinkron teknisi.'}),
                500,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'wrk-1',
                      'recipient_role': 'WORKER_TECHNICIAN',
                      'category': 'ORDER',
                      'event_type': 'worker.job_assigned',
                      'title': 'Penugasan Baru Live',
                      'summary': 'Servis AC di Kemang.',
                      'badge_label': 'Penugasan',
                      'metadata': {'job_id': 'job-live-1'},
                      'is_read': false,
                    },
                    {
                      'id': 'wrk-2',
                      'recipient_role': 'WORKER_TECHNICIAN',
                      'category': 'PAYMENT',
                      'event_type': 'worker.consent_approved',
                      'title': 'Biaya Tambahan Disetujui',
                      'summary': 'Pelanggan menyetujui Rp120.000.',
                      'badge_label': 'Pembayaran',
                      'metadata': {'job_id': 'job-live-2'},
                      'is_read': false,
                    },
                    {
                      'id': 'wrk-3',
                      'recipient_role': 'WORKER_TECHNICIAN',
                      'category': 'WARRANTY',
                      'event_type': 'worker.rework_assigned',
                      'title': 'Tugas Perbaikan Garansi',
                      'summary': 'Klaim garansi #CLM-99.',
                      'badge_label': 'Garansi',
                      'metadata': {'job_id': 'job-live-3'},
                      'is_read': true,
                    },
                  ],
                  'unread_count': 2,
                },
              }),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/notifications/wrk-1/read')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'unread_count': 1},
              }),
              200,
            );
          }
          if (req.method == 'POST' &&
              req.url.path.endsWith('/notifications/read-all')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'updated_count': 1, 'unread_count': 0},
              }),
              200,
            );
          }
          return http.Response('{}', 404);
        });

        final workerController = WorkerNotificationController(
          apiService: NotificationsApiService(
            client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
            baseUrl: 'http://127.0.0.1:8010/api/v1',
          ),
          canUseRemote: () => true,
        );
        addTearDown(workerController.dispose);

        String? navigatedJobId;
        await tester.pumpWidget(
          _wrapTest(
            themeMode: ThemeMode.dark,
            child: WorkerNotificationsScreen(
              controller: workerController,
              onNavigateJob: (jobId) => navigatedJobId = jobId,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          apiCalls.where((c) => c == 'GET /api/v1/notifications'),
          hasLength(1),
        );
        expect(workerController.unreadCount, 2);
        expect(find.text('Penugasan Baru Live'), findsOneWidget);
        expect(find.text('Biaya Tambahan Disetujui'), findsOneWidget);
        expect(find.text('Tugas Perbaikan Garansi'), findsOneWidget);
        expect(find.text('Penugasan'), findsOneWidget);
        expect(find.text('Pembayaran'), findsOneWidget);

        // Filter category
        await tester.tap(find.text('Perbaikan Garansi'));
        await tester.pumpAndSettle();
        expect(find.text('Tugas Perbaikan Garansi'), findsOneWidget);
        expect(find.text('Penugasan Baru Live'), findsNothing);

        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();

        // Tap single notification -> markAsRead + navigate
        await tester.tap(find.text('Penugasan Baru Live'));
        await tester.pumpAndSettle();
        expect(navigatedJobId, 'job-live-1');
        expect(
          apiCalls,
          contains('POST /api/v1/notifications/wrk-1/read'),
        );
        expect(workerController.unreadCount, 1);

        // Mark all read
        await tester.tap(find.text('Tandai Semua Dibaca'));
        await tester.pumpAndSettle();
        expect(apiCalls, contains('POST /api/v1/notifications/read-all'));
        expect(workerController.unreadCount, 0);

        // Pull-to-refresh fails with 500 -> shows Coba Lagi banner, tap retry recovers
        failNextGet = true;
        await tester.fling(
          find.byType(ListView),
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();
        expect(find.text('Gagal sinkron teknisi.'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();
        expect(find.text('Coba Lagi'), findsNothing);
        expect(find.text('Penugasan Baru Live'), findsOneWidget);
      },
    );

    test('AppControllerRegistry wires notificationService per role and resets on logout', () async {
      final requestedPaths = <String>[];
      final tokenStorage = TokenStorage();
      var activeAuthRole = 'WORKER_TECHNICIAN';
      var activeAuthId = 'wrk-1';

      final mockClient = MockClient((req) async {
        requestedPaths.add('${req.method} ${req.url.path}');
        if (req.url.path == '/api/v1/auth/me') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': activeAuthId,
                'fullName': activeAuthRole == 'CUSTOMER' ? 'Rina' : 'Budi Teknisi',
                'email': activeAuthRole == 'CUSTOMER' ? 'rina@servio.id' : 'budi@servio.id',
                'phone': '081234567899',
                'role': activeAuthRole,
                'status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'reg-1',
                    'category': 'ORDER',
                    'title': 'Synced From Registry',
                    'summary': 'Registry sync active.',
                    'metadata': {'job_id': 'job-reg-1'},
                    'is_read': false,
                  },
                ],
                'unread_count': 1,
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      });

      final workerSession = await _createLiveSession(
        role: ServioRole.worker,
        tokenStorage: tokenStorage,
        httpClient: mockClient,
      );
      final workerRegistry = AppControllerRegistry(
        injectedSessionController: workerSession,
        injectedDiscoveryController: DiscoveryCatalogController(
          useRemoteApi: false,
        ),
        injectedAiService: AiApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        ),
        injectedApiClient: ApiClient(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        ),
        injectedTokenStorage: tokenStorage,
      );
      workerRegistry.init();
      await pumpEventQueue();

      expect(workerRegistry.workerNotifController.hasSyncedRemote, isTrue);
      expect(
        workerRegistry.workerNotifController.notifications.first.title,
        'Synced From Registry',
      );
      // Worker login should not spam customer-only endpoints
      expect(requestedPaths.any((p) => p.contains('/cart')), isFalse);
      expect(requestedPaths.any((p) => p.contains('/addresses')), isFalse);

      await workerSession.logout();
      expect(workerRegistry.workerNotifController.hasSyncedRemote, isFalse);
      workerRegistry.dispose();
      workerSession.dispose();

      // Now verify customer session syncs notificationController
      requestedPaths.clear();
      activeAuthRole = 'CUSTOMER';
      activeAuthId = 'usr-1';
      final customerSession = await _createLiveSession(
        role: ServioRole.customer,
        tokenStorage: tokenStorage,
        httpClient: mockClient,
      );
      final customerRegistry = AppControllerRegistry(
        injectedSessionController: customerSession,
        injectedDiscoveryController: DiscoveryCatalogController(
          useRemoteApi: false,
        ),
        injectedAiService: AiApiService(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        ),
        injectedApiClient: ApiClient(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        ),
        injectedTokenStorage: tokenStorage,
      );
      customerRegistry.init();
      await pumpEventQueue();

      expect(customerRegistry.notificationController.hasSyncedRemote, isTrue);
      expect(
        customerRegistry.notificationController.notifications.first.title,
        'Synced From Registry',
      );
      await customerSession.logout();
      expect(customerRegistry.notificationController.hasSyncedRemote, isFalse);
      customerRegistry.dispose();
      customerSession.dispose();
    });
  });
}
