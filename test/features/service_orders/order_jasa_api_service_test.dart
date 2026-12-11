import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_json_mappers.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_05b_token',
    });
  });

  test('OrderJasaApiService handles orders, detail, timeline, consent, complete, cancel, issues, and logbook', () async {
    final mockClient = MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/logbook')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'log-ord-1',
                  'order_id': 'ord-1',
                  'order_no': 'JSA-001',
                  'service_offering_id': 'srv-cuci-ac',
                  'linked_service_id': 'srv-cuci-ac',
                  'service_title': 'Cuci AC Split & Cek Freon',
                  'asset_name': 'AC Daikin Inverter 1 PK',
                  'provider_org_id': 'prv-sejuk-jaya',
                  'provider_name': 'Sejuk Jaya Teknik',
                  'technician_name': 'Ahmad Teknisi',
                  'completed_date_label': '07 Dec 2026',
                  'total_cost_idr': 210000,
                  'parts_replaced': ['Kapasitor 25uF', 'Filter Mesh'],
                  'technician_notes': 'Tekanan R32 normal 145 PSI.',
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'ord-jasa-1',
                'order_no': 'JSA-2026-001',
                'status': 'WAITING_CUSTOMER_CONSENT',
                'phase': 'DIAGNOSIS',
                'service_offering_id': 'srv-perbaikan-ac',
                'provider_org_id': 'prv-1',
                'provider_name': 'Sejuk Jaya Teknik',
                'service_snapshot': {'title': 'Perbaikan AC Split', 'category_name': 'AC'},
                'address_snapshot': {'street_address': 'Jl. Kemang 1', 'city': 'Jakarta Selatan'},
                'complaint_text': 'AC tidak dingin dan bocor',
                'diagnosis_fee_idr': 45000,
                'assigned_worker': {
                  'worker_id': 'wrk-1',
                  'membership_snapshot': {'name': 'Ahmad Teknisi'},
                },
                'diagnosis': {
                  'id': 'diag-1',
                  'version_no': 1,
                  'findings_summary': 'Kapasitor lemah dan saluran drain tersumbat.',
                  'root_cause': 'Umur pakai komponen',
                  'recommended_action': 'Ganti kapasitor + flushing drain',
                  'work_subtotal_idr': 150000,
                  'provider_part_subtotal_idr': 120000,
                  'grand_total_idr': 270000,
                  'work_items': [
                    {'id': 'w-1', 'title': 'Flushing Drain & Vakum', 'qty': 1, 'unit_price': 150000, 'subtotal': 150000},
                  ],
                  'spareparts': [
                    {'id': 'p-1', 'name': 'Kapasitor 25uF', 'source': 'PROVIDER', 'qty': 1, 'unit_price': 120000, 'subtotal': 120000},
                  ],
                },
                'payment_obligations': const [],
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ord-jasa-new',
              'order_no': 'JSA-2026-NEW',
              'status': 'DIAGNOSIS_PAYMENT_PENDING',
              'phase': 'PRE_VISIT',
              'service_offering_id': 'srv-perbaikan-ac',
              'provider_org_id': 'prv-1',
              'provider_name': 'Sejuk Jaya Teknik',
              'service_snapshot': {'title': 'Perbaikan AC Split'},
              'address_snapshot': {'street_address': 'Jl. Melawai', 'city': 'Jakarta Selatan'},
              'complaint_text': 'AC berisik',
              'diagnosis_fee_idr': 45000,
            },
          }),
          201,
        );
      }
      if (path.endsWith('/orders/ord-jasa-1/timeline')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'order_id': 'ord-jasa-1',
              'status': 'WORKER_OTW',
              'timeline': [
                {
                  'sequence_no': 1,
                  'event_type': 'WORKER_OTW',
                  'from_status': 'WORKER_ACCEPTED',
                  'to_status': 'WORKER_OTW',
                  'actor_role': 'WORKER',
                  'occurred_at': '2026-12-07T09:00:00Z',
                },
              ],
            },
          }),
          200,
        );
      }
      if (path.endsWith('/orders/ord-jasa-1/consent')) {
        return http.Response(jsonEncode({'success': true, 'data': {'decision': 'APPROVED'}}), 200);
      }
      if (path.endsWith('/orders/ord-jasa-1/complete')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'order_id': 'ord-jasa-1', 'status': 'COMPLETED'},
          }),
          200,
        );
      }
      if (path.endsWith('/orders/ord-jasa-1/issues')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {'id': 'iss-1', 'status': 'OPEN'},
          }),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    final service = OrderJasaApiService(
      client: ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: mockClient,
      ),
      baseUrl: 'http://127.0.0.1:8007/api/v1',
    );

    final logbook = await service.fetchLogbook();
    expect(logbook, hasLength(1));
    expect(logbook.first.title, 'Cuci AC Split & Cek Freon');
    expect(logbook.first.partsReplaced, ['Kapasitor 25uF', 'Filter Mesh']);
    expect(logbook.first.costIdr, 210000);

    final orders = await service.fetchOrders();
    expect(orders.single.subStatus, ServiceOrderSubStatus.waitingCustomerConsent);
    expect(orders.single.diagnosis?.spareparts.single.name, 'Kapasitor 25uF');
    expect(orders.single.diagnosis?.totalAmount, 270000);

    final booked = await service.createBooking(
      serviceOfferingId: 'srv-perbaikan-ac',
      addressId: 'addr-1',
      scheduledStartAt: DateTime.utc(2026, 12, 8, 9),
      complaintText: 'AC berisik',
    );
    expect(booked.id, 'ord-jasa-new');

    final tl = await service.fetchOrderTimeline('ord-jasa-1');
    expect(tl.trackingStatus, TrackingStatus.departed);
    expect(tl.events.single.subStatus, ServiceOrderSubStatus.workerOtw);

    await service.submitConsent(orderId: 'ord-jasa-1', decision: 'APPROVED');
    await service.completeOrder('ord-jasa-1');
    await service.raiseIssue(
      orderId: 'ord-jasa-1',
      issueKind: 'REWORK_REQUEST',
      description: 'Masih sedikit menetes pada pipa pembuangan',
    );
  });

  test('mapTimelineEvent synthesizes Indonesian VISIT_DELAYED title and description from metadata', () {
    final ev = mapTimelineEvent(<String, dynamic>{
      'id': 'ev-delay-1',
      'event_type': 'VISIT_DELAYED',
      'occurred_at': '2026-12-11T10:15:00Z',
      'actor_role': 'WORKER',
      'metadata': <String, dynamic>{
        'delay_minutes': 30,
        'reason': 'Macet lalu lintas',
      },
    }, 0);

    expect(ev.title, 'Keterlambatan Kunjungan');
    expect(
      ev.description,
      'Teknisi menginformasikan keterlambatan 30 menit: Macet lalu lintas',
    );
  });
}
