import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/data/mock/mock_notifications.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'sync_test_token',
    });
  });

  group('CustomerNotificationController remote sync', () {
    test('zero-arg and disabled remote constructors preserve seeded mocks', () async {
      final zeroArg = CustomerNotificationController();
      expect(zeroArg.notifications, hasLength(MockNotifications.createInitialNotifications().length));
      expect(zeroArg.hasSyncedRemote, isFalse);
      expect(zeroArg.isLoading, isFalse);
      expect(zeroArg.errorMessage, isNull);

      var called = false;
      final mockClient = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });
      final disabled = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        ),
        canUseRemote: () => false,
      );
      expect(disabled.notifications, hasLength(MockNotifications.createInitialNotifications().length));
      await disabled.syncRemote();
      expect(called, isFalse);
    });

    test('syncRemote replaces state including empty list, persists read state, reverts on failure, and resets on logout', () async {
      var returnEmpty = false;
      var failSync = false;
      var failMarkRead = false;
      var failMarkAll = false;
      final apiCalls = <String>[];

      final mockClient = MockClient((req) async {
        apiCalls.add('${req.method} ${req.url.path}');
        if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
          if (failSync) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Gagal memuat notifikasi.'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': returnEmpty
                    ? <dynamic>[]
                    : [
                        {
                          'id': 'cust-r1',
                          'category': 'ORDER',
                          'title': 'Teknisi OTW',
                          'summary': 'Menuju lokasi.',
                          'target_route': '/orders/ord-1',
                          'is_read': false,
                        },
                        {
                          'id': 'cust-r2',
                          'category': 'PAYMENT',
                          'title': 'Refund Cair',
                          'summary': 'Masuk ke S-Pay.',
                          'target_route': '/spay',
                          'is_read': false,
                        },
                      ],
                'unread_count': returnEmpty ? 0 : 2,
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/cust-r1/read')) {
          if (failMarkRead) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Gagal menandai dibaca.'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': {'unread_count': 1}}),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/read-all')) {
          if (failMarkAll) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Gagal menandai semua dibaca.'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': {'updated_count': 1, 'unread_count': 0}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final controller = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      await controller.syncRemote();
      expect(controller.hasSyncedRemote, isTrue);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(controller.notifications, hasLength(2));
      expect(controller.unreadCount, 2);
      expect(controller.notifications.first.category, NotificationCategory.orderUpdate);

      // Optimistic + remote failure on single read reverts cleanly
      failMarkRead = true;
      await controller.markAsReadRemote('cust-r1');
      expect(controller.notifications.first.isRead, isFalse);
      expect(controller.unreadCount, 2);
      expect(controller.errorMessage, 'Gagal menandai dibaca.');

      // Single read succeeds
      failMarkRead = false;
      await controller.markAsReadRemote('cust-r1');
      expect(controller.notifications.first.isRead, isTrue);
      expect(controller.unreadCount, 1);
      expect(controller.errorMessage, isNull);

      // Mark all fails -> reverts only the previously unread item
      failMarkAll = true;
      await controller.markAllReadRemote();
      expect(controller.notifications[0].isRead, isTrue);
      expect(controller.notifications[1].isRead, isFalse);
      expect(controller.unreadCount, 1);

      // Mark all succeeds
      failMarkAll = false;
      await controller.markAllReadRemote();
      expect(controller.unreadCount, 0);

      // Subsequent sync failure preserves already synced items and sets errorMessage
      failSync = true;
      await controller.syncRemote();
      expect(controller.notifications, hasLength(2));
      expect(controller.errorMessage, 'Gagal memuat notifikasi.');

      // Sync returning empty list replaces state cleanly
      failSync = false;
      returnEmpty = true;
      await controller.syncRemote();
      expect(controller.notifications, isEmpty);
      expect(controller.unreadCount, 0);
      expect(controller.errorMessage, isNull);

      // Logout resets to seeded mocks
      controller.resetForLogout();
      expect(controller.hasSyncedRemote, isFalse);
      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNull);
      expect(
        controller.notifications,
        hasLength(MockNotifications.createInitialNotifications().length),
      );
      expect(apiCalls, contains('POST /api/v1/notifications/cust-r1/read'));
      expect(apiCalls, contains('POST /api/v1/notifications/read-all'));
    });
  });

  group('WorkerNotificationController remote sync', () {
    test('zero-arg constructor preserves seeded mocks and live controller syncs, reads, and resets', () async {
      final zeroArg = WorkerNotificationController();
      expect(
        zeroArg.notifications,
        hasLength(MockWorkerPortal.createInitialNotifications().length),
      );
      expect(zeroArg.hasSyncedRemote, isFalse);

      var failRead = false;
      var returnEmpty = false;
      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': returnEmpty
                    ? <dynamic>[]
                    : [
                        {
                          'id': 'wrk-r1',
                          'category': 'WARRANTY',
                          'event_type': 'REWORK_ASSIGNED',
                          'title': 'Tugas Perbaikan Garansi',
                          'summary': 'Periksa ulang unit.',
                          'target_route': '/worker/jobs/rwk-22',
                          'is_read': false,
                        },
                        {
                          'id': 'wrk-r2',
                          'category': 'ORDER',
                          'event_type': 'CONSENT_APPROVED',
                          'title': 'Biaya Disetujui',
                          'summary': 'Pelanggan setuju.',
                          'metadata': {'job_id': 'ord-99'},
                          'is_read': false,
                        },
                      ],
                'unread_count': returnEmpty ? 0 : 2,
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/wrk-r1/read')) {
          if (failRead) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Server error'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({'success': true, 'data': {'unread_count': 1}}),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/read-all')) {
          return http.Response(
            jsonEncode({'success': true, 'data': {'updated_count': 1, 'unread_count': 0}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final controller = WorkerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      await controller.syncRemote();
      expect(controller.hasSyncedRemote, isTrue);
      expect(controller.notifications, hasLength(2));
      expect(
        controller.notifications[0].category,
        WorkerNotificationCategory.warrantyRework,
      );
      expect(controller.notifications[0].targetJobId, 'rwk-22');
      expect(
        controller.notifications[1].category,
        WorkerNotificationCategory.approvalPayment,
      );
      expect(controller.notifications[1].targetJobId, 'ord-99');

      failRead = true;
      await controller.markAsReadRemote('wrk-r1');
      expect(controller.notifications[0].isRead, isFalse);
      expect(controller.errorMessage, 'Server error');

      failRead = false;
      await controller.markAsReadRemote('wrk-r1');
      expect(controller.notifications[0].isRead, isTrue);
      expect(controller.unreadCount, 1);

      await controller.markAllReadRemote();
      expect(controller.unreadCount, 0);

      returnEmpty = true;
      await controller.syncRemote();
      expect(controller.notifications, isEmpty);

      controller.resetForLogout();
      expect(controller.hasSyncedRemote, isFalse);
      expect(
        controller.notifications,
        hasLength(MockWorkerPortal.createInitialNotifications().length),
      );
    });
  });

  group('Notification controllers concurrency & server unreadCount guards', () {
    test('syncRemote discards stale response when resetForLogout is called mid-flight', () async {
      final custGate = Completer<void>();
      final workerGate = Completer<void>();

      final custClient = MockClient((req) async {
        await custGate.future;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'stale-cust-1',
                  'category': 'ORDER',
                  'title': 'Stale',
                  'summary': 'Should be discarded',
                  'is_read': false,
                },
              ],
              'unread_count': 1,
            },
          }),
          200,
        );
      });

      final workerClient = MockClient((req) async {
        await workerGate.future;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'stale-wrk-1',
                  'category': 'ORDER',
                  'title': 'Stale Worker',
                  'summary': 'Should be discarded',
                  'is_read': false,
                },
              ],
              'unread_count': 1,
            },
          }),
          200,
        );
      });

      final custController = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: custClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );
      final workerController = WorkerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: workerClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      final custSync = custController.syncRemote();
      final workerSync = workerController.syncRemote();
      expect(custController.isLoading, isTrue);
      expect(workerController.isLoading, isTrue);

      custController.resetForLogout();
      workerController.resetForLogout();
      expect(custController.isLoading, isFalse);
      expect(workerController.isLoading, isFalse);

      custGate.complete();
      workerGate.complete();
      await custSync;
      await workerSync;

      expect(custController.hasSyncedRemote, isFalse);
      expect(
        custController.notifications,
        hasLength(MockNotifications.createInitialNotifications().length),
      );
      expect(workerController.hasSyncedRemote, isFalse);
      expect(
        workerController.notifications,
        hasLength(MockWorkerPortal.createInitialNotifications().length),
      );
    });

    test('overlapping syncRemote calls keep latest response and accurate isLoading', () async {
      final firstStarted = Completer<void>();
      final firstGate = Completer<void>();
      final secondGate = Completer<void>();
      var callCount = 0;

      final mockClient = MockClient((req) async {
        callCount++;
        final currentCall = callCount;
        if (currentCall == 1) {
          firstStarted.complete();
          await firstGate.future;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'slow-old',
                    'category': 'ORDER',
                    'title': 'Old Slow Item',
                    'summary': 'Outdated',
                    'is_read': false,
                  },
                ],
                'unread_count': 9,
              },
            }),
            200,
          );
        }
        await secondGate.future;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'fast-new',
                  'category': 'PAYMENT',
                  'title': 'Fresh Item',
                  'summary': 'Latest',
                  'is_read': false,
                },
              ],
              'unread_count': 5,
            },
          }),
          200,
        );
      });

      final controller = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      final firstSync = controller.syncRemote();
      await firstStarted.future;
      final secondSync = controller.syncRemote();
      expect(controller.isLoading, isTrue);

      secondGate.complete();
      await secondSync;
      expect(controller.notifications.single.id, 'fast-new');
      expect(controller.unreadCount, 5);
      // First sync is still in flight, so isLoading remains true until all active syncs finish.
      expect(controller.isLoading, isTrue);

      firstGate.complete();
      await firstSync;
      expect(controller.isLoading, isFalse);
      // Stale slow response must NOT overwrite the newer second response.
      expect(controller.notifications.single.id, 'fast-new');
      expect(controller.unreadCount, 5);
    });

    test('optimistic read during in-flight sync is preserved, and failed markAsRead after markAllRead succeeds does not revert', () async {
      Completer<void>? syncGate;
      final slowReadFailGate = Completer<void>();
      var syncNum = 0;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
          syncNum++;
          if (syncGate != null && !syncGate.isCompleted) {
            await syncGate.future;
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'n-1',
                    'category': 'ORDER',
                    'title': 'Order 1',
                    'summary': 'Summary 1',
                    'is_read': false,
                  },
                  {
                    'id': 'n-2',
                    'category': 'PAYMENT',
                    'title': 'Pay 2',
                    'summary': 'Summary 2',
                    'is_read': false,
                  },
                ],
                'unread_count': 2,
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/n-1/read')) {
          await slowReadFailGate.future;
          return http.Response(
            jsonEncode({'success': false, 'message': 'Read timeout'}),
            500,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/n-2/read')) {
          return http.Response(
            jsonEncode({'success': true, 'data': {'unread_count': 1}}),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/read-all')) {
          return http.Response(
            jsonEncode({'success': true, 'data': {'updated_count': 2, 'unread_count': 0}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final controller = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      // Initial load
      await controller.syncRemote();
      expect(controller.unreadCount, 2);

      // Single markAsRead(n-2) during in-flight sync preserves optimistic read flag
      syncGate = Completer<void>();
      final singleSync = controller.syncRemote();
      await controller.markAsReadRemote('n-2');
      expect(controller.unreadCount, 1);
      syncGate.complete();
      await singleSync;
      expect(controller.notifications.firstWhere((n) => n.id == 'n-2').isRead, isTrue);
      expect(controller.unreadCount, 1);

      // Start another sync, then call markAllRead while sync is in flight
      syncGate = Completer<void>();
      final inFlightSync = controller.syncRemote();
      await controller.markAllReadRemote();
      expect(controller.unreadCount, 0);

      // Now stale in-flight sync finishes with server unread=false -> optimistic read stays!
      syncGate.complete();
      await inFlightSync;
      expect(controller.notifications.every((n) => n.isRead), isTrue);
      expect(controller.unreadCount, 0);

      // Next: reload unread items, start failing markAsRead(n-1), then succeed markAllRead()
      syncGate = null;
      await controller.syncRemote();
      expect(controller.unreadCount, 2);
      expect(syncNum, greaterThanOrEqualTo(4));

      final failingRead = controller.markAsReadRemote('n-1');
      await controller.markAllReadRemote();
      expect(controller.notifications.every((n) => n.isRead), isTrue);
      expect(controller.unreadCount, 0);

      // Now slow failing markAsRead finishes -> must NOT revert n-1 back to unread!
      slowReadFailGate.complete();
      await failingRead;
      expect(controller.notifications.firstWhere((n) => n.id == 'n-1').isRead, isTrue);
      expect(controller.unreadCount, 0);
    });

    test('uses server unreadCount when greater than loadedItems length and decrements cleanly', () async {
      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'pg-1',
                    'category': 'ORDER',
                    'title': 'Item 1',
                    'summary': 'Summary 1',
                    'is_read': false,
                  },
                  {
                    'id': 'pg-2',
                    'category': 'WARRANTY',
                    'title': 'Item 2',
                    'summary': 'Summary 2',
                    'is_read': false,
                  },
                ],
                'unread_count': 42,
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/pg-1/read')) {
          return http.Response(
            jsonEncode({'success': true, 'data': {'unread_count': 41}}),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/notifications/read-all')) {
          return http.Response(
            jsonEncode({'success': true, 'data': {'updated_count': 41, 'unread_count': 0}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final custController = CustomerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );
      final workerController = WorkerNotificationController(
        apiService: NotificationsApiService(
          client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
          baseUrl: 'http://127.0.0.1:8010/api/v1',
        ),
        canUseRemote: () => true,
      );

      await custController.syncRemote();
      expect(custController.notifications, hasLength(2));
      expect(custController.unreadCount, 42);

      await custController.markAsReadRemote('pg-1');
      expect(custController.unreadCount, 41);

      await custController.markAllReadRemote();
      expect(custController.unreadCount, 0);

      await workerController.syncRemote();
      expect(workerController.notifications, hasLength(2));
      expect(workerController.unreadCount, 42);

      await workerController.markAsReadRemote('pg-1');
      expect(workerController.unreadCount, 41);

      await workerController.markAllReadRemote();
      expect(workerController.unreadCount, 0);
    });
  });
}
