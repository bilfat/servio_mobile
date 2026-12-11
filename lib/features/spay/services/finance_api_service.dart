import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/spay_models.dart';
import 'finance_json_mappers.dart';

/// Client for SERVIO Finance & S-Pay Service (port `:8006`).
class FinanceApiService {
  FinanceApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.financeBaseUrl);

  static String _normalizeBaseUrl(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'/+$'), '');
    return cleaned.endsWith('/finance') ? cleaned : '$cleaned/finance';
  }

  final ApiClient _client;
  final String _baseUrl;
  int _idempotencySeq = 0;

  String _nextKey(String prefix) {
    _idempotencySeq += 1;
    return 'mob-fin-$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idempotencySeq';
  }

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Fetches payment status via `GET /payments/{id}`.
  Future<FinancePaymentStatusDto> fetchPayment(String paymentId) async {
    final response = await _client.get('$_baseUrl/payments/$paymentId');
    return mapFinancePaymentStatus(asFinanceMap(response['data']));
  }

  /// Actively syncs payment status with gateway via `POST /payments/{id}/sync-status`.
  Future<FinancePaymentStatusDto> syncPaymentStatus(String paymentId) async {
    final response = await _client.post(
      '$_baseUrl/payments/$paymentId/sync-status',
      body: const <String, dynamic>{},
      idempotencyKey: _nextKey('pay-sync'),
    );
    return mapFinancePaymentStatus(asFinanceMap(response['data']));
  }

  /// Fetches the authenticated customer's S-Pay summary (`GET /spay/me`).
  Future<SPayAccountSummaryDto> fetchSPayAccount() async {
    final response = await _client.get('$_baseUrl/spay/me');
    return mapSPayAccountSummary(asFinanceMap(response['data']));
  }

  /// Fetches S-Pay movements (`GET /spay/me/movements`).
  Future<List<SPayMovementItem>> fetchSPayMovements({
    String? movementType,
    int perPage = 30,
  }) async {
    final response = await _client.get(
      '$_baseUrl/spay/me/movements',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (movementType != null && movementType.trim().isNotEmpty)
          'movement_type': movementType.trim(),
      },
    );
    final rawData = response['data'];
    final List<Map<String, dynamic>> rows;
    if (rawData is Map) {
      rows = asFinanceList(rawData['data'] ?? rawData['items']);
    } else {
      rows = asFinanceList(rawData);
    }
    return rows.map(mapSPayMovement).toList(growable: false);
  }

  /// Fetches customer refund records via `GET /me/refunds`.
  Future<List<SPayRefundItem>> fetchCustomerRefunds() async {
    final response = await _client.get('$_baseUrl/me/refunds');
    final rawData = response['data'];
    final rows = rawData is Map
        ? asFinanceList(rawData['data'] ?? rawData['items'])
        : asFinanceList(rawData);
    return rows.map(mapSPayRefund).toList(growable: false);
  }

  /// Fetches verified & pending bank destinations via `GET /bank-destinations`.
  Future<List<BankDestinationModel>> fetchBankDestinations() async {
    final response = await _client.get('$_baseUrl/bank-destinations');
    return asFinanceList(response['data'])
        .map(mapBankDestination)
        .toList(growable: false);
  }

  /// Registers a bank destination via `POST /bank-destinations`.
  Future<BankDestinationModel> addBankDestination({
    required String bankCode,
    required String accountNumber,
    required String accountHolderName,
    String ownerType = 'CUSTOMER',
  }) async {
    final response = await _client.post(
      '$_baseUrl/bank-destinations',
      body: <String, dynamic>{
        'owner_type': ownerType,
        'bank_code': bankCode,
        'account_number': accountNumber,
        'account_holder_name': accountHolderName,
      },
      idempotencyKey: _nextKey('bank-add'),
    );
    return mapBankDestination(asFinanceMap(response['data']));
  }

  /// Requests a withdrawal fee quote via `POST /withdrawals/quote`.
  Future<({String quoteId, WithdrawalQuoteModel quote})> quoteWithdrawal({
    required int amountIdr,
    required String bankDestinationId,
    String ownerType = 'CUSTOMER',
  }) async {
    final response = await _client.post(
      '$_baseUrl/withdrawals/quote',
      body: <String, dynamic>{
        'owner_type': ownerType,
        'amount_idr': amountIdr,
        'bank_destination_id': bankDestinationId,
      },
    );
    final data = asFinanceMap(response['data']);
    final quote = WithdrawalQuoteModel(
      bankDestinationId: (data['bank_destination_id'] ?? bankDestinationId)
          .toString(),
      grossAmount: asFinanceInt(data['requested_amount_idr'], amountIdr),
      transferFee: asFinanceInt(data['transfer_fee_idr']),
      netAmount: asFinanceInt(data['net_to_bank_idr'], amountIdr),
      railLabel: (data['rail_label'] ?? 'BI-FAST Instant').toString(),
    );
    return (quoteId: (data['quote_id'] ?? '').toString(), quote: quote);
  }

  /// Submits a customer S-Pay refund withdrawal via `POST /withdrawals`.
  Future<({WithdrawalRequestModel withdrawal, int remainingAvailableIdr})>
  createWithdrawal({
    required String quoteId,
    required String bankDestinationId,
    required String bankLabel,
    required String maskedAccountNumber,
    required String accountHolderName,
    String? stepUpReference,
  }) async {
    final response = await _client.post(
      '$_baseUrl/withdrawals',
      body: <String, dynamic>{
        'quote_id': quoteId,
        'bank_destination_id': bankDestinationId,
        if (stepUpReference != null && stepUpReference.isNotEmpty)
          'step_up_reference': stepUpReference,
      },
      idempotencyKey: _nextKey('wd'),
    );
    final data = asFinanceMap(response['data']);
    final withdrawal = mapWithdrawalRequest(
      data,
      fallbackBankDestinationId: bankDestinationId,
      fallbackBankLabel: bankLabel,
      fallbackMaskedAccount: maskedAccountNumber,
      fallbackAccountHolderName: accountHolderName,
    );
    return (
      withdrawal: withdrawal,
      remainingAvailableIdr: asFinanceInt(data['remaining_available_idr']),
    );
  }

  /// Lists historical withdrawals via `GET /withdrawals`.
  Future<List<WithdrawalRequestModel>> fetchWithdrawals() async {
    final response = await _client.get('$_baseUrl/withdrawals');
    final rawData = response['data'];
    final rows = rawData is Map
        ? asFinanceList(rawData['data'] ?? rawData['items'])
        : asFinanceList(rawData);
    return rows.map((row) => mapWithdrawalRequest(row)).toList(growable: false);
  }

  /// Fetches active payment channels via `GET /payment-channels/active`.
  Future<List<Map<String, dynamic>>> fetchActiveChannels() async {
    final response = await _client.get(
      '$_baseUrl/payment-channels/active',
      authenticated: false,
    );
    return asFinanceList(response['data']);
  }
}
