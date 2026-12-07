import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../../account/models/account_feature_models.dart';
import '../models/service_order_models.dart';
import '../models/service_order_stage.dart';
import 'order_jasa_json_mappers.dart';

/// Client for SERVIO Order Jasa Service (`05B`, port `:8007`).
class OrderJasaApiService {
  OrderJasaApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = (baseUrl ?? ApiConfig.orderJasaBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;
  int _idempotencySeq = 0;

  String _nextKey(String prefix) {
    _idempotencySeq += 1;
    return 'mob-05b-$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idempotencySeq';
  }

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Lists customer service orders via `GET /orders`.
  Future<List<ServiceOrderModel>> fetchOrders({
    String? status,
    int perPage = 30,
  }) async {
    final response = await _client.get(
      '$_baseUrl/orders',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      },
    );
    final rawData = response['data'];
    final rows = rawData is Map
        ? asJasaList(rawData['data'] ?? rawData['items'])
        : asJasaList(rawData);
    return rows.map(mapServiceOrder).toList(growable: false);
  }

  /// Fetches full service order details via `GET /orders/{id}`.
  Future<ServiceOrderModel> fetchOrderDetail(String orderId) async {
    final response = await _client.get('$_baseUrl/orders/$orderId');
    return mapServiceOrder(asJasaMap(response['data']));
  }

  /// Fetches the live tracking status & timeline via `GET /orders/{id}/timeline`.
  Future<
    ({
      String status,
      TrackingStatus trackingStatus,
      List<ServiceOrderTimelineEvent> events,
    })
  >
  fetchOrderTimeline(String orderId) async {
    final response = await _client.get('$_baseUrl/orders/$orderId/timeline');
    final data = asJasaMap(response['data']);
    final status = (data['status'] ?? '').toString();
    final eventsRaw = asJasaList(data['timeline'] ?? data['events']);
    final events = <ServiceOrderTimelineEvent>[];
    for (var i = 0; i < eventsRaw.length; i++) {
      events.add(mapTimelineEvent(eventsRaw[i], i));
    }
    return (
      status: status,
      trackingStatus: resolveTrackingStatus(
        status,
        data['tracking_status']?.toString(),
      ),
      events: events,
    );
  }

  /// Fetches payment obligations for [orderId] via `GET /orders/{id}/payments`.
  Future<List<Map<String, dynamic>>> fetchOrderPayments(String orderId) async {
    final response = await _client.get('$_baseUrl/orders/$orderId/payments');
    final rawData = response['data'];
    if (rawData is Map) {
      return asJasaList(rawData['obligations'] ?? rawData['items']);
    }
    return asJasaList(rawData);
  }

  /// Retries active payment obligation via `POST /orders/{id}/payments/retry`.
  Future<Map<String, dynamic>> retryPayment(String orderId) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/payments/retry',
      body: const <String, dynamic>{},
      idempotencyKey: _nextKey('pay-retry'),
    );
    return asJasaMap(response['data']);
  }

  /// Switches payment channel via `POST /orders/{id}/payments/switch-method`.
  Future<Map<String, dynamic>> switchPaymentMethod({
    required String orderId,
    required String obligationId,
    required String paymentMethod,
  }) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/payments/switch-method',
      body: <String, dynamic>{
        'obligation_id': obligationId,
        'payment_method': paymentMethod,
      },
      idempotencyKey: _nextKey('pay-switch'),
    );
    return asJasaMap(response['data']);
  }

  /// Creates a service order booking via `POST /orders`.
  Future<ServiceOrderModel> createBooking({
    required String serviceOfferingId,
    required String addressId,
    required DateTime scheduledStartAt,
    DateTime? scheduledEndAt,
    required String complaintText,
    Map<String, dynamic>? symptomsJson,
    List<String>? customerMediaRefs,
    String? paymentMethod,
  }) async {
    final endAt =
        scheduledEndAt ?? scheduledStartAt.add(const Duration(hours: 2));
    final response = await _client.post(
      '$_baseUrl/orders',
      body: <String, dynamic>{
        'service_offering_id': serviceOfferingId,
        'address_id': addressId,
        'scheduled_start_at': scheduledStartAt.toUtc().toIso8601String(),
        'scheduled_end_at': endAt.toUtc().toIso8601String(),
        'complaint_text': complaintText,
        if (symptomsJson != null) 'symptoms_json': symptomsJson,
        if (customerMediaRefs != null) 'customer_media_refs': customerMediaRefs,
        if (paymentMethod != null && paymentMethod.isNotEmpty)
          'payment_method': paymentMethod,
      },
      idempotencyKey: _nextKey('book'),
    );
    return mapServiceOrder(asJasaMap(response['data']));
  }

  /// Submits quotation consent (`APPROVED` / `REJECTED`) via `POST /orders/{id}/consent`.
  Future<void> submitConsent({
    required String orderId,
    required String decision,
    String method = 'CUSTOMER_REMOTE',
    bool statementAcknowledged = true,
  }) async {
    await _client.post(
      '$_baseUrl/orders/$orderId/consent',
      body: <String, dynamic>{
        'decision': decision,
        'method': method,
        'statement_acknowledged': statementAcknowledged,
      },
      idempotencyKey: _nextKey('consent'),
    );
  }

  /// Marks execution proof as verified & completes order via `POST /orders/{id}/complete`.
  Future<void> completeOrder(String orderId) async {
    await _client.post(
      '$_baseUrl/orders/$orderId/complete',
      body: const <String, dynamic>{},
      idempotencyKey: _nextKey('complete'),
    );
  }

  /// Cancels a service order via `POST /orders/{id}/cancel`.
  Future<void> cancelOrder(
    String orderId, {
    String? reasonCode,
    String? reasonText,
  }) async {
    await _client.post(
      '$_baseUrl/orders/$orderId/cancel',
      body: <String, dynamic>{
        if (reasonCode != null && reasonCode.isNotEmpty)
          'reason_code': reasonCode,
        if (reasonText != null && reasonText.isNotEmpty)
          'reason_text': reasonText,
      },
      idempotencyKey: _nextKey('cancel'),
    );
  }

  /// Raises a post-visit issue or rework request via `POST /orders/{id}/issues`.
  Future<void> raiseIssue({
    required String orderId,
    required String issueKind,
    required String description,
    List<String>? evidenceRefs,
  }) async {
    await _client.post(
      '$_baseUrl/orders/$orderId/issues',
      body: <String, dynamic>{
        'issue_kind': issueKind,
        'description': description,
        if (evidenceRefs != null && evidenceRefs.isNotEmpty)
          'evidence_refs': evidenceRefs,
      },
      idempotencyKey: _nextKey('issue'),
    );
  }

  /// Fetches customer service logbook entries via `GET /logbook`.
  Future<List<ServiceLogbookEntry>> fetchLogbook({
    String? search,
    String? serviceOfferingId,
    int page = 1,
    int perPage = 20,
  }) async {
    final response = await _client.get(
      '$_baseUrl/logbook',
      queryParameters: <String, String>{
        'page': '$page',
        'per_page': '$perPage',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (serviceOfferingId != null && serviceOfferingId.trim().isNotEmpty)
          'service_offering_id': serviceOfferingId.trim(),
      },
    );
    final rawData = response['data'];
    final List<Map<String, dynamic>> rows;
    if (rawData is Map) {
      rows = asJasaList(rawData['items'] ?? rawData['data']);
    } else {
      rows = asJasaList(rawData);
    }
    return rows.map(mapLogbookEntry).toList(growable: false);
  }
}
