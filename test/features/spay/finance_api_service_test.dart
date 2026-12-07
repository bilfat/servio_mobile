import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/services/finance_api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_fin_token',
    });
  });

  test('FinanceApiService fetches payment sync, S-Pay account, movements, refunds, banks, quote, and withdrawal', () async {
    final sentHeaders = <Map<String, String>>[];
    final mockClient = MockClient((req) async {
      sentHeaders.add(req.headers);
      final path = req.url.path;
      if (path.endsWith('/payments/pay-1/sync-status')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'payment_id': 'pay-1',
              'status': 'PAID',
              'method': 'QRIS',
              'channel_code': 'QRIS',
              'amount_idr': 178000,
              'base_amount_idr': 176500,
              'gateway_fee_idr': 1500,
              'synced': true,
              'sync_message': 'Pembayaran berhasil terkonfirmasi lunas.',
              'payment_instruction': {'qr_string': '000201QR'},
            },
          }),
          200,
        );
      }
      if (path.endsWith('/spay/me')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'account_id': 'spay-1',
              'available_idr': 285000,
              'withdrawal_locked_idr': 50000,
              'can_withdraw': true,
              'source_label': 'REFUND_ONLY',
              'is_wallet_payment_enabled': false,
            },
          }),
          200,
        );
      }
      if (path.endsWith('/spay/me/movements')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'data': [
                {
                  'id': 'mov-1',
                  'movement_type': 'CREDIT_REFUND',
                  'amount_idr': 150000,
                  'balance_after_idr': 285000,
                  'title': 'Refund Order #101',
                  'reference_code': 'RFN-101',
                  'created_at': '2026-12-07T10:00:00Z',
                },
              ],
            },
          }),
          200,
        );
      }
      if (path.endsWith('/me/refunds')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'ref-1',
                'reference_number': 'RFN-101',
                'source': 'ORDER_CANCELLATION',
                'status': 'SUCCEEDED',
                'amount_idr': 150000,
                'title': 'Refund Order #101',
                'order_id': 'ord-101',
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
                'id': 'bnk-1',
                'bank_code': 'BCA',
                'account_last4': '7890',
                'account_holder_name_masked': 'A*** F***',
                'verification_status': 'VERIFIED',
              },
            ],
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/bank-destinations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'bnk-2',
              'bank_code': 'MANDIRI',
              'account_last4': '4321',
              'account_holder_name_masked': 'A*** F***',
              'verification_status': 'PENDING',
            },
          }),
          201,
        );
      }
      if (path.endsWith('/withdrawals/quote')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'quote_id': 'qt-wd-1',
              'bank_destination_id': 'bnk-1',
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
              'withdrawal_id': 'wd-1',
              'status': 'REQUESTED',
              'requested_amount_idr': 100000,
              'transfer_fee_idr': 0,
              'net_to_bank_idr': 100000,
              'remaining_available_idr': 185000,
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && path.endsWith('/withdrawals')) {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      }
      return http.Response('{}', 404);
    });

    final service = FinanceApiService(
      client: ApiClient(
        tokenStorage: TokenStorage(),
        httpClient: mockClient,
      ),
      baseUrl: 'http://127.0.0.1:8006/api/v1',
    );

    final payment = await service.syncPaymentStatus('pay-1');
    expect(payment.status, 'PAID');
    expect(payment.qrString, '000201QR');

    final summary = await service.fetchSPayAccount();
    expect(summary.availableIdr, 285000);
    expect(summary.withdrawalLockedIdr, 50000);

    final movements = await service.fetchSPayMovements();
    expect(movements.single.type, SPayMovementType.creditRefund);

    final refunds = await service.fetchCustomerRefunds();
    expect(refunds.single.status, SPayRefundStatus.succeeded);

    final banks = await service.fetchBankDestinations();
    expect(banks.single.bank, SupportedBank.bca);
    expect(banks.single.verificationStatus, BankVerificationStatus.verified);

    final addedBank = await service.addBankDestination(
      bankCode: 'MANDIRI',
      accountNumber: '1234564321',
      accountHolderName: 'Ahmad Fauzi',
    );
    expect(addedBank.id, 'bnk-2');

    final quote = await service.quoteWithdrawal(
      amountIdr: 100000,
      bankDestinationId: 'bnk-1',
    );
    expect(quote.quoteId, 'qt-wd-1');
    expect(quote.quote.transferFee, 0);

    final wd = await service.createWithdrawal(
      quoteId: quote.quoteId,
      bankDestinationId: 'bnk-1',
      bankLabel: 'BCA',
      maskedAccountNumber: '•••• 7890',
      accountHolderName: 'A*** F***',
    );
    expect(wd.withdrawal.status, WithdrawalStatus.requested);
    expect(wd.remainingAvailableIdr, 185000);
    expect(sentHeaders.every((h) => h['Authorization'] == 'Bearer cust_fin_token'), isTrue);
  });
}
