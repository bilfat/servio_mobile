import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/app_controller_registry.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/services/ai_api_service.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/notifications/services/notification_json_mappers.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_notification_controller.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_order_transitions.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_identity_api_service.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_location_sync_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('WorkerPortalController handles 05B Worker transitions, guards, and customerOwn Rp0 rule', () {
    final controller = WorkerPortalController();

    expect(controller.ongoingOrders, isNotEmpty);
    expect(controller.jobsForTab(WorkerJobTab.incoming).length, 1);
    expect(controller.jobsForTab(WorkerJobTab.scheduled).length, 1);

    // Future scheduled job can start OTW on Hari-H parity.
    final futureTripController = WorkerPortalController();
    final futureOtw = futureTripController.startTrip('ord-w03');
    expect(futureOtw?.subStatus, ServiceOrderSubStatus.workerOtw);

    // Reject requires non-empty reason; valid rejection moves to history.
    expect(
      () => controller.rejectAssignment('ord-w01', reason: '   '),
      throwsArgumentError,
    );

    // Happy-path 05B Worker lifecycle on ord-w01:
    final accepted = controller.acceptAssignment('ord-w01');
    expect(accepted?.subStatus, ServiceOrderSubStatus.workerAccepted);

    final otw = controller.startTrip('ord-w01');
    expect(otw?.subStatus, ServiceOrderSubStatus.workerOtw);
    expect(otw?.trackingActive, isTrue);

    final arrived = controller.arriveAtLocation('ord-w01');
    expect(arrived?.subStatus, ServiceOrderSubStatus.workerArrived);

    final diagnosed = controller.submitDiagnosis(
      'ord-w01',
      findings: 'Kapasitor lemah dan freon kurang',
      workItems: const [
        ServiceOrderWorkItem(
          id: 'w1',
          title: 'Ganti Kapasitor & Isi Freon',
          description: 'Kerja standar',
          price: 150000,
        ),
      ],
      spareparts: const [
        ServiceOrderSparepartItem(
          id: 's1',
          name: 'Kapasitor Milik Pelanggan',
          sku: 'CUS-CAP',
          quantity: 1,
          baseUnitPrice: 90000,
          source: SparepartSource.customerOwn,
        ),
      ],
      inPersonApproved: false,
    );
    expect(diagnosed?.subStatus, ServiceOrderSubStatus.waitingCustomerConsent);
    expect(diagnosed?.diagnosis?.spareparts.first.effectiveUnitPrice, 0);

    final consented = controller.recordInPersonConsent(
      'ord-w01',
      notes: 'Pelanggan setuju di tempat',
    );
    expect(consented?.subStatus, ServiceOrderSubStatus.executing);

    // Finish requires >= 1 before photo, >= 1 after photo, summary & testResults.
    expect(
      () => controller.finishExecution(
        'ord-w01',
        beforePhotos: const [],
        afterPhotos: const ['after.jpg'],
        workSummary: 'Selesai',
        testResults: 'Suhu 13C',
      ),
      throwsArgumentError,
    );

    final finished = controller.finishExecution(
      'ord-w01',
      beforePhotos: const ['before.jpg'],
      afterPhotos: const ['after.jpg'],
      workSummary: 'Kapasitor diganti dan unit diuji normal',
      testResults: 'Tekanan 140 PSI, suhu 13.5 C',
    );
    expect(
      finished?.subStatus,
      ServiceOrderSubStatus.executionPending,
    );

    // Pre-paid executing job ord-w08 transitions straight to waitingWorkerCloseVisit then awaitingCustomerConfirmation.
    final finishedPaid = controller.finishExecution(
      'ord-w08',
      beforePhotos: const ['before.jpg'],
      afterPhotos: const ['after.jpg'],
      workSummary: 'Flaring pipa dan pengisian freon selesai',
      testResults: '145 PSI, 13.4 C',
    );
    expect(
      finishedPaid?.subStatus,
      ServiceOrderSubStatus.waitingWorkerCloseVisit,
    );
    final closedW08 = controller.closeVisit('ord-w08');
    expect(
      closedW08?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );

    // Close already paid waitingWorkerCloseVisit job ord-w09.
    final closedW09 = controller.closeVisit('ord-w09');
    expect(
      closedW09?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );

    // Report payment issue requires >= 5 chars description.
    expect(
      () => controller.reportPaymentIssue(
        'ord-w10',
        issueKind: 'Kendala Pembayaran di Lokasi',
        description: 'abc',
      ),
      throwsArgumentError,
    );
    final issueReported = controller.reportPaymentIssue(
      'ord-w10',
      issueKind: 'Kendala Pembayaran di Lokasi',
      description: 'QRIS gangguan di lokasi, perlu tindak lanjut admin',
    );
    expect(
      issueReported?.subStatus,
      ServiceOrderSubStatus.awaitingCustomerConfirmation,
    );
  });

  test('WorkerPortalController handles rework, GPS, notifications & Worker chat', () {
    final controller = WorkerPortalController();

    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.accepted);
    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.otw);
    expect(controller.advanceRework('rwk-01')?.status, WorkerReworkStatus.inProgress);
    final completedRework = controller.completeRework(
      'rwk-01',
      completionPhoto: 'rework_ac_normal_13c.jpg',
      completionNote: 'Flare dikencangkan & freon aman 145 PSI.',
    );
    expect(completedRework?.status, WorkerReworkStatus.done);

    controller.toggleGpsTracking();
    expect(controller.gpsTelemetry.isActive, isFalse);
    controller.toggleGpsTracking();
    expect(controller.gpsTelemetry.isActive, isTrue);

    final notifs = WorkerNotificationController();
    expect(notifs.unreadCount, 2);
    notifs.markAllRead();
    expect(notifs.unreadCount, 0);

    final workerChat = ChatController.forWorker();
    expect(workerChat.conversations.length, greaterThanOrEqualTo(3));
    expect(workerChat.totalUnreadCount, 2);
  });

  group('Task 6 Live Worker Controller, Location, Mappers & Registry', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'servio_auth_bearer_token': 'wrk_live_token_123',
      });
    });

    http.Response okJson(Object data, [int code = 200]) =>
        http.Response(jsonEncode({'success': true, 'data': data}), code);

    Map<String, dynamic> taskPayload({
      String assignmentId = 'asg-1',
      String orderId = 'ord-live-1',
      String orderNo = '#JSA-LIVE-01',
      String status = 'WORKER_ACCEPTED',
      String assignmentStatus = 'ACCEPTED',
      int? delayMinutes,
      String? delayReason,
    }) {
      return <String, dynamic>{
        'assignment_id': assignmentId,
        'attempt_no': 1,
        'worker_id': 'wrk-1',
        'provider_org_id': 'org-1',
        'status': assignmentStatus,
        'assigned_at': '2026-12-11T07:00:00Z',
        'order': <String, dynamic>{
          'id': orderId,
          'order_no': orderNo,
          'provider_org_id': 'org-1',
          'provider_name': 'Sejuk Jaya Teknik',
          'service_offering_id': 'srv-1',
          'service_snapshot': {'title': 'Servis AC Split', 'category_name': 'Pendingin & AC'},
          'recipient_snapshot': {'name': 'Rina Pelanggan', 'phone': '08123456789'},
          'address_snapshot': {
            'street_address': 'Jl. Kemang Raya No. 1',
            'city_code': 'JKT-SELATAN',
            'city': 'Jakarta Selatan',
            'latitude': -6.27,
            'longitude': 106.82,
          },
          'complaint_text': 'Tidak dingin',
          'diagnosis_fee_idr': 50000,
          'status': status,
        },
        'schedule': {'start_at': '2026-12-11T09:00:00+07:00', 'end_at': '2026-12-11T11:00:00+07:00'},
        'visit': <String, dynamic>{
          'status': status == 'WORKER_ON_THE_WAY' ? 'OTW' : 'PENDING',
          if (delayMinutes != null) 'delay_minutes': delayMinutes,
          if (delayReason != null) 'delay_reason': delayReason,
          if (delayMinutes != null) 'delayed_at': '2026-12-11T08:45:00+07:00',
        },
      };
    }

    test('(a) live mode syncRemote loads tasks, reworks, availability, check-ins & location without mocks', () async {
      var failAll = false;
      final mockClient = MockClient((req) async {
        if (failAll) {
          return http.Response(jsonEncode({'success': false, 'message': 'Server gangguan'}), 500);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks')) {
          return okJson([taskPayload(assignmentId: 'asg-1', orderId: 'ord-live-1')]);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/warranty-jobs')) {
          return okJson([
            {
              'id': 'wjob-live-1',
              'case_id': 'case-1',
              'case_number': 'CLM-LIVE-01',
              'source_order_id': 'ord-src-1',
              'order_no': 'JSA-001',
              'status': 'ASSIGNED',
            },
          ]);
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/availability')) {
          return okJson({'status': 'AVAILABLE', 'organization_id': 'org-1', 'organization_name': 'Sejuk Jaya Teknik'});
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/check-ins')) {
          return okJson({
            'today_checkin': {
              'id': 'chk-today',
              'organization_id': 'org-1',
              'membership_id': 'mem-1',
              'worker_user_id': 'wrk-1',
              'work_date': '2026-12-11',
              'checked_in_at': '2026-12-11T08:15:00+07:00',
              'expected_time': '08:30',
              'grace_minutes': 15,
              'status': 'ON_TIME',
              'late_minutes': 0,
              'latitude': -6.2615,
              'longitude': 106.8106,
              'location_label': 'Workshop Kemang',
            },
            'schedule_rule': {'expected_time': '08:30', 'grace_minutes': 15, 'timezone': 'Asia/Jakarta'},
            'summary': {'total_days': 5, 'on_time_count': 5, 'late_count': 0, 'punctuality_rate_percent': 100},
            'items': [],
          });
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/location')) {
          return okJson({
            'is_tracking': false,
            'latitude': -6.2615,
            'longitude': 106.8106,
            'accuracy_m': 8,
            'address': 'Kemang',
            'updated_at': '2026-12-11T08:20:00Z',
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
        locationHelper: WorkerLocationSyncHelper(
          isLocationServiceEnabled: () async => true,
          checkPermission: () async => LocationPermission.whileInUse,
          fetchCurrentSample: () async => WorkerGpsSample(
            latitude: -6.2615,
            longitude: 106.8106,
            accuracyMeters: 8,
            timestamp: DateTime.utc(2026, 12, 11, 1, 20),
          ),
        ),
      );
      addTearDown(controller.dispose);

      expect(controller.orders, isEmpty);
      expect(controller.reworks, isEmpty);

      await controller.syncRemote();

      expect(controller.actionErrorMessage, isNull);
      expect(controller.orders.map((o) => o.id), ['ord-live-1']);
      expect(controller.reworks.map((r) => r.id), ['wjob-live-1']);
      expect(controller.isAvailable, isTrue);
      expect(controller.providerOrganizationName, 'Sejuk Jaya Teknik');
      expect(controller.checkInOverview?.scheduleRule.expectedTime, '08:30');
      expect(controller.checkInOverview?.todayCheckIn?.id, 'chk-today');
      expect(controller.isCheckedIn, isTrue);
      expect(controller.gpsTelemetry.lastAddress, 'Kemang');

      // Failure exposes readable error state without falling back to mocks.
      failAll = true;
      await controller.syncRemote();
      expect(controller.actionErrorMessage, isNotNull);
      expect(controller.orders.any((o) => o.id == 'ord-w01'), isFalse);
    });

    test('(b) real KPI counts compute completedMonthCount, diagnosisOnlyCompletedCount & fullRepairCompletedCount without +17/-3 offsets', () {
      final base = WorkerPortalController().orders.first;
      final completedFullRepair = base.copyWith(
        mainStatus: ServiceOrderMainStatus.completed,
        subStatus: ServiceOrderSubStatus.visitClosed,
        diagnosis: const ServiceOrderDiagnosis(
          version: 1,
          findings: 'Kapasitor rusak',
          rootCause: 'Aus',
          damagePhotoLabels: ['d.jpg'],
          workItems: [
            ServiceOrderWorkItem(
              id: 'w1',
              title: 'Ganti',
              description: 'Kerja',
              price: 150000,
            ),
          ],
          spareparts: [],
        ),
        proof: const ServiceOrderProof(
          summary: 'Selesai',
          testedParameters: [],
          beforeLabels: ['b.jpg'],
          afterLabels: ['a.jpg'],
          sopChecked: ['OK'],
          status: ProofReviewStatus.verified,
        ),
      );
      final completedDiagnosisOnly = ServiceOrderModel(
        id: 'ord-diag-only',
        orderNumber: '#JSA-DIAG-1',
        mainStatus: ServiceOrderMainStatus.completed,
        subStatus: ServiceOrderSubStatus.visitClosed,
        serviceId: 'srv-1',
        serviceTitle: 'Cek Unit',
        providerId: 'prv-1',
        providerName: 'Mitra',
        brand: 'LG',
        issueDetails: 'Mati total',
        addressStreet: 'Jl. Test',
        cityCode: 'JKT',
        cityLabel: 'Jakarta',
        scheduleMode: 'NANTI',
        scheduledDateLabel: 'Hari ini',
        scheduledTimeLabel: '10:00 WIB',
        surveyFee: 50000,
        diagnosis: const ServiceOrderDiagnosis(
          version: 1,
          findings: 'Kompresor jebol, tidak layak perbaiki',
          rootCause: 'Usia unit',
          damagePhotoLabels: [],
          workItems: [],
          spareparts: [],
        ),
      );

      final controller = WorkerPortalController(
        initialOrders: [completedFullRepair, completedDiagnosisOnly],
      );
      addTearDown(controller.dispose);

      expect(controller.completedMonthCount, 2);
      expect(controller.diagnosisOnlyCompletedCount, 1);
      expect(controller.fullRepairCompletedCount, 1);
    });

    test('(c) & (d) submitDailyCheckIn blocks on denied GPS permission without hitting :8001, then succeeds with GPS sample', () async {
      var checkInApiCalls = 0;
      var permission = LocationPermission.denied;

      final mockClient = MockClient((req) async {
        if (req.method == 'POST' && req.url.path.endsWith('/worker/check-in')) {
          checkInApiCalls++;
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['latitude'], -6.2615);
          expect(body['longitude'], 106.8106);
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'checkin': {
                  'id': 'chk-new-1',
                  'organization_id': 'org-1',
                  'membership_id': 'mem-1',
                  'worker_user_id': 'wrk-1',
                  'work_date': '2026-12-11',
                  'checked_in_at': '2026-12-11T08:10:00+07:00',
                  'expected_time': '08:30',
                  'grace_minutes': 15,
                  'status': 'ON_TIME',
                  'late_minutes': 0,
                  'latitude': -6.2615,
                  'longitude': 106.8106,
                  'accuracy_m': 9,
                  'location_label': 'Kemang',
                },
                'summary': {
                  'total_days': 1,
                  'on_time_count': 1,
                  'late_count': 0,
                  'punctuality_rate_percent': 100,
                },
              },
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      final locationHelper = WorkerLocationSyncHelper(
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => permission,
        requestPermission: () async => permission,
        fetchCurrentSample: () async => WorkerGpsSample(
          latitude: -6.2615,
          longitude: 106.8106,
          accuracyMeters: 9,
          timestamp: DateTime.utc(2026, 12, 11, 1, 10),
        ),
      );
      final controller = WorkerPortalController(
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        locationHelper: locationHelper,
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      // (c) Denied permission -> fails cleanly without calling /worker/check-in
      final deniedRes = await controller.submitDailyCheckIn(locationLabel: 'Kemang');
      expect(deniedRes.success, isFalse);
      expect(deniedRes.message.toLowerCase(), contains('izin lokasi'));
      expect(checkInApiCalls, 0);
      expect(controller.isCheckedIn, isFalse);

      // (d) Granted permission -> calls POST /worker/check-in & updates state
      permission = LocationPermission.whileInUse;
      final okRes = await controller.submitDailyCheckIn(locationLabel: 'Kemang');
      expect(okRes.success, isTrue);
      expect(okRes.message, contains('Tepat Waktu'));
      expect(okRes.record?.id, 'chk-new-1');
      expect(checkInApiCalls, 1);
      expect(controller.isCheckedIn, isTrue);
      expect(controller.checkInOverview?.todayCheckIn?.id, 'chk-new-1');
    });

    test('(e) toggleAvailabilityAsync calls PATCH /worker/availability and reverts on server error', () async {
      var shouldFail = false;
      final sentStatuses = <String>[];

      final mockClient = MockClient((req) async {
        if (req.method == 'PATCH' && req.url.path.endsWith('/worker/availability')) {
          if (shouldFail) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Gagal ubah status'}),
              500,
            );
          }
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          final status = body['status'].toString();
          sentStatuses.add(status);
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status': status,
                'organization_id': 'org-1',
                'organization_name': 'Sejuk Jaya Teknik',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: TokenStorage());
      final controller = WorkerPortalController(
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      expect(controller.isAvailable, isTrue);
      final ok = await controller.toggleAvailabilityAsync();
      expect(ok, isTrue);
      expect(controller.isAvailable, isFalse);
      expect(sentStatuses, ['UNAVAILABLE']);

      shouldFail = true;
      final failed = await controller.toggleAvailabilityAsync();
      expect(failed, isFalse);
      expect(controller.isAvailable, isFalse); // Reverted cleanly
      expect(controller.actionErrorMessage, 'Gagal ubah status');
    });

    test('(f) submitTripDelayAsync, proposeFollowUpDraftAsync, triggerVisitActionAsync(OTW) & WorkerOrderTransitions.reportTripDelay', () async {
      final calledEndpoints = <String>[];
      var currentOrderStatus = 'WORKER_ACCEPTED';
      int? currentDelayMinutes;
      String? currentDelayReason;

      final mockClient = MockClient((req) async {
        calledEndpoints.add('${req.method} ${req.url.path}');
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                taskPayload(
                  assignmentId: 'asg-99',
                  orderId: 'ord-99',
                  status: currentOrderStatus,
                  delayMinutes: currentDelayMinutes,
                  delayReason: currentDelayReason,
                ),
              ],
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks/asg-99')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': taskPayload(
                assignmentId: 'asg-99',
                orderId: 'ord-99',
                status: currentOrderStatus,
                delayMinutes: currentDelayMinutes,
                delayReason: currentDelayReason,
              ),
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-99/visit')) {
          currentOrderStatus = 'WORKER_ON_THE_WAY';
          return http.Response(jsonEncode({'success': true, 'data': {'status': 'OTW'}}), 200);
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-99/delay')) {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          currentDelayMinutes = body['delay_minutes'] as int;
          currentDelayReason = body['reason'] as String;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': taskPayload(
                assignmentId: 'asg-99',
                orderId: 'ord-99',
                status: currentOrderStatus,
                delayMinutes: currentDelayMinutes,
                delayReason: currentDelayReason,
              ),
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-99/follow-up-draft')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'draft-99',
                'origin_order_id': 'ord-99',
                'service_offering_id': 'srv-1',
                'status': 'DRAFT',
                'eligibility_reason': 'SPAREPART_MISSING',
                'draft_snapshot': {
                  'notes': 'Perlu sparepart baru',
                  'recommended_date': '2026-12-14',
                  'recommended_slot': '10:00 - 12:00 WIB',
                  'diagnosis_summary': 'Kapasitor rusak',
                },
              },
            }),
            201,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/location')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'is_tracking': true,
                'latitude': -6.2615,
                'longitude': 106.8106,
                'accuracy_m': 10,
                'address': 'Kemang',
                'updated_at': '2026-12-11T09:00:00Z',
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path.endsWith('/worker/tasks/asg-99/location')) {
          return http.Response(jsonEncode({'success': true, 'data': {'ok': true}}), 200);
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
      final locationStream = StreamController<WorkerGpsSample>.broadcast();
      addTearDown(locationStream.close);

      final locationHelper = WorkerLocationSyncHelper(
        workerIdentityApi: workerIdentityApi,
        orderJasaApi: orderJasaApi,
        isLocationServiceEnabled: () async => true,
        checkPermission: () async => LocationPermission.whileInUse,
        fetchCurrentSample: () async => WorkerGpsSample(
          latitude: -6.2615,
          longitude: 106.8106,
          accuracyMeters: 10,
          timestamp: DateTime.utc(2026, 12, 11, 2, 0),
        ),
        positionStreamFactory: ({bool isOtwActive = false}) => locationStream.stream,
      );

      final controller = WorkerPortalController(
        orderJasaApi: orderJasaApi,
        workerIdentityApi: workerIdentityApi,
        locationHelper: locationHelper,
        canUseRemote: () => true,
      );
      addTearDown(controller.dispose);

      await controller.syncRemote();
      final otwOrder = await controller.triggerVisitActionAsync('ord-99', action: 'OTW');
      expect(otwOrder?.subStatus, ServiceOrderSubStatus.workerOtw);
      expect(calledEndpoints, contains('POST /api/v1/order-jasa/worker/tasks/asg-99/visit'));
      expect(calledEndpoints, contains('POST /api/v1/worker/location'));
      expect(calledEndpoints, contains('POST /api/v1/order-jasa/worker/tasks/asg-99/location'));

      final delayedOrder = await controller.submitTripDelayAsync(
        'ord-99',
        delayMinutes: 20,
        reason: 'Banjir di perempatan',
      );
      expect(delayedOrder?.delayMinutes, 20);
      expect(delayedOrder?.delayReason, 'Banjir di perempatan');
      expect(calledEndpoints, contains('POST /api/v1/order-jasa/worker/tasks/asg-99/delay'));

      final draft = await controller.proposeFollowUpDraftAsync(
        'ord-99',
        payload: {'notes': 'Perlu sparepart baru'},
      );
      expect(draft?.draftId, 'draft-99');
      expect(controller.findJobById('ord-99')?.followUpDraft?.draftId, 'draft-99');
      expect(calledEndpoints, contains('POST /api/v1/order-jasa/worker/tasks/asg-99/follow-up-draft'));

      // Also verify pure WorkerOrderTransitions.reportTripDelay persists delay fields
      final localDelayed = WorkerOrderTransitions.reportTripDelay(
        otwOrder!,
        delayMinutes: 15,
        reason: 'Macet padat',
      );
      expect(localDelayed?.delayMinutes, 15);
      expect(localDelayed?.delayReason, 'Macet padat');
      expect(localDelayed?.delayedAtLabel, isNotEmpty);
    });

    test('(g) NotificationJsonMappers maps new worker events, tracking/assignment metadata & follow-up routes', () {
      expect(
        NotificationJsonMappers.toWorkerCategory({
          'category': 'ORDER',
          'event_type': 'visit.delayed',
          'title': 'Keterlambatan Perjalanan',
        }),
        WorkerNotificationCategory.assignment,
      );
      expect(
        NotificationJsonMappers.toWorkerCategory({
          'category': 'ORDER',
          'event_type': 'followup.proposed',
          'title': 'Usulan Jadwal Lanjutan',
        }),
        WorkerNotificationCategory.assignment,
      );
      expect(
        NotificationJsonMappers.toWorkerCategory({
          'category': 'SYSTEM',
          'event_type': 'worker.availability.changed',
          'title': 'Status Kesiapan Berubah',
        }),
        WorkerNotificationCategory.assignment,
      );
      expect(
        NotificationJsonMappers.toWorkerCategory({
          'category': 'SYSTEM',
          'event_type': 'worker.checkin.recorded',
          'title': 'Check-in Shift Tercatat',
        }),
        WorkerNotificationCategory.assignment,
      );

      expect(
        NotificationJsonMappers.extractTargetJobId({
          'target_route': '/tracking/service/ord-trk-88',
        }),
        'ord-trk-88',
      );
      expect(
        NotificationJsonMappers.extractTargetJobId({
          'metadata': {'assignment_id': 'asg-meta-77'},
        }),
        'asg-meta-77',
      );
      expect(
        NotificationJsonMappers.resolveTargetRoute({
          'target_route': '/tracking/service/ord-trk-88',
        }),
        '/tracking/service/ord-trk-88',
      );
      expect(
        NotificationJsonMappers.resolveTargetRoute({
          'target_route': '/worker/jobs/ord-w-55',
        }),
        '/worker/jobs/ord-w-55',
      );
      expect(
        NotificationJsonMappers.resolveTargetRoute({
          'target_route': 'follow_up',
          'metadata': {'order_id': 'ord-fu-12'},
        }),
        '/orders/ord-fu-12',
      );
    });

    test('(h) AppControllerRegistry wires live workerPortalController, workerChatController (empty default), and workerLocationHelper', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/v1/auth/me') {
          return okJson({
            'id': 'wrk-reg-1',
            'fullName': 'Budi Teknisi',
            'email': 'budi@servio.id',
            'phone': '081234567890',
            'role': 'WORKER_TECHNICIAN',
            'status': 'ACTIVE',
            'activeOrganization': {'id': 'org-reg-1', 'name': 'Mitra Sejuk Reg'},
          });
        }
        if (req.url.path.endsWith('/worker/tasks')) {
          return okJson([taskPayload(assignmentId: 'asg-reg-1', orderId: 'ord-reg-1')]);
        }
        if (req.url.path.endsWith('/worker/availability')) {
          return okJson({'status': 'AVAILABLE', 'organization_id': 'org-reg-1', 'organization_name': 'Mitra Sejuk Reg'});
        }
        if (req.url.path.endsWith('/worker/check-ins')) {
          return okJson({
            'today_checkin': null,
            'schedule_rule': {'expected_time': '08:30', 'grace_minutes': 15, 'timezone': 'Asia/Jakarta'},
            'summary': {'total_days': 0, 'on_time_count': 0, 'late_count': 0, 'punctuality_rate_percent': 0},
            'items': [],
          });
        }
        if (req.url.path.endsWith('/worker/location')) return okJson({'is_tracking': false});
        if (req.url.path.endsWith('/notifications')) return okJson({'items': [], 'unread_count': 0});
        return okJson([]);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: tokenStorage);
      final session = AppSessionController(
        authService: AuthApiService(client: apiClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        enableLocalDemoFallback: false,
      );
      await session.loadInitialState();

      final registry = AppControllerRegistry(
        injectedSessionController: session,
        injectedDiscoveryController: DiscoveryCatalogController(useRemoteApi: false),
        injectedAiService: AiApiService(httpClient: mockClient, tokenStorage: tokenStorage),
        injectedApiClient: apiClient,
        injectedTokenStorage: tokenStorage,
      );
      addTearDown(() {
        registry.dispose();
        session.dispose();
      });

      // Live workerChatController starts empty (NOT ChatController.forWorker() mock inbox).
      expect(registry.workerChatController.conversations, isEmpty);
      expect(registry.workerChatController.hasRemoteSupport, isFalse);

      registry.init();
      await pumpEventQueue();

      expect(registry.workerPortalController.orders.map((o) => o.id), ['ord-reg-1']);
      expect(registry.workerPortalController.providerOrganizationName, 'Mitra Sejuk Reg');
      expect(registry.workerChatController.hasRemoteSupport, isTrue);

      await session.logout();
      expect(registry.workerPortalController.orders, isEmpty);
    });

    test('(i) AppSessionController.updateProfile(clearAvatar: true) sends clear_avatar and clears avatarUrl', () async {
      late Map<String, dynamic> sentBody;
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/v1/auth/me') {
          return okJson({
            'id': 'wrk-av-1',
            'fullName': 'Ahmad Teknisi',
            'email': 'ahmad@servio.id',
            'phone': '081234567890',
            'role': 'WORKER_TECHNICIAN',
            'status': 'ACTIVE',
            'photo_url': '/storage/avatars/old.jpg',
          });
        }
        if (req.method == 'PATCH' && req.url.path == '/api/v1/profiles/me') {
          sentBody = jsonDecode(req.body) as Map<String, dynamic>;
          return okJson({
            'id': 'wrk-av-1',
            'fullName': 'Ahmad Teknisi',
            'email': 'ahmad@servio.id',
            'phone': '081234567890',
            'role': 'WORKER_TECHNICIAN',
            'status': 'ACTIVE',
            'photo_url': null,
          });
        }
        return http.Response('{}', 404);
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        enableLocalDemoFallback: false,
      );
      addTearDown(session.dispose);

      await session.loadInitialState();
      expect(session.currentUser?.avatarUrl, '/storage/avatars/old.jpg');

      final res = await session.updateProfile(
        displayName: 'Ahmad Teknisi',
        clearAvatar: true,
      );
      expect(res.isSuccess, isTrue);
      expect(sentBody['clear_avatar'], isTrue);
      expect(session.currentUser?.avatarUrl, isNull);
    });

    test('(i) loadReadinessPreference does not overwrite synced remote availability', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        WorkerPortalController.readinessPrefKey: false,
      });

      final mockClient = MockClient((req) async {
        if (req.url.path == '/api/v1/worker/availability') {
          return okJson({
            'availability_status': 'AVAILABLE',
            'organization_id': 'org-1',
            'organization_name': 'Mitra Uji',
          });
        }
        if (req.url.path == '/api/v1/worker/check-ins') {
          return okJson({'items': <dynamic>[]});
        }
        if (req.url.path == '/api/v1/order-jasa/worker/tasks') {
          return okJson(<dynamic>[]);
        }
        if (req.url.path == '/api/v1/order-jasa/worker/warranty-jobs') {
          return okJson(<dynamic>[]);
        }
        return http.Response('{}', 404);
      });

      final tokenStorage = TokenStorage();
      await tokenStorage.saveToken('tok-worker');
      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: tokenStorage);

      final ctrl = WorkerPortalController(
        canUseRemote: () => true,
        orderJasaApi: OrderJasaApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
        ),
        workerIdentityApi: WorkerIdentityApiService(
          client: apiClient,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
      );
      addTearDown(ctrl.dispose);

      await ctrl.syncRemote();
      expect(ctrl.isAvailable, isTrue);
      expect(ctrl.isOnline, isTrue);

      await ctrl.loadReadinessPreference();
      expect(ctrl.isAvailable, isTrue);
      expect(ctrl.isOnline, isTrue);
    });
  });
}
