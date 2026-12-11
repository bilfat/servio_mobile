import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_identity_api_service.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_location_sync_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'wrk_actions_token',
    });
  });

  http.Response okJson(Object data, [int code = 200]) =>
      http.Response(jsonEncode({'success': true, 'data': data}), code);

  group('WorkerLocationSyncHelper permissions & periodic tracking', () {
    test('handles disabled GPS service and deniedForever without throwing', () async {
      final disabledHelper = WorkerLocationSyncHelper(
        isLocationServiceEnabled: () async => false,
      );
      final disabledRes = await disabledHelper.ensurePermissionAndCaptureSample();
      expect(disabledRes.sample, isNull);
      expect(disabledRes.errorMessage, contains('GPS perangkat nonaktif'));

      final deniedForeverHelper = WorkerLocationSyncHelper(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.deniedForever,
      );
      final deniedRes =
          await deniedForeverHelper.ensurePermissionAndCaptureSample();
      expect(deniedRes.sample, isNull);
      expect(deniedRes.errorMessage, contains('ditolak permanen'));
    });

    test('startPeriodicTracking computes Haversine distance/ETA, throttles pushes >= 10s, and stops cleanly', () async {
      final locationPosts = <Map<String, dynamic>>[];
      final taskLocPosts = <Map<String, dynamic>>[];
      final mockClient = MockClient((req) async {
        if (req.method == 'POST' && req.url.path.endsWith('/worker/location')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          locationPosts.add(body);
          return okJson({
            'is_tracking': true,
            'latitude': body['latitude'],
            'longitude': body['longitude'],
            'accuracy_m': body['accuracy_m'],
            'updated_at': '2026-12-11T09:00:00Z',
          });
        }
        if (req.method == 'POST' &&
            req.url.path.endsWith('/worker/tasks/asg-trk/location')) {
          taskLocPosts.add(jsonDecode(req.body) as Map<String, dynamic>);
          return okJson({'ok': true});
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      var now = DateTime.utc(2026, 12, 11, 2, 0, 0);
      final streamCtrl = StreamController<WorkerGpsSample>.broadcast();
      addTearDown(streamCtrl.close);

      final helper = WorkerLocationSyncHelper(
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        orderJasaApi: OrderJasaApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        ),
        positionStreamFactory: ({bool isOtwActive = false}) => streamCtrl.stream,
        nowProvider: () => now,
      );
      addTearDown(helper.dispose);

      var telemetryUpdates = 0;
      helper.startPeriodicTracking(
        isOtwActiveProvider: () => true,
        activeTaskAssignmentIdProvider: () => 'asg-trk',
        destinationLatProvider: () => -6.27,
        destinationLngProvider: () => 106.82,
        onTelemetryUpdated: (_) => telemetryUpdates++,
      );
      expect(helper.isTrackingStreamActive, isTrue);

      // 1st sample pushes immediately
      streamCtrl.add(WorkerGpsSample(
        latitude: -6.25,
        longitude: 106.80,
        accuracyMeters: 10,
        timestamp: now,
      ));
      await pumpEventQueue();
      expect(locationPosts, hasLength(1));
      expect(taskLocPosts, hasLength(1));
      expect(taskLocPosts.first['distance_km'], greaterThan(0));
      expect(taskLocPosts.first['eta_minutes'], greaterThan(0));
      expect(telemetryUpdates, 1);

      // 2nd sample 4s later is throttled
      now = now.add(const Duration(seconds: 4));
      streamCtrl.add(WorkerGpsSample(
        latitude: -6.255,
        longitude: 106.805,
        accuracyMeters: 9,
        timestamp: now,
      ));
      await pumpEventQueue();
      expect(locationPosts, hasLength(1));

      // 3rd sample 12s after 1st pushes
      now = now.add(const Duration(seconds: 8));
      streamCtrl.add(WorkerGpsSample(
        latitude: -6.26,
        longitude: 106.81,
        accuracyMeters: 8,
        timestamp: now,
      ));
      await pumpEventQueue();
      expect(locationPosts, hasLength(2));
      expect(taskLocPosts, hasLength(2));

      await helper.stopTracking();
      expect(helper.isTrackingStreamActive, isFalse);
    });
  });

  group('WorkerPortalController remaining live lifecycle & media actions', () {
    test('runs respondAssignmentAsync, diagnosis, inPersonConsent, finishExecution, closeVisit, paymentIssue, warrantyAction, gpsToggle, uploadMedia & loadCheckInRecap', () async {
      var orderStatus = 'ASSIGNED_WAITING_WORKER';
      var assignmentStatus = 'ASSIGNED';
      var warrantyStatus = 'ASSIGNED';
      var gpsTracking = false;
      final calls = <String>[];

      Map<String, dynamic> buildTask() => {
        'assignment_id': 'asg-lc-1',
        'attempt_no': 1,
        'worker_id': 'wrk-1',
        'provider_org_id': 'org-1',
        'status': assignmentStatus,
        'order': {
          'id': 'ord-lc-1',
          'order_no': '#JSA-LC-01',
          'provider_org_id': 'org-1',
          'provider_name': 'Mitra LC',
          'service_offering_id': 'srv-1',
          'service_snapshot': {'title': 'Servis AC'},
          'recipient_snapshot': {'name': 'Pelanggan', 'phone': '08123'},
          'address_snapshot': {'street_address': 'Jl. A', 'city_code': 'JKT', 'city': 'Jakarta'},
          'complaint_text': 'Panas',
          'diagnosis_fee_idr': 50000,
          'status': orderStatus,
        },
        'schedule': {'start_at': '2026-12-11T09:00:00+07:00'},
      };

      final mockClient = MockClient((req) async {
        calls.add('${req.method} ${req.url.path}');
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks')) {
          return okJson([buildTask()]);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks/asg-lc-1')) {
          return okJson(buildTask());
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/respond')) {
          assignmentStatus = 'ACCEPTED';
          orderStatus = 'WORKER_ACCEPTED';
          return okJson({'status': 'ACCEPTED'});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/visit')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final act = body['action'];
          orderStatus = switch (act) {
            'OTW' => 'WORKER_ON_THE_WAY',
            'ARRIVED' => 'WORKER_ARRIVED',
            'START_DIAGNOSIS' => 'DIAGNOSIS_IN_PROGRESS',
            _ => 'EXECUTION_IN_PROGRESS',
          };
          return okJson({'status': act});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/diagnosis')) {
          orderStatus = 'DIAGNOSIS_SUBMITTED';
          return okJson({'status': 'DIAGNOSIS_SUBMITTED'});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/orders/ord-lc-1/consent')) {
          orderStatus = 'EXECUTION_IN_PROGRESS';
          return okJson({'decision': 'APPROVED'});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/execution/finish')) {
          orderStatus = 'WAITING_WORKER_CLOSE_VISIT';
          return okJson({'status': 'WAITING_WORKER_CLOSE_VISIT'});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/visit/close')) {
          orderStatus = 'AWAITING_CUSTOMER_CONFIRMATION';
          return okJson({'status': 'AWAITING_CUSTOMER_CONFIRMATION'});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/issues')) {
          return okJson({'id': 'iss-lc-1'}, 201);
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/media')) {
          return okJson({'url': '/storage/worker_media/ev.jpg', 'path': 'ev.jpg'}, 201);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/warranty-jobs')) {
          return okJson([
            {'id': 'wjob-lc-1', 'case_id': 'c-1', 'source_order_id': 'ord-lc-1', 'status': warrantyStatus},
          ]);
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/warranty-jobs/wjob-lc-1/complete')) {
          warrantyStatus = 'COMPLETED';
          return okJson({'id': 'wjob-lc-1', 'case_id': 'c-1', 'source_order_id': 'ord-lc-1', 'status': 'COMPLETED'});
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/availability')) {
          return okJson({'status': 'AVAILABLE', 'organization_id': 'org-1', 'organization_name': 'Mitra LC'});
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/check-ins')) {
          return okJson({
            'today_checkin': null,
            'schedule_rule': {'expected_time': '08:30', 'grace_minutes': 15, 'timezone': 'Asia/Jakarta'},
            'summary': {'total_days': 3, 'on_time_count': 2, 'late_count': 1, 'punctuality_rate_percent': 67},
            'items': [],
          });
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/location')) {
          return okJson({'is_tracking': gpsTracking});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/location')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          gpsTracking = body['is_tracking'] == true;
          return okJson({'is_tracking': gpsTracking, 'latitude': -6.26, 'longitude': 106.81, 'accuracy_m': 11});
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-lc-1/location')) {
          return okJson({'ok': true});
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      final orderJasaApi = OrderJasaApiService(
        client: apiClient,
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );
      final workerIdentityApi = WorkerIdentityApiService(
        client: apiClient,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );
      final streamCtrl = StreamController<WorkerGpsSample>.broadcast();
      addTearDown(streamCtrl.close);
      final locationHelper = WorkerLocationSyncHelper(
        workerIdentityApi: workerIdentityApi,
        orderJasaApi: orderJasaApi,
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        fetchCurrentSample: () async => WorkerGpsSample(
          latitude: -6.26,
          longitude: 106.81,
          accuracyMeters: 11,
          timestamp: DateTime.utc(2026, 12, 11, 2, 0),
        ),
        positionStreamFactory: ({bool isOtwActive = false}) => streamCtrl.stream,
      );

      final controller = WorkerPortalController(
        orderJasaApi: orderJasaApi,
        workerIdentityApi: workerIdentityApi,
        locationHelper: locationHelper,
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      await controller.syncRemote();
      expect(controller.orders.single.subStatus, ServiceOrderSubStatus.assignedPending);

      final accepted = await controller.respondAssignmentAsync('ord-lc-1', decision: 'ACCEPT');
      expect(accepted?.subStatus, ServiceOrderSubStatus.workerAccepted);

      await controller.triggerVisitActionAsync('ord-lc-1', action: 'OTW');
      expect(locationHelper.isTrackingStreamActive, isTrue);

      await controller.triggerVisitActionAsync('ord-lc-1', action: 'ARRIVED');
      expect(locationHelper.isTrackingStreamActive, isFalse);

      final diag = await controller.submitDiagnosisAsync('ord-lc-1', payload: {'findings_summary': 'Rusak'});
      expect(diag?.subStatus, ServiceOrderSubStatus.waitingCustomerConsent);

      final consented = await controller.recordInPersonConsentAsync('ord-lc-1');
      expect(consented?.subStatus, ServiceOrderSubStatus.executing);

      final uploadedUrl = await controller.uploadMedia(
        fileBytes: const [1, 2, 3],
        fileName: 'ev.jpg',
        purpose: 'EXECUTION',
      );
      expect(uploadedUrl, '/storage/worker_media/ev.jpg');

      final finished = await controller.finishExecutionAsync('ord-lc-1', payload: {'execution_notes': 'OK'});
      expect(finished?.subStatus, ServiceOrderSubStatus.waitingWorkerCloseVisit);

      final closed = await controller.closeVisitAsync('ord-lc-1');
      expect(closed?.subStatus, ServiceOrderSubStatus.awaitingCustomerConfirmation);

      final issueOk = await controller.submitPaymentIssueAsync(
        'ord-lc-1',
        issueKind: 'PAYMENT_DELAY',
        description: 'QRIS gangguan',
      );
      expect(issueOk, isTrue);

      final completedWarranty = await controller.performWarrantyActionAsync(
        'wjob-lc-1',
        action: 'complete',
        completionEvidence: uploadedUrl,
        notes: 'Garansi selesai',
      );
      expect(completedWarranty?.status, WorkerReworkStatus.done);

      expect(controller.gpsTelemetry.isActive, isTrue);
      expect(await controller.toggleGpsTrackingAsync(), isTrue);
      expect(controller.gpsTelemetry.isActive, isFalse);
      expect(await controller.toggleGpsTrackingAsync(), isTrue);
      expect(controller.gpsTelemetry.isActive, isTrue);

      await controller.loadCheckInRecap(month: 12, year: 2026);
      expect(controller.checkInOverview?.summary.punctualityRatePercent, 67);
      expect(calls, contains('POST /api/v1/order-jasa/worker/media'));
      expect(calls, contains('POST /api/v1/order-jasa/worker/tasks/asg-lc-1/issues'));
    });

    test('pre-login constructed controller resets _gpsTelemetry to idle when GET /worker/location fails on first syncRemote', () async {
      var isLive = false;
      var streamFactoryCalls = 0;

      final mockClient = MockClient((req) async {
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks')) {
          return okJson([
            {
              'assignment_id': 'asg-otw-1',
              'attempt_no': 1,
              'worker_id': 'wrk-1',
              'provider_org_id': 'org-1',
              'status': 'ACCEPTED',
              'order': {
                'id': 'ord-otw-1',
                'order_no': '#JSA-OTW-01',
                'provider_org_id': 'org-1',
                'provider_name': 'Mitra Sejuk',
                'service_offering_id': 'srv-1',
                'service_snapshot': {'title': 'Servis AC'},
                'recipient_snapshot': {'name': 'Pelanggan', 'phone': '0812'},
                'address_snapshot': {'street_address': 'Jl. A', 'city_code': 'JKT', 'city': 'Jakarta'},
                'complaint_text': 'Panas',
                'diagnosis_fee_idr': 50000,
                'status': 'WORKER_ON_THE_WAY',
              },
              'schedule': {'start_at': '2026-12-11T09:00:00+07:00'},
              'visit': {'status': 'OTW'},
            },
          ]);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/warranty-jobs')) {
          return okJson([]);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/availability')) {
          return okJson({'status': 'AVAILABLE', 'organization_id': 'org-1', 'organization_name': 'Mitra Sejuk'});
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/check-ins')) {
          return okJson({
            'today_checkin': null,
            'schedule_rule': {'expected_time': '08:30', 'grace_minutes': 15, 'timezone': 'Asia/Jakarta'},
            'summary': {'total_days': 0, 'on_time_count': 0, 'late_count': 0, 'punctuality_rate_percent': 0},
            'items': [],
          });
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/location')) {
          return http.Response(jsonEncode({'success': false, 'message': 'Location service down'}), 500);
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      final locationHelper = WorkerLocationSyncHelper(
        positionStreamFactory: ({bool isOtwActive = false}) {
          streamFactoryCalls++;
          return const Stream<WorkerGpsSample>.empty();
        },
      );
      final controller = WorkerPortalController(
        orderJasaApi: OrderJasaApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        ),
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        locationHelper: locationHelper,
        canUseRemote: () => isLive,
      );
      addTearDown(controller.dispose);

      // Constructed pre-login: mock telemetry starts active, then login flips canUseRemote -> true.
      expect(controller.gpsTelemetry.isActive, isTrue);
      isLive = true;

      await controller.syncRemote();

      expect(controller.gpsTelemetry.isActive, isFalse);
      expect(controller.gpsTelemetry.statusCode, 'TRACKING_OFF');
      expect(controller.gpsTelemetry.coordinateLabel, 'Belum tersedia');
      expect(locationHelper.isTrackingStreamActive, isFalse);
      expect(streamFactoryCalls, 0);
    });

    test('resetForLogout discards in-flight toggleAvailabilityAsync and submitTripDelayAsync responses', () async {
      final availGate = Completer<void>();
      final delayGate = Completer<void>();

      final mockClient = MockClient((req) async {
        if (req.method == 'PATCH' && req.url.path.endsWith('/worker/availability')) {
          await availGate.future;
          return okJson({
            'status': 'UNAVAILABLE',
            'organization_id': 'org-1',
            'organization_name': 'Mitra Lama',
          });
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-inf-1/delay')) {
          await delayGate.future;
          return okJson({
            'assignment_id': 'asg-inf-1',
            'attempt_no': 1,
            'worker_id': 'wrk-1',
            'provider_org_id': 'org-1',
            'status': 'ACCEPTED',
            'order': {
              'id': 'ord-inf-1',
              'order_no': '#JSA-INF-01',
              'provider_org_id': 'org-1',
              'provider_name': 'Mitra Lama',
              'service_offering_id': 'srv-1',
              'service_snapshot': {'title': 'Servis AC'},
              'recipient_snapshot': {'name': 'Pelanggan', 'phone': '0812'},
              'address_snapshot': {'street_address': 'Jl. A', 'city_code': 'JKT', 'city': 'Jakarta'},
              'complaint_text': 'Panas',
              'diagnosis_fee_idr': 50000,
              'status': 'WORKER_ON_THE_WAY',
            },
            'schedule': {'start_at': '2026-12-11T09:00:00+07:00'},
            'visit': {'status': 'OTW', 'delay_minutes': 25, 'delay_reason': 'Macet'},
          });
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      final controller = WorkerPortalController(
        orderJasaApi: OrderJasaApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        ),
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      final availFuture = controller.toggleAvailabilityAsync();
      final delayFuture = controller.submitTripDelayAsync(
        'asg-inf-1',
        delayMinutes: 25,
        reason: 'Macet',
      );
      await pumpEventQueue();

      // Logout happens while both API calls are still in flight.
      controller.resetForLogout();
      expect(controller.isAvailable, isTrue);
      expect(controller.orders, isEmpty);
      expect(controller.availabilitySnapshot, isNull);
      expect(controller.isSubmitting, isFalse);

      // Complete both late responses and verify post-logout state remains untouched.
      availGate.complete();
      delayGate.complete();
      final availRes = await availFuture;
      final delayRes = await delayFuture;

      expect(availRes, isFalse);
      expect(delayRes, isNull);
      expect(controller.isAvailable, isTrue);
      expect(controller.availabilitySnapshot, isNull);
      expect(controller.orders, isEmpty);
      expect(controller.actionErrorMessage, isNull);
    });
  });
}
