import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../../account/models/account_feature_models.dart';
import '../../worker_portal/models/worker_operational_models.dart';
import '../../worker_portal/models/worker_portal_models.dart';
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
       _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.orderJasaBaseUrl);

  static String _normalizeBaseUrl(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'/+$'), '');
    return cleaned.endsWith('/order-jasa') ? cleaned : '$cleaned/order-jasa';
  }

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

  /// Lists worker assignment tasks via `GET /worker/tasks` and deduplicates attempts per order.
  Future<List<ServiceOrderModel>> fetchWorkerTasks({
    String? status,
    int perPage = 50,
  }) async {
    final response = await _client.get(
      '$_baseUrl/worker/tasks',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (status != null && status.trim().isNotEmpty) 'status': status.trim(),
      },
    );
    final rawData = response['data'];
    final rows = rawData is Map
        ? asJasaList(rawData['data'] ?? rawData['items'])
        : asJasaList(rawData);
    return deduplicateAndMapWorkerTasks(rows);
  }

  /// Fetches a single worker task detail via `GET /worker/tasks/{id}`.
  Future<ServiceOrderModel> fetchWorkerTaskDetail(
    String assignmentIdOrOrderId,
  ) async {
    final response = await _client.get(
      '$_baseUrl/worker/tasks/$assignmentIdOrOrderId',
    );
    return mapWorkerTask(asJasaMap(response['data']));
  }

  /// Uploads worker evidence photo via multipart `POST /worker/media` and returns its URL.
  Future<String> uploadWorkerMedia({
    List<int>? fileBytes,
    String? filePath,
    required String fileName,
    String? purpose,
  }) async {
    final response = await _client.multipartPost(
      '$_baseUrl/worker/media',
      fields: <String, String>{
        if (purpose != null && purpose.isNotEmpty) 'purpose': purpose,
      },
      fileField: 'file',
      fileBytes: fileBytes,
      filePath: filePath,
      fileName: fileName,
    );
    return asJasaNonEmptyString(asJasaMap(response['data'])['url']) ?? '';
  }

  /// Responds to a worker assignment (`ACCEPT` / `REJECT`) via `POST /worker/tasks/{id}/respond`.
  Future<Map<String, dynamic>> respondWorkerTask({
    required String assignmentId,
    required String decision,
    String? reason,
    String? notes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/respond',
      body: <String, dynamic>{
        'decision': decision,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      idempotencyKey: _nextKey('wrk-respond'),
    );
    return asJasaMap(response['data']);
  }

  /// Advances visit status (`OTW`, `ARRIVED`, `START_DIAGNOSIS`, `START_EXECUTION`) via `POST /worker/tasks/{id}/visit`.
  Future<Map<String, dynamic>> advanceWorkerVisit({
    required String assignmentId,
    required String action,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/visit',
      body: <String, dynamic>{'action': action},
      idempotencyKey: _nextKey('wrk-visit'),
    );
    return asJasaMap(response['data']);
  }

  /// Submits technician diagnosis & cost proposal via `POST /worker/tasks/{id}/diagnosis`.
  Future<Map<String, dynamic>> submitWorkerDiagnosis({
    required String assignmentId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/diagnosis',
      body: payload,
      idempotencyKey: _nextKey('wrk-diag'),
    );
    return asJasaMap(response['data']);
  }

  /// Records customer in-person consent on-site via `POST /orders/{id}/consent`.
  Future<Map<String, dynamic>> recordInPersonConsent({
    required String orderId,
    required String decision,
  }) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/consent',
      body: <String, dynamic>{
        'method': 'WORKER_RECORDED_IN_PERSON',
        'decision': decision,
        'statement_acknowledged': true,
        'customer_present_reported': true,
      },
      idempotencyKey: _nextKey('wrk-consent'),
    );
    return asJasaMap(response['data']);
  }

  /// Finishes execution and uploads mandatory evidence via `POST /worker/tasks/{id}/execution/finish`.
  Future<Map<String, dynamic>> finishWorkerExecution({
    required String assignmentId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/execution/finish',
      body: payload,
      idempotencyKey: _nextKey('wrk-finish'),
    );
    return asJasaMap(response['data']);
  }

  /// Closes the field visit via `POST /worker/tasks/{id}/visit/close`.
  Future<Map<String, dynamic>> closeWorkerVisit({
    required String assignmentId,
    String? reason,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/visit/close',
      body: <String, dynamic>{
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
      idempotencyKey: _nextKey('wrk-close'),
    );
    return asJasaMap(response['data']);
  }

  /// Reports an operational field issue via `POST /worker/tasks/{id}/issues`.
  Future<Map<String, dynamic>> raiseWorkerIssue({
    required String assignmentId,
    required String issueKind,
    required String description,
    List<String> evidenceRefs = const <String>[],
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/issues',
      body: <String, dynamic>{
        'issue_kind': issueKind,
        'description': description,
        if (evidenceRefs.isNotEmpty) 'evidence_refs': evidenceRefs,
      },
      idempotencyKey: _nextKey('wrk-issue'),
    );
    return asJasaMap(response['data']);
  }

  /// Pings worker GPS coordinates for an active task via `POST /worker/tasks/{id}/location`.
  Future<Map<String, dynamic>> updateWorkerTaskLocation({
    required String assignmentId,
    required double latitude,
    required double longitude,
    int? accuracyMeters,
    int? etaMinutes,
    double? distanceKm,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/location',
      body: <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        if (accuracyMeters != null) 'accuracy_m': accuracyMeters,
        if (etaMinutes != null) 'eta_minutes': etaMinutes,
        if (distanceKm != null) 'distance_km': distanceKm,
      },
    );
    return asJasaMap(response['data']);
  }

  /// Reports trip delay before arrival via `POST /worker/tasks/{id}/delay`.
  Future<ServiceOrderModel> reportWorkerDelay({
    required String assignmentId,
    required int delayMinutes,
    required String reason,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/delay',
      body: <String, dynamic>{
        'delay_minutes': delayMinutes,
        'reason': reason,
      },
      idempotencyKey: _nextKey('wrk-delay'),
    );
    return mapWorkerTask(asJasaMap(response['data']));
  }

  /// Proposes a Rp 0 survey-fee follow-up order draft via `POST /worker/tasks/{id}/follow-up-draft`.
  Future<WorkerFollowUpDraftModel> proposeFollowUpDraft({
    required String assignmentId,
    required Map<String, dynamic> payload,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/tasks/$assignmentId/follow-up-draft',
      body: payload,
      idempotencyKey: _nextKey('wrk-followup'),
    );
    return mapFollowUpDraft(asJasaMap(response['data']));
  }

  /// Lists warranty rework jobs assigned to the worker via `GET /worker/warranty-jobs`.
  Future<List<WorkerWarrantyReworkModel>> fetchWarrantyJobs() async {
    final response = await _client.get('$_baseUrl/worker/warranty-jobs');
    final rawData = response['data'];
    final rows = rawData is Map
        ? asJasaList(rawData['data'] ?? rawData['items'])
        : asJasaList(rawData);
    return rows.map(mapWarrantyRework).toList(growable: false);
  }

  /// Executes a warranty job transition (`accept`, `otw`, `start-work`, `complete`) via `POST /worker/warranty-jobs/{id}/{action}`.
  Future<WorkerWarrantyReworkModel> warrantyAction({
    required String jobId,
    required String action,
    String? completionEvidence,
    String? notes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/warranty-jobs/$jobId/$action',
      body: <String, dynamic>{
        if (completionEvidence != null && completionEvidence.isNotEmpty)
          'completion_evidence': completionEvidence,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      idempotencyKey:
          action == 'complete' ? _nextKey('wrk-warranty-complete') : null,
    );
    return mapWarrantyRework(asJasaMap(response['data']));
  }

  /// Fetches live tracking & delay snapshot via `GET /orders/{id}/tracking`.
  Future<ServiceOrderTrackingSnapshot> fetchOrderTracking(
    String orderId,
  ) async {
    final response = await _client.get('$_baseUrl/orders/$orderId/tracking');
    return mapOrderTrackingSnapshot(asJasaMap(response['data']));
  }

  /// Customer confirms a follow-up order draft via `POST /orders/{id}/follow-up-confirm`.
  Future<ServiceOrderModel> confirmFollowUpDraft({
    required String orderId,
    required String scheduledStartAt,
    String? scheduledEndAt,
    String? notes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/orders/$orderId/follow-up-confirm',
      body: <String, dynamic>{
        'scheduled_start_at': scheduledStartAt,
        if (scheduledEndAt != null && scheduledEndAt.isNotEmpty)
          'scheduled_end_at': scheduledEndAt,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
      },
      idempotencyKey: _nextKey('cust-followup'),
    );
    return mapServiceOrder(asJasaMap(response['data']));
  }
}
