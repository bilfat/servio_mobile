import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/services/after_sales_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_07_token',
    });
  });

  test('AfterSalesApiService handles warranties, cases, return shipments, consent, complete, and reviews with Bearer + Idempotency-Key', () async {
    final requests = <http.Request>[];
    final mockClient = MockClient((req) async {
      requests.add(req);
      final path = req.url.path;
      if (req.method == 'GET' && path.endsWith('/warranties')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'wrm-live-1',
                'source_kind': 'GOODS',
                'order_id': 'ord-p1',
                'order_number': 'ORD-P1',
                'owner_org_id': 'mrc-1',
                'organization_name': 'Sentra Sparepart',
                'item_title': 'Kapasitor AC 25uF',
                'snapshot_name': 'Garansi Tukar Baru 90 Hari',
                'snapshot_duration_days': 90,
                'snapshot_coverage': ['Cacat pabrik', 'Korsleting awal'],
                'snapshot_exclusion': ['Human error'],
                'quantity': 2,
                'claimed_quantity': 0,
                'remaining_quantity': 2,
                'status': 'ACTIVE',
                'is_active': true,
                'has_active_case': false,
                'remaining_days': 65,
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/cases')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'case-live-1',
                'case_number': 'CLM-2026-001',
                'case_type': 'GOODS_WARRANTY',
                'source_order_kind': 'GOODS',
                'source_order_id': 'ord-p1',
                'entitlement_id': 'wrm-live-1',
                'owner_org_id': 'mrc-1',
                'organization_name': 'Sentra Sparepart',
                'initial_solution': 'REPLACEMENT',
                'reason_code': 'DEFECTIVE',
                'description': 'Kapasitor drop setelah 3 hari pemakaian',
                'main_status': 'ACTION_REQUIRED',
                'substate': 'AWAITING_CUSTOMER_CONSENT',
                'items': [
                  {
                    'quantity_requested': 1,
                    'catalog_snapshot': {'title': 'Kapasitor AC 25uF', 'unit_price_idr': 95000},
                  },
                ],
                'latest_proposal': {
                  'id': 'prop-1',
                  'solution_code': 'REFUND',
                  'reason': 'Stok habis, ditawarkan refund penuh ke S-Pay.',
                  'proposed_amount_idr': 95000,
                },
                'events': [
                  {
                    'event_type': 'CASE_SUBMITTED',
                    'actor_kind': 'CUSTOMER',
                    'reason': 'Klaim diajukan pelanggan.',
                    'occurred_at': '2026-12-07T09:00:00Z',
                  },
                ],
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/cases')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'case-live-2',
              'case_number': 'RET-2026-002',
              'case_type': 'GOODS_RETURN',
              'source_order_kind': 'GOODS',
              'source_order_id': 'ord-p2',
              'initial_solution': 'REFUND',
              'reason_code': 'DAMAGED',
              'description': 'Kemasan penyok saat diterima.',
              'main_status': 'SUBMITTED',
              'substate': 'NONE',
            },
          }),
          201,
        );
      }
      if (req.method == 'POST' && path.endsWith('/cases/case-live-1/solutions/prop-1/decision')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'case-live-1',
              'case_number': 'CLM-2026-001',
              'case_type': 'GOODS_WARRANTY',
              'source_order_kind': 'GOODS',
              'source_order_id': 'ord-p1',
              'initial_solution': 'REPLACEMENT',
              'agreed_solution': 'REFUND',
              'reason_code': 'DEFECTIVE',
              'description': 'Kapasitor drop setelah 3 hari pemakaian',
              'main_status': 'IN_RESOLUTION',
              'substate': 'NONE',
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/cases/case-live-1/return-shipment')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'case-live-1',
              'case_number': 'CLM-2026-001',
              'case_type': 'GOODS_WARRANTY',
              'source_order_kind': 'GOODS',
              'source_order_id': 'ord-p1',
              'initial_solution': 'REPLACEMENT',
              'reason_code': 'DEFECTIVE',
              'description': 'Kapasitor drop',
              'main_status': 'IN_RESOLUTION',
              'substate': 'NONE',
              'return_shipment': {
                'courier_name': 'JNE',
                'tracking_number': 'JNE999888',
              },
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/cases/case-live-1/confirm-completion')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'case-live-1',
              'case_number': 'CLM-2026-001',
              'case_type': 'GOODS_WARRANTY',
              'source_order_kind': 'GOODS',
              'source_order_id': 'ord-p1',
              'initial_solution': 'REFUND',
              'agreed_solution': 'REFUND',
              'reason_code': 'DEFECTIVE',
              'description': 'Selesai',
              'main_status': 'COMPLETED',
              'substate': 'NONE',
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/reviews')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'rev-sub-1',
              'source_kind': 'GOODS',
              'source_order_id': 'ord-p1',
              'submitted_at': '2026-12-07T11:00:00Z',
              'entries': [
                {'target_type': 'PRODUCT', 'rating': 5, 'comment': 'Mantap banget'},
                {'target_type': 'MERCHANT', 'rating': 5, 'comment': 'Cepat'},
              ],
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && path.endsWith('/reviews/my')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'rev-sub-1',
                'source_kind': 'GOODS',
                'source_order_id': 'ord-p1',
                'entries': [
                  {'target_type': 'PRODUCT', 'rating': 5, 'comment': 'Mantap banget'},
                  {'target_type': 'MERCHANT', 'rating': 5, 'comment': 'Cepat'},
                ],
              },
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final service = AfterSalesApiService(
      client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
      baseUrl: 'http://127.0.0.1:8008/api/v1/after-sales',
    );

    final warranties = await service.fetchWarranties();
    expect(warranties.single.id, 'wrm-live-1');
    expect(warranties.single.coverageItems, ['Cacat pabrik', 'Korsleting awal']);

    final cases = await service.fetchCases();
    expect(cases.single.status, AfterSalesMainStatus.awaitingCustomerConsent);
    expect(cases.single.proposal?.id, 'prop-1');

    final createdCase = await service.submitCase(
      sourceOrderKind: 'GOODS',
      sourceOrderId: 'ord-p2',
      caseType: 'GOODS_RETURN',
      initialSolution: 'REFUND',
      reasonCode: 'DAMAGED',
      description: 'Kemasan penyok saat diterima.',
    );
    expect(createdCase.id, 'case-live-2');

    final decided = await service.submitConsent(
      caseId: 'case-live-1',
      proposalId: 'prop-1',
      decision: 'ACCEPT',
    );
    expect(decided.status, AfterSalesMainStatus.inResolution);

    final shipped = await service.submitReturnShipment(
      caseId: 'case-live-1',
      courierName: 'JNE',
      trackingNumber: 'JNE999888',
    );
    expect(shipped.returnTrackingNumber, 'JNE999888');

    final completed = await service.confirmCompletion(caseId: 'case-live-1');
    expect(completed.status, AfterSalesMainStatus.completed);

    final review = await service.submitReview(
      sourceKind: 'GOODS',
      sourceOrderId: 'ord-p1',
      ratings: [
        {'target_type': 'PRODUCT', 'target_id': 'prd-1', 'rating': 5, 'text': 'Mantap banget'},
        {'target_type': 'MERCHANT', 'target_id': 'mrc-1', 'rating': 5},
      ],
    );
    expect(review.isSubmitted, isTrue);
    expect(review.itemRating, 5);

    final myReviews = await service.fetchMyReviews();
    expect(myReviews, hasLength(1));

    expect(requests.every((r) => r.headers['Authorization'] == 'Bearer cust_07_token'), isTrue);
    final submitReq = requests.firstWhere((r) => r.method == 'POST' && r.url.path.endsWith('/cases'));
    expect(submitReq.headers['Idempotency-Key'], isNotEmpty);
  });
}
