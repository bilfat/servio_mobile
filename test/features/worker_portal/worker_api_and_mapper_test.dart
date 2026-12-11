import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_json_mappers.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_identity_api_service.dart';

Map<String, dynamic> _workerTaskFixture({
  String assignmentId = 'asg-active-2',
  int attemptNo = 2,
  String assignmentStatus = 'ACCEPTED',
  String assignedAt = '2026-12-11T08:00:00Z',
  String orderId = 'ord-uuid-100',
  String orderNo = 'JSA-2026-100',
  String orderStatus = 'WORKER_ON_THE_WAY',
  int? delayMinutes = 15,
  String? delayReason = 'Macet di Jl. Kemang Raya',
  bool includeFollowUpDraft = true,
}) {
  return <String, dynamic>{
    'assignment_id': assignmentId,
    'attempt_no': attemptNo,
    'worker_id': 'wrk-user-01',
    'provider_org_id': 'org-sejuk-01',
    'provider_owner_user_id': 'owner-user-99',
    'status': assignmentStatus,
    'assigned_at': assignedAt,
    'response_due_at': '2026-12-11T08:30:00Z',
    'accepted_at': '2026-12-11T08:05:00Z',
    'order': <String, dynamic>{
      'id': orderId,
      'order_no': orderNo,
      'customer_id': 'cust-user-77',
      'provider_org_id': 'org-sejuk-01',
      'provider_owner_user_id': 'owner-user-99',
      'provider_name': 'Sejuk Jaya Teknik',
      'service_offering_id': 'srv-ac-split',
      'service_snapshot': <String, dynamic>{
        'title': 'Cuci & Perbaikan AC Split',
        'category_name': 'Pendingin & AC',
        'subcategory_name': 'AC Split Inverter',
        'mode': 'HOME_SERVICE',
      },
      'recipient_snapshot': <String, dynamic>{
        'name': 'Rina Pelanggan',
        'phone': '+628123456789',
      },
      'address_snapshot': <String, dynamic>{
        'street_address': 'Jl. Kemang Timur No. 12',
        'notes': 'Pagar hitam dekat taman',
        'city_code': 'JKT-SELATAN',
        'city': 'Jakarta Selatan',
        'latitude': -6.2698,
        'longitude': 106.8194,
      },
      'complaint_text': 'AC tidak dingin dan meneteskan air.',
      'symptoms': <String, dynamic>{
        'brand': 'Daikin Inverter 1 PK',
        'issues': <String>['Tidak dingin', 'Air menetes'],
      },
      'customer_media_refs': <String>[
        '/storage/customer_media/ac_1.jpg',
        '/storage/customer_media/ac_2.jpg',
      ],
      'diagnosis_fee_idr': 50000,
      'fee_worker_idr': 85000,
      'status': orderStatus,
      'follow_up_draft': includeFollowUpDraft
          ? <String, dynamic>{
              'id': 'draft-ulid-01',
              'origin_order_id': orderId,
              'service_offering_id': 'srv-ac-split',
              'status': 'DRAFT',
              'eligibility_reason': 'SPAREPART_OR_FOLLOWUP',
              'draft_snapshot': <String, dynamic>{
                'notes': 'Perlu ganti kapasitor 25uF di kunjungan lanjutan.',
                'recommended_parts': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'id': 'part-1',
                    'name': 'Kapasitor 25uF',
                    'sku': 'CAP-25UF',
                    'qty': 1,
                    'unit_price': 120000,
                    'source': 'PROVIDER',
                  },
                ],
                'recommended_date': '2026-12-13',
                'recommended_slot': '09:00 - 11:00 WIB',
                'diagnosis_summary': 'Kapasitor kompresor lemah.',
              },
            }
          : null,
    },
    'schedule': <String, dynamic>{
      'start_at': '2026-12-11T09:00:00+07:00',
      'end_at': '2026-12-11T11:00:00+07:00',
      'timezone': 'Asia/Jakarta',
    },
    'visit': <String, dynamic>{
      'id': 'visit-01',
      'status': 'OTW',
      'last_worker_lat': -6.2615,
      'last_worker_lng': 106.8106,
      'eta_minutes': 12,
      'distance_km': 3.4,
      'delay_minutes': delayMinutes,
      'delay_reason': delayReason,
      'delayed_at': delayMinutes != null ? '2026-12-11T08:45:00+07:00' : null,
    },
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'wrk_test_token_2026',
    });
  });

  group('OrderJasa JSON Mappers (Worker + Tracking + Warranty)', () {
    test('deduplicateAndMapWorkerTasks picks active ACCEPTED/ASSIGNED attempt over older REJECTED attempt for same order.id', () {
      final rejectedOld = _workerTaskFixture(
        assignmentId: 'asg-old-1',
        attemptNo: 1,
        assignmentStatus: 'REJECTED',
        assignedAt: '2026-12-11T07:00:00Z',
        orderId: 'ord-dup-1',
        orderNo: 'JSA-DUP-1',
      );
      final acceptedActive = _workerTaskFixture(
        assignmentId: 'asg-active-2',
        attemptNo: 2,
        assignmentStatus: 'ACCEPTED',
        assignedAt: '2026-12-11T08:00:00Z',
        orderId: 'ord-dup-1',
        orderNo: 'JSA-DUP-1',
      );
      final anotherAssigned = _workerTaskFixture(
        assignmentId: 'asg-other-3',
        attemptNo: 1,
        assignmentStatus: 'ASSIGNED',
        assignedAt: '2026-12-11T09:00:00Z',
        orderId: 'ord-other-2',
        orderNo: 'JSA-OTH-2',
        orderStatus: 'ASSIGNED_WAITING_WORKER',
      );

      // Put accepted BEFORE rejected and newer order second to also verify sorting & priority.
      final mapped = deduplicateAndMapWorkerTasks(<Map<String, dynamic>>[
        acceptedActive,
        rejectedOld,
        anotherAssigned,
      ]);

      expect(mapped, hasLength(2));
      expect(mapped.first.id, 'ord-other-2');
      expect(mapped.first.assignmentId, 'asg-other-3');
      expect(mapped.first.assignmentStatus, 'ASSIGNED');

      final dupOrder = mapped.last;
      expect(dupOrder.id, 'ord-dup-1');
      expect(dupOrder.assignmentId, 'asg-active-2');
      expect(dupOrder.assignmentStatus, 'ACCEPTED');
    });

    test('mapWorkerTask maps full WorkerTaskResource fields, symptoms, coordinates, delay, and followUpDraft', () {
      final model = mapWorkerTask(_workerTaskFixture());

      expect(model.id, 'ord-uuid-100');
      expect(model.orderNumber, 'JSA-2026-100');
      expect(model.assignmentId, 'asg-active-2');
      expect(model.assignmentStatus, 'ACCEPTED');
      expect(model.assignedAtLabel, isNotNull);
      expect(model.responseDeadlineLabel, isNotNull);
      expect(model.workerId, 'wrk-user-01');
      expect(model.customerId, 'cust-user-77');
      expect(model.customerName, 'Rina Pelanggan');
      expect(model.customerPhone, '+628123456789');
      expect(model.providerOwnerUserId, 'owner-user-99');
      expect(model.attachmentNames, <String>[
        '/storage/customer_media/ac_1.jpg',
        '/storage/customer_media/ac_2.jpg',
      ]);
      expect(model.brand, 'Daikin Inverter 1 PK');
      expect(model.symptoms, containsAll(<String>['Tidak dingin', 'Air menetes']));
      expect(model.serviceMode, 'HOME_SERVICE');
      expect(model.subcategoryName, 'AC Split Inverter');
      expect(model.scheduleIsoDate, '2026-12-11');
      expect(model.feeWorker, 85000);
      expect(model.destinationLat, -6.2698);
      expect(model.destinationLng, 106.8194);
      expect(model.trackingLat, -6.2615);
      expect(model.trackingLng, 106.8106);
      expect(model.trackingEtaMinutes, 12);
      expect(model.trackingDistanceKm, 3.4);
      expect(model.delayMinutes, 15);
      expect(model.delayReason, 'Macet di Jl. Kemang Raya');
      expect(model.delayedAtLabel, isNotNull);

      final draft = model.followUpDraft;
      expect(draft, isNotNull);
      expect(draft!.draftId, 'draft-ulid-01');
      expect(draft.originalOrderId, 'ord-uuid-100');
      expect(draft.serviceId, 'srv-ac-split');
      expect(draft.status, 'DRAFT');
      expect(draft.eligibilityReason, 'SPAREPART_OR_FOLLOWUP');
      expect(draft.recommendedDate, '2026-12-13');
      expect(draft.recommendedSlot, '09:00 - 11:00 WIB');
      expect(draft.notes, 'Perlu ganti kapasitor 25uF di kunjungan lanjutan.');
      expect(draft.diagnosisSummary, 'Kapasitor kompresor lemah.');
      expect(draft.requiredSpareparts, hasLength(1));
      expect(draft.requiredSpareparts.first.name, 'Kapasitor 25uF');
    });

    test('mapWarrantyRework maps statuses and enriched sourceOrder fields', () {
      final completed = mapWarrantyRework(<String, dynamic>{
        'id': 'wjob-1',
        'case_id': 'case-901',
        'case_number': 'CLM-2026-901',
        'source_order_id': 'ord-src-1',
        'order_no': 'JSA-2026-011',
        'service_title': 'Perbaikan AC Split',
        'customer_name': 'Budi Santoso',
        'customer_phone': '081211223344',
        'provider_name': 'Sejuk Jaya Teknik',
        'address_street': 'Jl. Cipete Raya No. 8',
        'city_label': 'Jakarta Selatan',
        'scheduled_date': '2026-12-11',
        'complaint_text': 'Pipa masih bocor halus',
        'evidence_photos': <String>['/storage/w1.jpg'],
        'provider_instructions': 'Lakukan re-flaring pipa indoor',
        'completion_evidence': 'https://cdn.servio.id/after.jpg',
        'requested_solution': 'REWORK',
        'worker_name': 'Ahmad Teknisi',
        'sla_deadline_at': '2026-12-12T18:00:00Z',
        'status': 'COMPLETED',
      });

      expect(completed.id, 'wjob-1');
      expect(completed.caseNumber, 'CLM-2026-901');
      expect(completed.sourceOrderId, 'ord-src-1');
      expect(completed.orderNumber, 'JSA-2026-011');
      expect(completed.serviceTitle, 'Perbaikan AC Split');
      expect(completed.customerName, 'Budi Santoso');
      expect(completed.customerPhone, '081211223344');
      expect(completed.addressStreet, 'Jl. Cipete Raya No. 8');
      expect(completed.cityLabel, 'Jakarta Selatan');
      expect(completed.evidencePhotos, <String>['/storage/w1.jpg']);
      expect(completed.status, WorkerReworkStatus.done);
      expect(completed.claimMainStatus, 'COMPLETED');
      expect(completed.completionPhoto, 'https://cdn.servio.id/after.jpg');

      final inProgress = mapWarrantyRework(<String, dynamic>{
        'id': 'wjob-2',
        'case_id': 'case-902',
        'source_order_id': 'ord-src-2',
        'status': 'IN_PROGRESS',
      });
      expect(inProgress.status, WorkerReworkStatus.inProgress);
      expect(inProgress.caseNumber, startsWith('WRK-'));
    });

    test('mapOrderTrackingSnapshot handles gated null worker_location and delay object', () {
      final gated = mapOrderTrackingSnapshot(<String, dynamic>{
        'order_id': 'ord-1',
        'order_no': 'JSA-001',
        'status': 'WORKER_ACCEPTED',
        'worker_location': null,
        'destination': <String, dynamic>{
          'lat': -6.25,
          'lng': 106.82,
          'address': 'Jl. Sudirman No. 5',
        },
        'eta_minutes': null,
        'distance_km': null,
        'delay': null,
      });
      expect(gated.hasWorkerLocation, isFalse);
      expect(gated.hasDestinationLocation, isTrue);
      expect(gated.destinationLat, -6.25);
      expect(gated.destinationAddress, 'Jl. Sudirman No. 5');
      expect(gated.delayMinutes, isNull);

      final delayed = mapOrderTrackingSnapshot(<String, dynamic>{
        'order_id': 'ord-2',
        'order_no': 'JSA-002',
        'status': 'WORKER_ON_THE_WAY',
        'worker_location': <String, dynamic>{
          'lat': -6.2615,
          'lng': 106.8106,
          'updated_at': '2026-12-11T09:05:00Z',
        },
        'destination': <String, dynamic>{
          'lat': -6.27,
          'lng': 106.82,
          'address': 'Jl. Kemang',
        },
        'eta_minutes': 18,
        'distance_km': 4.2,
        'delay': <String, dynamic>{
          'minutes': 20,
          'reason': 'Hujan deras',
          'delayed_at': '2026-12-11T09:02:00Z',
        },
      });
      expect(delayed.hasWorkerLocation, isTrue);
      expect(delayed.workerLat, -6.2615);
      expect(delayed.workerLng, 106.8106);
      expect(delayed.etaMinutes, 18);
      expect(delayed.distanceKm, 4.2);
      expect(delayed.delayMinutes, 20);
      expect(delayed.delayReason, 'Hujan deras');
      expect(delayed.delayedAt, isNotNull);
    });
  });

  group('OrderJasaApiService Worker & Follow-Up Endpoints', () {
    test('raiseWorkerIssue sends issue_kind (not issue_type) + Idempotency-Key', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'id': 'iss-1', 'issue_kind': 'SPAREPART_MISSING'},
          }),
          201,
        );
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final res = await service.raiseWorkerIssue(
        assignmentId: 'asg-10',
        issueKind: 'SPAREPART_MISSING',
        description: 'Kapasitor stok gudang kosong.',
        evidenceRefs: const <String>['/storage/worker_media/iss.jpg'],
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/v1/order-jasa/worker/tasks/asg-10/issues');
      expect(captured.headers['Idempotency-Key'], isNotEmpty);
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['issue_kind'], 'SPAREPART_MISSING');
      expect(body.containsKey('issue_type'), isFalse);
      expect(body['description'], 'Kapasitor stok gudang kosong.');
      expect(body['evidence_refs'], <String>['/storage/worker_media/iss.jpg']);
      expect(res['id'], 'iss-1');
    });

    test('recordInPersonConsent sends WORKER_RECORDED_IN_PERSON + statement_acknowledged: true', () async {
      late http.Request captured;
      final client = MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'id': 'cns-1', 'decision': 'APPROVED'},
          }),
          200,
        );
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final res = await service.recordInPersonConsent(
        orderId: 'ord-55',
        decision: 'APPROVED',
      );

      expect(captured.method, 'POST');
      expect(captured.url.path, '/api/v1/order-jasa/orders/ord-55/consent');
      expect(captured.headers['Idempotency-Key'], isNotEmpty);
      final body = jsonDecode(captured.body) as Map<String, dynamic>;
      expect(body['method'], 'WORKER_RECORDED_IN_PERSON');
      expect(body['decision'], 'APPROVED');
      expect(body['statement_acknowledged'], isTrue);
      expect(body['customer_present_reported'], isTrue);
      expect(res['decision'], 'APPROVED');
    });

    test('uploadWorkerMedia sends multipart file + purpose and parses url', () async {
      late String capturedMethod;
      late String capturedPath;
      late String capturedContentType;
      late String capturedBody;
      final client = MockClient((req) async {
        capturedMethod = req.method;
        capturedPath = req.url.path;
        capturedContentType = req.headers['content-type'] ?? '';
        capturedBody = req.body;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'url': '/storage/worker_media/photo_123.jpg',
              'path': 'worker_media/photo_123.jpg',
              'purpose': 'DIAGNOSIS',
            },
          }),
          201,
        );
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final url = await service.uploadWorkerMedia(
        fileBytes: <int>[1, 2, 3, 4],
        fileName: 'diag.jpg',
        purpose: 'DIAGNOSIS',
      );

      expect(capturedMethod, 'POST');
      expect(capturedPath, '/api/v1/order-jasa/worker/media');
      expect(capturedContentType, contains('multipart/form-data'));
      expect(capturedBody, contains('name="purpose"'));
      expect(capturedBody, contains('DIAGNOSIS'));
      expect(capturedBody, contains('name="file"'));
      expect(capturedBody, contains('filename="diag.jpg"'));
      expect(url, '/storage/worker_media/photo_123.jpg');
    });

    test('reportWorkerDelay & confirmFollowUpDraft send expected bodies + Idempotency-Key and return ServiceOrderModel', () async {
      final capturedRequests = <http.Request>[];
      final client = MockClient((req) async {
        capturedRequests.add(req);
        if (req.url.path.endsWith('/delay')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': _workerTaskFixture(delayMinutes: 25, delayReason: 'Banjir di underpass'),
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/follow-up-confirm')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'id': 'ord-followup-new',
                'order_no': 'JSA-2026-200',
                'status': 'PAID_WAITING_DISPATCH',
                'service_offering_id': 'srv-ac-split',
                'provider_org_id': 'org-sejuk-01',
                'provider_name': 'Sejuk Jaya Teknik',
                'diagnosis_fee_idr': 0,
                'complaint_text': 'Kunjungan lanjutan ganti kapasitor.',
              },
            }),
            201,
          );
        }
        return http.Response('{}', 404);
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final delayedOrder = await service.reportWorkerDelay(
        assignmentId: 'asg-active-2',
        delayMinutes: 25,
        reason: 'Banjir di underpass',
      );
      expect(capturedRequests[0].url.path, '/api/v1/order-jasa/worker/tasks/asg-active-2/delay');
      expect(capturedRequests[0].headers['Idempotency-Key'], isNotEmpty);
      final delayBody = jsonDecode(capturedRequests[0].body) as Map<String, dynamic>;
      expect(delayBody['delay_minutes'], 25);
      expect(delayBody['reason'], 'Banjir di underpass');
      expect(delayedOrder.delayMinutes, 25);
      expect(delayedOrder.delayReason, 'Banjir di underpass');

      final followUpOrder = await service.confirmFollowUpDraft(
        orderId: 'ord-uuid-100',
        scheduledStartAt: '2026-12-13T09:00:00+07:00',
        scheduledEndAt: '2026-12-13T11:00:00+07:00',
        notes: 'Mohon datang pagi.',
      );
      expect(capturedRequests[1].url.path, '/api/v1/order-jasa/orders/ord-uuid-100/follow-up-confirm');
      expect(capturedRequests[1].headers['Idempotency-Key'], isNotEmpty);
      final confirmBody = jsonDecode(capturedRequests[1].body) as Map<String, dynamic>;
      expect(confirmBody['scheduled_start_at'], '2026-12-13T09:00:00+07:00');
      expect(confirmBody['scheduled_end_at'], '2026-12-13T11:00:00+07:00');
      expect(confirmBody['notes'], 'Mohon datang pagi.');
      expect(followUpOrder.id, 'ord-followup-new');
      expect(followUpOrder.surveyFee, 0);
    });

    test('fetchOrderTracking, fetchWorkerTasks, warrantyAction, proposeFollowUpDraft & remaining worker actions work', () async {
      final seenPaths = <String>[];
      final idempotencyHeaders = <String, String?>{};
      final client = MockClient((req) async {
        seenPaths.add('${req.method} ${req.url.path}');
        idempotencyHeaders['${req.method} ${req.url.path}'] = req.headers['Idempotency-Key'];

        if (req.url.path.endsWith('/orders/ord-99/tracking')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'order_id': 'ord-99',
                'order_no': 'JSA-099',
                'status': 'WORKER_ON_THE_WAY',
                'worker_location': <String, dynamic>{'lat': -6.21, 'lng': 106.84, 'updated_at': '2026-12-11T09:10:00Z'},
                'destination': <String, dynamic>{'lat': -6.22, 'lng': 106.85, 'address': 'Jl. Menteng 1'},
                'eta_minutes': 9,
                'distance_km': 2.1,
                'delay': null,
              },
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'data': <Map<String, dynamic>>[_workerTaskFixture()],
              },
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/follow-up-draft')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'id': 'drf-99',
                'origin_order_id': 'ord-99',
                'service_offering_id': 'srv-1',
                'status': 'DRAFT',
                'eligibility_reason': 'SPAREPART_OR_FOLLOWUP',
                'draft_snapshot': <String, dynamic>{
                  'notes': 'Butuh kompresor baru',
                  'recommended_date': '2026-12-14',
                  'recommended_slot': '14:00 - 16:00 WIB',
                  'diagnosis_summary': 'Kompresor rusak',
                },
              },
            }),
            201,
          );
        }
        if (req.url.path.endsWith('/warranty-jobs/wjob-1/complete')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'id': 'wjob-1',
                'case_id': 'c-1',
                'source_order_id': 'ord-1',
                'status': 'COMPLETED',
                'completion_evidence': 'https://cdn/done.jpg',
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode(<String, dynamic>{'success': true, 'data': <String, dynamic>{}}), 200);
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final tracking = await service.fetchOrderTracking('ord-99');
      expect(tracking.orderId, 'ord-99');
      expect(tracking.workerLat, -6.21);
      expect(tracking.etaMinutes, 9);

      final tasks = await service.fetchWorkerTasks();
      expect(tasks, hasLength(1));

      final draft = await service.proposeFollowUpDraft(
        assignmentId: 'asg-1',
        payload: <String, dynamic>{'notes': 'Butuh kompresor baru'},
      );
      expect(draft.draftId, 'drf-99');
      expect(draft.recommendedSlot, '14:00 - 16:00 WIB');

      final completedJob = await service.warrantyAction(
        jobId: 'wjob-1',
        action: 'complete',
        completionEvidence: 'https://cdn/done.jpg',
        notes: 'Dingin normal 14C',
      );
      expect(completedJob.status, WorkerReworkStatus.done);
      expect(idempotencyHeaders['POST /api/v1/order-jasa/worker/warranty-jobs/wjob-1/complete'], isNotEmpty);

      await service.updateWorkerTaskLocation(
        assignmentId: 'asg-1',
        latitude: -6.26,
        longitude: 106.81,
        accuracyMeters: 8,
        etaMinutes: 10,
        distanceKm: 2.5,
      );
      expect(seenPaths, contains('POST /api/v1/order-jasa/worker/tasks/asg-1/location'));
    });

    test('fetchWorkerTaskDetail, respond, visit, diagnosis, finishExecution, closeVisit & fetchWarrantyJobs', () async {
      final captured = <String, http.Request>{};
      final client = MockClient((req) async {
        captured['${req.method} ${req.url.path}'] = req;
        if (req.method == 'GET' && req.url.path.endsWith('/worker/tasks/asg-active-2')) {
          return http.Response(
            jsonEncode(<String, dynamic>{'success': true, 'data': _workerTaskFixture()}),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path.endsWith('/worker/warranty-jobs')) {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 'wjob-5',
                  'case_id': 'case-5',
                  'source_order_id': 'ord-5',
                  'status': 'ASSIGNED',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{'status': 'OK'},
          }),
          200,
        );
      });

      final service = OrderJasaApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8007/api/v1/order-jasa',
      );

      final detail = await service.fetchWorkerTaskDetail('asg-active-2');
      expect(detail.id, 'ord-uuid-100');

      await service.respondWorkerTask(assignmentId: 'asg-active-2', decision: 'ACCEPT');
      await service.advanceWorkerVisit(assignmentId: 'asg-active-2', action: 'OTW');
      await service.submitWorkerDiagnosis(
        assignmentId: 'asg-active-2',
        payload: <String, dynamic>{'findings': 'Kapasitor rusak'},
      );
      await service.finishWorkerExecution(
        assignmentId: 'asg-active-2',
        payload: <String, dynamic>{
          'summary': 'Selesai',
          'test_result': '14C',
          'evidence': const <Map<String, String>>[
            <String, String>{'evidence_type': 'BEFORE', 'media_reference': '/b.jpg'},
            <String, String>{'evidence_type': 'AFTER', 'media_reference': '/a.jpg'},
          ],
        },
      );
      await service.closeWorkerVisit(assignmentId: 'asg-active-2', reason: 'Selesai');
      final warrantyJobs = await service.fetchWarrantyJobs();

      expect(warrantyJobs, hasLength(1));
      expect(warrantyJobs.first.status, WorkerReworkStatus.assigned);
      expect(captured['POST /api/v1/order-jasa/worker/tasks/asg-active-2/respond']?.headers['Idempotency-Key'], isNotEmpty);
      expect(captured['POST /api/v1/order-jasa/worker/tasks/asg-active-2/visit']?.headers['Idempotency-Key'], isNotEmpty);
      expect(captured['POST /api/v1/order-jasa/worker/tasks/asg-active-2/diagnosis']?.headers['Idempotency-Key'], isNotEmpty);
      expect(captured['POST /api/v1/order-jasa/worker/tasks/asg-active-2/execution/finish']?.headers['Idempotency-Key'], isNotEmpty);
      expect(captured['POST /api/v1/order-jasa/worker/tasks/asg-active-2/visit/close']?.headers['Idempotency-Key'], isNotEmpty);
    });
  });

  group('WorkerIdentityApiService (:8001)', () {
    test('hits /worker/availability, /worker/check-in, /worker/check-ins, and /worker/location', () async {
      final client = MockClient((req) async {
        if (req.method == 'GET' && req.url.path == '/api/v1/worker/availability') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'status': 'AVAILABLE',
                'updated_at': '2026-12-11T08:00:00Z',
                'organization_id': 'org-1',
                'organization_name': 'PT Servio Mandiri Teknik',
              },
            }),
            200,
          );
        }
        if (req.method == 'PATCH' && req.url.path == '/api/v1/worker/availability') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['status'], 'UNAVAILABLE');
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'status': 'UNAVAILABLE',
                'updated_at': '2026-12-11T12:00:00Z',
                'organization_id': 'org-1',
                'organization_name': 'PT Servio Mandiri Teknik',
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path == '/api/v1/worker/check-in') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['latitude'], -6.2615);
          expect(body['longitude'], 106.8106);
          expect(body['accuracy_m'], 12);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'checkin': <String, dynamic>{
                  'id': 'chk-1',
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
                  'accuracy_m': 12,
                  'location_label': 'Kemang',
                },
                'summary': <String, dynamic>{
                  'total_days': 10,
                  'on_time_count': 9,
                  'late_count': 1,
                  'punctuality_rate_percent': 90,
                },
              },
            }),
            201,
          );
        }
        if (req.method == 'GET' && req.url.path == '/api/v1/worker/check-ins') {
          expect(req.url.queryParameters['month'], '12');
          expect(req.url.queryParameters['year'], '2026');
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'today_checkin': null,
                'schedule_rule': <String, dynamic>{
                  'expected_time': '08:30',
                  'grace_minutes': 15,
                  'timezone': 'Asia/Jakarta',
                },
                'summary': <String, dynamic>{
                  'total_days': 10,
                  'on_time_count': 9,
                  'late_count': 1,
                  'punctuality_rate_percent': 90,
                },
                'items': const <Map<String, dynamic>>[],
              },
            }),
            200,
          );
        }
        if (req.method == 'POST' && req.url.path == '/api/v1/worker/location') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['is_tracking'], isTrue);
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'is_tracking': true,
                'latitude': -6.2615,
                'longitude': 106.8106,
                'accuracy_m': 10,
                'address': 'Kemang, Jakarta Selatan',
                'updated_at': '2026-12-11T09:00:00Z',
              },
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path == '/api/v1/worker/location') {
          return http.Response(
            jsonEncode(<String, dynamic>{
              'success': true,
              'data': <String, dynamic>{
                'is_tracking': false,
                'latitude': null,
                'longitude': null,
                'accuracy_m': null,
                'address': null,
                'updated_at': null,
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = WorkerIdentityApiService(
        client: ApiClient(httpClient: client, tokenStorage: TokenStorage()),
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final avail = await service.fetchAvailability();
      expect(avail.isAvailable, isTrue);
      expect(avail.organizationId, 'org-1');

      final updatedAvail = await service.updateAvailability(isAvailable: false);
      expect(updatedAvail.isAvailable, isFalse);
      expect(updatedAvail.statusCode, 'UNAVAILABLE');

      final checkInRes = await service.submitCheckIn(
        latitude: -6.2615,
        longitude: 106.8106,
        accuracyMeters: 12,
        locationLabel: 'Kemang',
      );
      expect(checkInRes.checkin.isOnTime, isTrue);
      expect(checkInRes.summary.punctualityRatePercent, 90);

      final overview = await service.fetchCheckIns(month: 12, year: 2026);
      expect(overview.todayCheckIn, isNull);
      expect(overview.scheduleRule.expectedTime, '08:30');
      expect(overview.summary.totalDays, 10);

      final locUpdated = await service.updateLocation(
        isTracking: true,
        latitude: -6.2615,
        longitude: 106.8106,
        accuracyMeters: 10,
        address: 'Kemang, Jakarta Selatan',
        sharedWithOrgName: 'PT Servio Mandiri Teknik',
      );
      expect(locUpdated.isActive, isTrue);
      expect(locUpdated.statusCode, 'TRACKING_ACTIVE');
      expect(locUpdated.lastAddress, 'Kemang, Jakarta Selatan');
      expect(locUpdated.sharedWithOrgName, 'PT Servio Mandiri Teknik');

      final locFetched = await service.fetchLocation();
      expect(locFetched.isActive, isFalse);
      expect(locFetched.statusCode, 'TRACKING_OFF');
    });
  });

  group('AppUser & AuthApiService Profile Sync', () {
    test('AppUser.fromBackendJson parses organizationId, organizationName, employeeId, avatarUrl & clearAvatarUrl', () {
      final user = AppUser.fromBackendJson(<String, dynamic>{
        'id': 'usr-wrk-1',
        'name': 'Ahmad Teknisi',
        'email': 'ahmad@servio.id',
        'phone': '0812345678',
        'role': 'WORKER_TECHNICIAN',
        'account_status': 'ACTIVE',
        'employee_id': 'EMP-001',
        'photo_url': '/storage/avatars/ahmad.jpg',
        'activeOrganization': <String, dynamic>{
          'id': 'org-uuid-55',
          'name': 'Sejuk Jaya Teknik',
        },
      });

      expect(user.organizationId, 'org-uuid-55');
      expect(user.organizationName, 'Sejuk Jaya Teknik');
      expect(user.employeeId, 'EMP-001');
      expect(user.avatarUrl, '/storage/avatars/ahmad.jpg');

      final cleared = user.copyWith(clearAvatarUrl: true);
      expect(cleared.avatarUrl, isNull);

      final restored = AppUser.fromJson(user.toJson());
      expect(restored?.organizationId, 'org-uuid-55');
    });

    test('AuthApiService.updateMyProfile(clearAvatar: true) sends clear_avatar: true', () async {
      late Map<String, dynamic> sentBody;
      final client = MockClient((req) async {
        expect(req.method, 'PATCH');
        expect(req.url.path, '/api/v1/profiles/me');
        sentBody = jsonDecode(req.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'success': true,
            'data': <String, dynamic>{
              'id': 'usr-1',
              'name': 'Ahmad Teknisi',
              'email': 'ahmad@servio.id',
              'phone': '0812345678',
              'photo_url': null,
            },
          }),
          200,
        );
      });

      final tokenStorage = TokenStorage();
      final authApi = AuthApiService(
        client: ApiClient(httpClient: client, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final updated = await authApi.updateMyProfile(
        displayName: 'Ahmad Teknisi',
        clearAvatar: true,
        fallbackRole: ServioRole.worker,
      );

      expect(sentBody['clear_avatar'], isTrue);
      expect(updated.avatarUrl, isNull);
    });

    test('mapFollowUpDraft parses activated_order_id and missing visit GPS defaults to 0.0', () {
      final raw = _workerTaskFixture();
      final orderMap = raw['order'] as Map<String, dynamic>;
      (raw['visit'] as Map<String, dynamic>)['last_worker_lat'] = null;
      (raw['visit'] as Map<String, dynamic>)['last_worker_lng'] = null;
      (orderMap['follow_up_draft'] as Map<String, dynamic>)['status'] = 'ACTIVATED';
      (orderMap['follow_up_draft'] as Map<String, dynamic>)['activated_order_id'] = 'ord-fu-909';

      final taskModel = mapWorkerTask(raw);
      expect(taskModel.trackingLat, 0.0);
      expect(taskModel.trackingLng, 0.0);
      expect(taskModel.followUpDraft?.status, 'ACTIVATED');
      expect(taskModel.followUpDraft?.activatedOrderId, 'ord-fu-909');

      final customerOrder = mapServiceOrder(<String, dynamic>{
        'id': 'ord-cust-no-gps',
        'order_no': 'JSA-NO-GPS',
        'status': 'WORKER_ON_THE_WAY',
        'visit': <String, dynamic>{
          'status': 'ON_THE_WAY',
          'last_worker_lat': null,
          'last_worker_lng': null,
        },
      });
      expect(customerOrder.trackingLat, 0.0);
      expect(customerOrder.trackingLng, 0.0);
      expect(
        parseServiceSubStatus('CONSENT_APPROVED'),
        ServiceOrderSubStatus.priceApproved,
      );
      expect(
        parseServiceSubStatus('DIAGNOSIS_APPROVED'),
        ServiceOrderSubStatus.priceApproved,
      );
    });
  });
}
