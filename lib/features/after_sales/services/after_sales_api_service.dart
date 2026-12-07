import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/after_sales_models.dart';
import 'after_sales_json_mappers.dart';

/// Client for SERVIO After-Sales Service (`:8008`) Warranties, Cases/Returns & Reviews.
class AfterSalesApiService {
  AfterSalesApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = (baseUrl ?? '${ApiConfig.afterSalesBaseUrl}/after-sales')
           .replaceFirst(RegExp(r'/+$'), '');

  final ApiClient _client;
  final String _baseUrl;
  int _idempotencySeq = 0;

  String _nextKey(String prefix) {
    _idempotencySeq += 1;
    return 'mob-07-$prefix-${DateTime.now().microsecondsSinceEpoch}-$_idempotencySeq';
  }

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Fetches customer warranty entitlements via `GET /warranties`.
  Future<List<WarrantyCardModel>> fetchWarranties({
    String? state,
    String? type,
    int perPage = 30,
  }) async {
    final response = await _client.get(
      '$_baseUrl/warranties',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (state != null && state.isNotEmpty) 'state': state,
        if (type != null && type.isNotEmpty) 'type': type,
      },
    );
    return asAsList(response['data'])
        .map(mapWarrantyEntitlement)
        .toList(growable: false);
  }

  /// Fetches customer claims & physical return cases via `GET /cases`.
  Future<({List<WarrantyClaimCaseModel> cases, List<ReturnShipmentModel> returns})>
  fetchCasesWithReturns({
    String? type,
    String? status,
    int perPage = 30,
  }) async {
    final response = await _client.get(
      '$_baseUrl/cases',
      queryParameters: <String, String>{
        'per_page': '$perPage',
        if (type != null && type.isNotEmpty) 'type': type,
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    final rows = asAsList(response['data']);
    final cases = rows.map(mapAfterSalesCase).toList(growable: false);
    final returns = rows
        .map(mapCaseToReturnShipment)
        .whereType<ReturnShipmentModel>()
        .toList(growable: false);
    return (cases: cases, returns: returns);
  }

  /// Fetches customer after-sales cases list.
  Future<List<WarrantyClaimCaseModel>> fetchCases({
    String? type,
    String? status,
    int perPage = 30,
  }) async {
    final res = await fetchCasesWithReturns(
      type: type,
      status: status,
      perPage: perPage,
    );
    return res.cases;
  }

  /// Fetches a single case detail via `GET /cases/{id}`.
  Future<WarrantyClaimCaseModel> fetchCaseDetail(String caseId) async {
    final response = await _client.get('$_baseUrl/cases/$caseId');
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Submits a warranty claim or return request via `POST /cases`.
  Future<WarrantyClaimCaseModel> submitCase({
    required String sourceOrderKind,
    required String sourceOrderId,
    required String caseType,
    required String initialSolution,
    required String reasonCode,
    required String description,
    List<Map<String, dynamic>> items = const <Map<String, dynamic>>[],
    String? entitlementId,
    String? sourceMerchantOrderId,
    String? ownerOrgId,
    String? ownerOrgType,
    List<Map<String, dynamic>> evidenceData = const <Map<String, dynamic>>[],
  }) async {
    final response = await _client.post(
      '$_baseUrl/cases',
      body: <String, dynamic>{
        'source_order_kind': sourceOrderKind,
        'source_order_id': sourceOrderId,
        'case_type': caseType,
        'initial_solution': initialSolution,
        'reason_code': reasonCode,
        'description': description,
        if (items.isNotEmpty) 'items': items,
        if (entitlementId != null && entitlementId.isNotEmpty)
          'entitlement_id': entitlementId,
        if (sourceMerchantOrderId != null && sourceMerchantOrderId.isNotEmpty)
          'source_merchant_order_id': sourceMerchantOrderId,
        if (ownerOrgId != null && ownerOrgId.isNotEmpty)
          'owner_org_id': ownerOrgId,
        if (ownerOrgType != null && ownerOrgType.isNotEmpty)
          'owner_org_type': ownerOrgType,
        if (evidenceData.isNotEmpty) 'evidence_data': evidenceData,
      },
      idempotencyKey: _nextKey('case'),
    );
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Attaches extra evidence via `POST /cases/{id}/evidence`.
  Future<void> addEvidence({
    required String caseId,
    required String mediaRef,
    String contentType = 'image/jpeg',
    int sizeBytes = 1024,
  }) async {
    await _client.post(
      '$_baseUrl/cases/$caseId/evidence',
      body: <String, dynamic>{
        'media_ref': mediaRef,
        'content_type': contentType,
        'size_bytes': sizeBytes,
      },
    );
  }

  /// Submits Accept/Decline consent on an alternative solution proposal.
  Future<WarrantyClaimCaseModel> submitConsent({
    required String caseId,
    required String proposalId,
    required String decision,
    String? reason,
  }) async {
    final response = await _client.post(
      '$_baseUrl/cases/$caseId/solutions/$proposalId/decision',
      body: <String, dynamic>{
        'decision': decision,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      idempotencyKey: _nextKey('consent'),
    );
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Reports overdue or rejected case to Servio Support (`POST /cases/{id}/report-issue`).
  Future<WarrantyClaimCaseModel> reportIssue({
    required String caseId,
    required String reason,
  }) async {
    final response = await _client.post(
      '$_baseUrl/cases/$caseId/report-issue',
      body: <String, dynamic>{'reason': reason},
    );
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Submits return shipping tracking via `POST /cases/{id}/return-shipment`.
  Future<WarrantyClaimCaseModel> submitReturnShipment({
    required String caseId,
    required String courierName,
    String trackingNumber = '',
    int shippingFeePaidIdr = 0,
    String? shippingReceiptRef,
    String? feePaymentProofRef,
    String? customerNotes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/cases/$caseId/return-shipment',
      body: <String, dynamic>{
        'courier_name': courierName,
        if (trackingNumber.trim().isNotEmpty)
          'tracking_number': trackingNumber.trim(),
        'shipping_fee_paid_idr': shippingFeePaidIdr,
        if (shippingReceiptRef != null && shippingReceiptRef.trim().isNotEmpty)
          'shipping_receipt_ref': shippingReceiptRef.trim(),
        if (feePaymentProofRef != null && feePaymentProofRef.trim().isNotEmpty)
          'fee_payment_proof_ref': feePaymentProofRef.trim(),
        if (customerNotes != null && customerNotes.trim().isNotEmpty)
          'customer_notes': customerNotes.trim(),
      },
      idempotencyKey: _nextKey('retship'),
    );
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Confirms case resolution completion via `POST /cases/{id}/confirm-completion`.
  Future<WarrantyClaimCaseModel> confirmCompletion({
    required String caseId,
    String? notes,
    int? rating,
  }) async {
    final response = await _client.post(
      '$_baseUrl/cases/$caseId/confirm-completion',
      body: <String, dynamic>{
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        if (rating != null) 'rating': rating,
      },
      idempotencyKey: _nextKey('complete'),
    );
    return mapAfterSalesCase(asAsMap(response['data']));
  }

  /// Submits permanent 1x multi-target review via `POST /reviews`.
  Future<OrderReviewRecordModel> submitReview({
    required String sourceKind,
    required String sourceOrderId,
    String? sourceMerchantOrderId,
    required List<Map<String, dynamic>> ratings,
  }) async {
    final response = await _client.post(
      '$_baseUrl/reviews',
      body: <String, dynamic>{
        'source_kind': sourceKind,
        'source_order_id': sourceOrderId,
        if (sourceMerchantOrderId != null && sourceMerchantOrderId.isNotEmpty)
          'source_merchant_order_id': sourceMerchantOrderId,
        'ratings': ratings,
      },
      idempotencyKey: _nextKey('review'),
    );
    return mapReviewSubmission(asAsMap(response['data']));
  }

  /// Fetches customer submitted reviews via `GET /reviews/my`.
  Future<List<OrderReviewRecordModel>> fetchMyReviews({
    List<String>? orderIds,
  }) async {
    final response = await _client.get(
      '$_baseUrl/reviews/my',
      queryParameters: (orderIds != null && orderIds.isNotEmpty)
          ? <String, String>{'order_ids': orderIds.join(',')}
          : null,
    );
    return asAsList(response['data'])
        .map(mapReviewSubmission)
        .toList(growable: false);
  }
}
