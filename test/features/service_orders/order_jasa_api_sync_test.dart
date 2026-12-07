import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_05b_sync_token',
    });
  });

  test('ServiceOrderController executes booking, order sync, timeline sync, consent, payment sync, and completion', () async {
    String currentStatus = 'WAITING_CUSTOMER_CONSENT';
    final mockJasa = MockClient((req) async {
      final path = req.url.path;
      if (req.method == 'POST' && path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ord-jasa-live-1',
              'order_no': 'JSA-LIVE-001',
              'status': 'DIAGNOSIS_PAYMENT_PENDING',
              'service_offering_id': 'srv-ac-1',
              'provider_org_id': 'prv-1',
              'provider_name': 'Sejuk Jaya Teknik',
              'service_snapshot': {'title': 'Cuci & Cek AC'},
              'address_snapshot': {'street_address': 'Jl. Melawai 2', 'city': 'Jakarta'},
              'complaint_text': 'AC kurang dingin',
              'diagnosis_fee_idr': 45000,
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'ord-jasa-live-1',
                'order_no': 'JSA-LIVE-001',
                'status': currentStatus,
                'service_offering_id': 'srv-ac-1',
                'provider_org_id': 'prv-1',
                'provider_name': 'Sejuk Jaya Teknik',
                'service_snapshot': {'title': 'Cuci & Cek AC'},
                'address_snapshot': {'street_address': 'Jl. Melawai 2', 'city': 'Jakarta'},
                'complaint_text': 'AC kurang dingin',
                'diagnosis_fee_idr': 45000,
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders/ord-jasa-live-1')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'ord-jasa-live-1',
              'order_no': 'JSA-LIVE-001',
              'status': currentStatus,
              'service_offering_id': 'srv-ac-1',
              'provider_org_id': 'prv-1',
              'provider_name': 'Sejuk Jaya Teknik',
              'service_snapshot': {'title': 'Cuci & Cek AC'},
              'address_snapshot': {'street_address': 'Jl. Melawai 2', 'city': 'Jakarta'},
              'complaint_text': 'AC kurang dingin',
              'diagnosis_fee_idr': 45000,
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders/ord-jasa-live-1/timeline')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'order_id': 'ord-jasa-live-1',
              'status': 'WORKER_OTW',
              'timeline': [
                {
                  'sequence_no': 1,
                  'event_type': 'WORKER_OTW',
                  'to_status': 'WORKER_OTW',
                  'actor_role': 'WORKER',
                  'occurred_at': '2026-12-07T10:00:00Z',
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/orders/ord-jasa-live-1/payments')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'obl-1',
                'purpose': 'DIAGNOSIS_FEE',
                'status': 'PENDING',
                'finance_payment_id': 'fin-jasa-1',
                'payment_method': 'QRIS',
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/orders/ord-jasa-live-1/consent')) {
        currentStatus = 'PRICE_APPROVED';
        return http.Response(jsonEncode({'success': true, 'data': {'decision': 'APPROVED'}}), 200);
      }
      if (req.method == 'POST' && path.endsWith('/orders/ord-jasa-live-1/complete')) {
        currentStatus = 'COMPLETED';
        return http.Response(jsonEncode({'success': true, 'data': {'status': 'COMPLETED'}}), 200);
      }
      return http.Response('{}', 404);
    });

    final mockFinance = MockClient((req) async {
      if (req.url.path.endsWith('/payments/fin-jasa-1/sync-status')) {
        currentStatus = 'UNASSIGNED';
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'payment_id': 'fin-jasa-1',
              'status': 'PAID',
              'method': 'QRIS',
              'channel_code': 'QRIS',
              'amount_idr': 45000,
              'base_amount_idr': 45000,
              'gateway_fee_idr': 0,
              'synced': true,
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final controller = ServiceOrderController(
      apiService: OrderJasaApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockJasa),
        baseUrl: 'http://127.0.0.1:8007/api/v1',
      ),
      financeApiService: FinanceApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockFinance),
        baseUrl: 'http://127.0.0.1:8006/api/v1',
      ),
      canUseRemote: () => true,
      initialOrders: const [],
    );

    final created = await controller.createBookingRemote(
      serviceOfferingId: 'srv-ac-1',
      addressId: 'addr-1',
      scheduledStartAt: DateTime.utc(2026, 12, 8, 9),
      complaintText: 'AC kurang dingin',
      paymentMethod: ServicePaymentMethod.qris,
    );
    expect(created?.id, 'ord-jasa-live-1');

    await controller.syncOrdersFromRemote();
    expect(controller.orders, hasLength(1));

    final tracked = await controller.syncOrderTimelineRemote('ord-jasa-live-1');
    expect(tracked?.trackingStatus, TrackingStatus.departed);
    expect(tracked?.timeline, hasLength(1));

    final paid = await controller.syncOrderPaymentRemote('ord-jasa-live-1');
    expect(paid?.subStatus, ServiceOrderSubStatus.unassigned);

    final approved = await controller.submitConsentRemote(
      orderId: 'ord-jasa-live-1',
      decision: 'APPROVED',
    );
    expect(approved?.subStatus, ServiceOrderSubStatus.priceApproved);

    final completed = await controller.completeOrderRemote('ord-jasa-live-1');
    expect(completed?.subStatus, ServiceOrderSubStatus.completedNormal);
  });
}
