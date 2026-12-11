import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/worker_operational_models.dart';
import '../models/worker_portal_models.dart';

/// Client for SERVIO Identity Service (`:8001`) worker operational endpoints.
class WorkerIdentityApiService {
  WorkerIdentityApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = (baseUrl ?? ApiConfig.identityBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Fetches worker readiness status via `GET /worker/availability`.
  Future<WorkerAvailabilitySnapshot> fetchAvailability() async {
    final response = await _client.get('$_baseUrl/worker/availability');
    return WorkerAvailabilitySnapshot.fromJson(_unwrapDataMap(response));
  }

  /// Toggles worker readiness via `PATCH /worker/availability`.
  Future<WorkerAvailabilitySnapshot> updateAvailability({
    required bool isAvailable,
  }) async {
    final response = await _client.patch(
      '$_baseUrl/worker/availability',
      body: <String, dynamic>{
        'status': isAvailable ? 'AVAILABLE' : 'UNAVAILABLE',
      },
    );
    return WorkerAvailabilitySnapshot.fromJson(_unwrapDataMap(response));
  }

  /// Fetches shift check-ins & punctuality summary via `GET /worker/check-ins`.
  Future<WorkerCheckInOverview> fetchCheckIns({int? month, int? year}) async {
    final response = await _client.get(
      '$_baseUrl/worker/check-ins',
      queryParameters: <String, String>{
        if (month != null) 'month': '$month',
        if (year != null) 'year': '$year',
      },
    );
    return WorkerCheckInOverview.fromJson(_unwrapDataMap(response));
  }

  /// Submits today's shift check-in via `POST /worker/check-in`.
  Future<({WorkerCheckInRecord checkin, WorkerCheckInSummary summary})>
  submitCheckIn({
    required double latitude,
    required double longitude,
    int? accuracyMeters,
    String? locationLabel,
    String? notes,
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/check-in',
      body: <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        if (accuracyMeters != null) 'accuracy_m': accuracyMeters,
        if (locationLabel != null && locationLabel.trim().isNotEmpty)
          'location_label': locationLabel.trim(),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    final data = _unwrapDataMap(response);
    return (
      checkin: WorkerCheckInRecord.fromJson(_asMap(data['checkin'])),
      summary: WorkerCheckInSummary.fromJson(_asMap(data['summary'])),
    );
  }

  /// Fetches worker GPS telemetry state via `GET /worker/location`.
  Future<WorkerGpsTelemetryState> fetchLocation({
    String sharedWithOrgName = 'Mitra Penyedia Jasa',
  }) async {
    final response = await _client.get('$_baseUrl/worker/location');
    return _mapGpsTelemetry(
      _unwrapDataMap(response),
      sharedWithOrgName: sharedWithOrgName,
    );
  }

  /// Updates worker GPS telemetry state via `POST /worker/location`.
  Future<WorkerGpsTelemetryState> updateLocation({
    required bool isTracking,
    double? latitude,
    double? longitude,
    int? accuracyMeters,
    String? address,
    String sharedWithOrgName = 'Mitra Penyedia Jasa',
  }) async {
    final response = await _client.post(
      '$_baseUrl/worker/location',
      body: <String, dynamic>{
        'is_tracking': isTracking,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (accuracyMeters != null) 'accuracy_m': accuracyMeters,
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
      },
    );
    return _mapGpsTelemetry(
      _unwrapDataMap(response),
      sharedWithOrgName: sharedWithOrgName,
    );
  }

  WorkerGpsTelemetryState _mapGpsTelemetry(
    Map<String, dynamic> data, {
    required String sharedWithOrgName,
  }) {
    final isTracking = data['is_tracking'] == true;
    final lat = _asNullableDouble(data['latitude']);
    final lng = _asNullableDouble(data['longitude']);
    final accuracyRaw = data['accuracy_m'];
    final accuracyMeters = accuracyRaw is int
        ? accuracyRaw
        : (accuracyRaw is num ? accuracyRaw.round() : 0);
    final address = _nonEmptyString(data['address']);
    final updatedAt = _parseDateTime(data['updated_at']);

    final coordinateLabel = (lat != null && lng != null)
        ? '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}'
        : 'Belum tersedia';

    return WorkerGpsTelemetryState(
      isActive: isTracking,
      coordinateLabel: coordinateLabel,
      accuracyMeters: accuracyMeters,
      lastUpdatedLabel: _formatUpdatedLabel(updatedAt),
      statusCode: isTracking ? 'TRACKING_ACTIVE' : 'TRACKING_OFF',
      sharedWithOrgName: sharedWithOrgName,
      lastAddress: address ?? 'Belum tersedia',
    );
  }

  Map<String, dynamic> _unwrapDataMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return response;
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const <String, dynamic>{};
  }

  double? _asNullableDouble(Object? value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  DateTime? _parseDateTime(Object? value) {
    if (value is DateTime) return value;
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value.trim());
    }
    return null;
  }

  String _formatUpdatedLabel(DateTime? dt) {
    if (dt == null) return 'Belum diperbarui';
    final local = dt.toLocal();
    final d = local.day.toString().padLeft(2, '0');
    final m = local.month.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$d/$m/${local.year} $h:$min';
  }

  String? _nonEmptyString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }
}
