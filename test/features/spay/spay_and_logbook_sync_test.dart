import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_task5_token',
    });
  });

  test('SPayWalletController syncs balance, movements, refunds, banks, and executes live bank add + 2-stage withdrawal', () async {
    final mockFinance = MockClient((req) async {
      final path = req.url.path;
      if (req.method == 'GET' && path.endsWith('/spay/me')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'account_id': 'spay-live-1',
              'available_idr': 350000,
              'withdrawal_locked_idr': 25000,
              'can_withdraw': true,
              'source_label': 'REFUND_ONLY',
              'is_wallet_payment_enabled': false,
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/spay/me/movements')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {
                  'id': 'mov-live-1',
                  'movement_type': 'CREDIT_REFUND',
                  'amount_idr': 350000,
                  'balance_after_idr': 350000,
                  'title': 'Refund Pembatalan Order',
                  'reference_code': 'RFN-LIVE-1',
                  'created_at': '2026-12-07T09:00:00Z',
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/me/refunds')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'ref-live-1',
                'reference_number': 'RFN-LIVE-1',
                'source': 'ORDER_CANCELLATION',
                'status': 'PENDING',
                'amount_idr': 75000,
                'title': 'Refund Menunggu',
                'order_id': 'ord-9',
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/bank-destinations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'bnk-live-1',
                'bank_code': 'BCA',
                'account_last4': '8899',
                'account_holder_name_masked': 'B*** S***',
                'verification_status': 'VERIFIED',
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/withdrawals')) {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      if (req.method == 'POST' && path.endsWith('/bank-destinations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'bnk-live-2',
              'bank_code': 'BNI',
              'account_last4': '1122',
              'account_holder_name_masked': 'B*** S***',
              'verification_status': 'PENDING',
            },
          }),
          201,
        );
      }
      if (req.method == 'POST' && path.endsWith('/withdrawals/quote')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'quote_id': 'qt-wd-live-1',
              'bank_destination_id': 'bnk-live-1',
              'requested_amount_idr': 100000,
              'transfer_fee_idr': 0,
              'net_to_bank_idr': 100000,
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/withdrawals')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'withdrawal_id': 'wd-live-1',
              'status': 'REQUESTED',
              'requested_amount_idr': 100000,
              'transfer_fee_idr': 0,
              'net_to_bank_idr': 100000,
              'remaining_available_idr': 250000,
            },
          }),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    final controller = SPayWalletController(
      apiService: FinanceApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockFinance),
        baseUrl: 'http://127.0.0.1:8006/api/v1',
      ),
      canUseRemote: () => true,
      initialAvailableBalance: 0,
      initialMovements: const [],
      initialRefunds: const [],
      initialBanks: const [],
      initialWithdrawals: const [],
    );

    await controller.refreshWalletRemote();
    expect(controller.availableBalance, 350000);
    expect(controller.withdrawalLocked, 25000);
    expect(controller.pendingRefundTotal, 75000);
    expect(controller.verifiedBanks.single.id, 'bnk-live-1');

    final addedBank = await controller.addBankAccountRemote(
      bank: SupportedBank.bni,
      accountNumber: '1234561122',
      accountHolderName: 'Budi Santoso',
    );
    expect(addedBank?.id, 'bnk-live-2');
    expect(controller.banks, hasLength(2));

    final wd = await controller.submitWithdrawalRemote(
      amount: 100000,
      bankId: 'bnk-live-1',
    );
    expect(wd?.id, 'wd-live-1');
    expect(wd?.status, WithdrawalStatus.requested);
    expect(controller.availableBalance, 250000);
  });

  test('AccountHubController loadLogbook fetches live entries from :8007 /logbook', () async {
    final mockJasa = MockClient((req) async {
      if (req.method == 'GET' && req.url.path.endsWith('/logbook')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'log-live-1',
                  'order_id': 'ord-jasa-10',
                  'order_no': 'JSA-010',
                  'service_offering_id': 'srv-ac-cuci',
                  'linked_service_id': 'srv-ac-cuci',
                  'service_title': 'Cuci AC Split 1 PK',
                  'asset_name': 'AC Ruang Tamu',
                  'provider_org_id': 'prv-1',
                  'provider_name': 'Sejuk Jaya Teknik',
                  'technician_name': 'Budi Teknisi',
                  'completed_date_label': '07 Dec 2026',
                  'total_cost_idr': 150000,
                  'parts_replaced': ['Filter AC'],
                  'technician_notes': 'Tekanan freon optimal.',
                },
              ],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final hub = AccountHubController(
      orderJasaApiService: OrderJasaApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockJasa),
        baseUrl: 'http://127.0.0.1:8007/api/v1',
      ),
      canUseRemote: () => true,
      initialLogbook: const [],
    );

    await hub.loadLogbook();
    expect(hub.logbook, hasLength(1));
    expect(hub.logbook.first.title, 'Cuci AC Split 1 PK');
    expect(hub.logbook.first.costIdr, 150000);
    expect(hub.logbookError, isNull);
  });
}
