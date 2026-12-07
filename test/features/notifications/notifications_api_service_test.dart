import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';
import 'package:servio_mobile/features/notifications/services/notification_json_mappers.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'notif_bearer_token',
    });
  });

  group('ApiConfig.notificationBaseUrl', () {
    test('defaults to port 8010 with /api/v1 suffix', () {
      expect(
        ApiConfig.notificationBaseUrl,
        'http://${ApiConfig.defaultHost}:8010/api/v1',
      );
    });
  });

  group('NotificationJsonMappers', () {
    final fixedNow = DateTime.utc(2026, 12, 7, 12, 0, 0);

    test('maps backend categories to customer NotificationCategory', () {
      expect(
        NotificationJsonMappers.toCustomerCategory('ORDER'),
        NotificationCategory.orderUpdate,
      );
      expect(
        NotificationJsonMappers.toCustomerCategory('CHAT'),
        NotificationCategory.orderUpdate,
      );
      expect(
        NotificationJsonMappers.toCustomerCategory('PAYMENT'),
        NotificationCategory.warrantySpay,
      );
      expect(
        NotificationJsonMappers.toCustomerCategory('WARRANTY'),
        NotificationCategory.warrantySpay,
      );
      expect(
        NotificationJsonMappers.toCustomerCategory('SYSTEM'),
        NotificationCategory.maintenancePromo,
      );
      expect(
        NotificationCategory.fromBackendCategory('payment'),
        NotificationCategory.warrantySpay,
      );
    });

    test('maps backend payload to CustomerNotificationItem with safe route fallback', () {
      final mapped = NotificationJsonMappers.toCustomerNotification(
        {
          'id': 'notif-1',
          'category': 'PAYMENT',
          'title': 'Refund Masuk S-Pay',
          'summary': 'Dana refund Rp 120.000 berhasil masuk.',
          'target_route': '',
          'badge_label': 'S-Pay',
          'is_read': false,
          'created_at': '2026-12-07T11:45:00Z',
        },
        now: fixedNow,
      );

      expect(mapped.id, 'notif-1');
      expect(mapped.category, NotificationCategory.warrantySpay);
      expect(mapped.backendCategory, 'PAYMENT');
      expect(mapped.title, 'Refund Masuk S-Pay');
      expect(mapped.summary, 'Dana refund Rp 120.000 berhasil masuk.');
      expect(mapped.targetRoute, '/spay');
      expect(mapped.badgeLabel, 'S-Pay');
      expect(mapped.isRead, isFalse);
      expect(mapped.timestampLabel, '15 menit lalu');

      final chatFallback = NotificationJsonMappers.toCustomerNotification({
        'id': 'notif-2',
        'category': 'CHAT',
        'title': 'Pesan Baru',
        'summary': 'Teknisi membalas pesan Anda.',
        'is_read': true,
      });
      expect(chatFallback.targetRoute, '/chat');
      expect(chatFallback.timestampLabel, 'Baru saja');

      final warrantyFallback = NotificationJsonMappers.toCustomerNotification({
        'id': 'notif-3',
        'category': 'WARRANTY',
        'title': 'Klaim Disetujui',
        'summary': 'Klaim garansi disetujui.',
      });
      expect(warrantyFallback.targetRoute, '/warranties');

      final orderFallback = NotificationJsonMappers.toCustomerNotification({
        'id': 'notif-4',
        'category': 'ORDER',
        'title': 'Status Order',
        'summary': 'Teknisi otw.',
      });
      expect(orderFallback.targetRoute, '/orders');

      final systemFallback = NotificationJsonMappers.toCustomerNotification({
        'id': 'notif-5',
        'category': 'SYSTEM',
        'title': 'Promo Akhir Tahun',
        'summary': 'Diskon servis 20%.',
      });
      expect(systemFallback.targetRoute, '/notifications');
    });

    test('formats Indonesian relative timestamps accurately', () {
      expect(
        NotificationJsonMappers.formatRelativeTime(
          '2026-12-07T11:59:35Z',
          now: fixedNow,
        ),
        'Baru saja',
      );
      expect(
        NotificationJsonMappers.formatRelativeTime(
          '2026-12-07T11:30:00Z',
          now: fixedNow,
        ),
        '30 menit lalu',
      );
      expect(
        NotificationJsonMappers.formatRelativeTime(
          '2026-12-07T09:00:00Z',
          now: fixedNow,
        ),
        '3 jam lalu',
      );
      expect(
        NotificationJsonMappers.formatRelativeTime(
          '2026-12-06T10:00:00Z',
          now: fixedNow,
        ),
        'Kemarin',
      );
      expect(
        NotificationJsonMappers.formatRelativeTime(
          '2026-12-04T12:00:00Z',
          now: fixedNow,
        ),
        '3 hari lalu',
      );
      expect(
        NotificationJsonMappers.formatRelativeTime(
          null,
          fallbackLabel: '5 menit lalu',
          now: fixedNow,
        ),
        '5 menit lalu',
      );
    });

    test('maps backend payload to WorkerNotificationItem and extracts targetJobId', () {
      final reworkItem = NotificationJsonMappers.toWorkerNotification(
        {
          'id': 'wn-1',
          'category': 'WARRANTY',
          'event_type': 'WARRANTY_REWORK_ASSIGNED',
          'title': 'Tugas Perbaikan Garansi #CLM-01',
          'summary': 'Kunjungan ulang unit AC.',
          'target_route': '/worker/jobs/rwk-77',
          'badge_label': 'GARANSI',
          'is_read': false,
          'created_at': '2026-12-07T11:50:00Z',
        },
        now: fixedNow,
      );
      expect(reworkItem.category, WorkerNotificationCategory.warrantyRework);
      expect(reworkItem.targetJobId, 'rwk-77');
      expect(reworkItem.timestampLabel, '10 menit lalu');

      final paymentItem = NotificationJsonMappers.toWorkerNotification({
        'id': 'wn-2',
        'category': 'ORDER',
        'event_type': 'CUSTOMER_CONSENT_APPROVED',
        'title': 'Biaya Disetujui Pelanggan',
        'summary': 'Pelanggan menyetujui estimasi.',
        'metadata': {'job_id': 'ord-901'},
      });
      expect(paymentItem.category, WorkerNotificationCategory.approvalPayment);
      expect(paymentItem.targetJobId, 'ord-901');

      final assignItem = NotificationJsonMappers.toWorkerNotification({
        'id': 'wn-3',
        'category': 'ORDER',
        'event_type': 'WORKER_ASSIGNED',
        'title': 'Penugasan Baru #SRV-55',
        'summary': 'Segera konfirmasi tugas.',
        'target_route': '/orders/ord-55',
      });
      expect(assignItem.category, WorkerNotificationCategory.assignment);
      expect(assignItem.targetJobId, 'ord-55');
    });
  });

  group('NotificationsApiService', () {
    test('calls GET /notifications with query params, GET unread-count, POST read, and POST read-all', () async {
      final requests = <http.Request>[];
      final mockClient = MockClient((req) async {
        requests.add(req);
        final path = req.url.path;
        if (req.method == 'GET' && path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'n-101',
                    'recipient_user_id': 'cust-1',
                    'recipient_role': 'CUSTOMER',
                    'category': 'ORDER',
                    'event_type': 'TECHNICIAN_OTW',
                    'source_service': 'order-jasa-service',
                    'title': 'Teknisi Menuju Lokasi',
                    'summary': 'Ahmad sedang dalam perjalanan.',
                    'target_route': '/tracking/service/ord-101',
                    'badge_label': 'OTW',
                    'metadata': {'order_id': 'ord-101'},
                    'is_read': false,
                    'read_at': null,
                    'created_at': '2026-12-07T11:55:00Z',
                  },
                ],
                'unread_count': 3,
                'meta': {'per_page': 15},
              },
            }),
            200,
          );
        }
        if (req.method == 'GET' && path.endsWith('/notifications/unread-count')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'unread_count': 4,
                'by_category': {'ORDER': 2, 'PAYMENT': 2},
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && path.endsWith('/notifications/n-101/read')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'item': {'id': 'n-101', 'is_read': true},
                'unread_count': 2,
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && path.endsWith('/notifications/read-all')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'updated_count': 2, 'unread_count': 0},
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = NotificationsApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8010/api/v1',
      );

      final feed = await service.fetchNotifications(
        category: 'ORDER',
        unreadOnly: true,
        perPage: 15,
      );
      expect(feed.items, hasLength(1));
      expect(feed.items.first.id, 'n-101');
      expect(feed.items.first.backendCategory, 'ORDER');
      expect(feed.items.first.targetRoute, '/tracking/service/ord-101');
      expect(feed.rawItems, hasLength(1));
      expect(feed.unreadCount, 3);

      expect(requests[0].url.queryParameters['category'], 'ORDER');
      expect(requests[0].url.queryParameters['unread_only'], 'true');
      expect(requests[0].url.queryParameters['per_page'], '15');
      expect(
        requests[0].headers['Authorization'],
        'Bearer notif_bearer_token',
      );

      final unread = await service.fetchUnreadCount();
      expect(unread, 4);

      final afterSingle = await service.markAsRead('n-101');
      expect(afterSingle, 2);

      final afterAll = await service.markAllAsRead(category: 'ORDER');
      expect(afterAll, 0);
      expect(jsonDecode(requests[3].body), {'category': 'ORDER'});
    });

    test('gracefully unwraps data when backend returns list directly and propagates ApiException', () async {
      final mockClient = MockClient((req) async {
        if (req.url.path.endsWith('/notifications')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'n-list-1',
                  'category': 'WARRANTY',
                  'title': 'Garansi Aktif',
                  'summary': 'Perlindungan 30 hari aktif.',
                  'is_read': false,
                },
                {
                  'id': 'n-list-2',
                  'category': 'SYSTEM',
                  'title': 'Info Sistem',
                  'summary': 'Pembaruan aplikasi.',
                  'is_read': true,
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'NOTIFICATION_SERVER_ERROR',
            'message': 'Layanan notifikasi sedang sibuk.',
          }),
          503,
        );
      });

      final service = NotificationsApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8010/api/v1',
      );

      final feed = await service.fetchNotifications();
      expect(feed.items, hasLength(2));
      expect(feed.unreadCount, 1);

      await expectLater(
        () => service.fetchUnreadCount(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.message, 'message', 'Layanan notifikasi sedang sibuk.'),
        ),
      );
    });
  });
}
