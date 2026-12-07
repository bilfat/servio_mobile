import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/after_sales/controllers/after_sales_controller.dart';
import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';
import 'package:servio_mobile/features/after_sales/services/after_sales_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_07_sync_token',
    });
  });

  test('AfterSalesController syncFromRemote loads warranties, cases, returns, and reviews and executes remote claim + review', () async {
    final mockClient = MockClient((req) async {
      final path = req.url.path;
      if (req.method == 'GET' && path.endsWith('/warranties')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'wrm-sync-1',
                'source_kind': 'SERVICE',
                'order_id': 'ord-j1',
                'order_number': 'JSA-101',
                'owner_org_id': 'prv-1',
                'organization_name': 'Sejuk Jaya',
                'item_title': 'Cuci AC Bergaransi',
                'snapshot_name': 'Garansi Dingin 30 Hari',
                'snapshot_duration_days': 30,
                'quantity': 1,
                'claimed_quantity': 0,
                'remaining_quantity': 1,
                'status': 'ACTIVE',
                'is_active': true,
                'remaining_days': 25,
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/cases')) {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      if (req.method == 'GET' && path.endsWith('/reviews/my')) {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      if (req.method == 'POST' && path.endsWith('/cases')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'case-sync-new',
              'case_number': 'CLM-SYNC-1',
              'case_type': 'SERVICE_WARRANTY',
              'source_order_kind': 'SERVICE',
              'source_order_id': 'ord-j1',
              'entitlement_id': 'wrm-sync-1',
              'owner_org_id': 'prv-1',
              'organization_name': 'Sejuk Jaya',
              'initial_solution': 'REWORK',
              'reason_code': 'NOT_COLD',
              'description': 'AC kembali kurang dingin setelah 4 hari.',
              'main_status': 'SUBMITTED',
              'substate': 'NONE',
            },
          }),
          201,
        );
      }
      if (req.method == 'POST' && path.endsWith('/reviews')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'rev-sync-1',
              'source_kind': 'SERVICE',
              'source_order_id': 'ord-j1',
              'entries': [
                {'target_type': 'SERVICE', 'rating': 5, 'comment': 'Bagus'},
                {'target_type': 'PROVIDER', 'rating': 5},
                {'target_type': 'WORKER', 'rating': 5},
              ],
            },
          }),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    final controller = AfterSalesController(
      apiService: AfterSalesApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8008/api/v1/after-sales',
      ),
      canUseRemote: () => true,
      initialCases: const [],
    );

    await controller.syncFromRemote();
    expect(controller.allWarranties, hasLength(1));
    expect(controller.allWarranties.first.id, 'wrm-sync-1');

    final claim = await controller.submitWarrantyClaimRemote(
      warrantyId: 'wrm-sync-1',
      claimedQuantity: 1,
      selectedReason: 'AC Kurang Dingin',
      description: 'AC kembali kurang dingin setelah 4 hari.',
      chosenSolution: ClaimSolutionType.rework,
    );
    expect(claim?.id, 'case-sync-new');
    expect(controller.cases.first.id, 'case-sync-new');

    final rev = await controller.submitOrderReviewRemote(
      orderId: 'ord-j1',
      itemRating: 5,
      partnerRating: 5,
      technicianRating: 5,
      comment: 'Bagus',
    );
    expect(rev?.isSubmitted, isTrue);
    expect(rev?.technicianRating, 5);
  });
}
