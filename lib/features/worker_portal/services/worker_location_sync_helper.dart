import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/utils/distance_calculator.dart';
import '../../service_orders/services/order_jasa_api_service.dart';
import '../models/worker_portal_models.dart';
import 'worker_identity_api_service.dart';

/// Lightweight GPS coordinate sample captured from device sensors.
class WorkerGpsSample {
  const WorkerGpsSample({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.timestamp,
  });

  final double latitude;
  final double longitude;
  final int accuracyMeters;
  final DateTime timestamp;
}

/// Permission resolution outcome for worker GPS operations.
enum WorkerLocationPermissionStatus {
  granted,
  serviceDisabled,
  denied,
  deniedForever,
}

/// Typed permission check result carrying optional user-facing guidance.
class WorkerLocationPermissionResult {
  const WorkerLocationPermissionResult({
    required this.status,
    this.errorMessage,
  });

  final WorkerLocationPermissionStatus status;
  final String? errorMessage;

  bool get isGranted => status == WorkerLocationPermissionStatus.granted;
}

/// Captures device GPS telemetry, enforces permissions, and syncs `:8001` & `:8007`.
class WorkerLocationSyncHelper {
  WorkerLocationSyncHelper({
    this.workerIdentityApi,
    this.orderJasaApi,
    Future<bool> Function()? isLocationServiceEnabled,
    Future<LocationPermission> Function()? checkPermission,
    Future<LocationPermission> Function()? requestPermission,
    Future<WorkerGpsSample> Function()? fetchCurrentSample,
    Stream<WorkerGpsSample> Function({bool isOtwActive})? positionStreamFactory,
    DateTime Function()? nowProvider,
  }) : _isLocationServiceEnabled =
           isLocationServiceEnabled ?? Geolocator.isLocationServiceEnabled,
       _checkPermission = checkPermission ?? Geolocator.checkPermission,
       _requestPermission = requestPermission ?? Geolocator.requestPermission,
       _fetchCurrentSample = fetchCurrentSample ?? _defaultFetchSample,
       _positionStreamFactory =
           positionStreamFactory ?? _defaultPositionStream,
       _nowProvider = nowProvider ?? DateTime.now;

  final WorkerIdentityApiService? workerIdentityApi;
  final OrderJasaApiService? orderJasaApi;
  final Future<bool> Function() _isLocationServiceEnabled;
  final Future<LocationPermission> Function() _checkPermission;
  final Future<LocationPermission> Function() _requestPermission;
  final Future<WorkerGpsSample> Function() _fetchCurrentSample;
  final Stream<WorkerGpsSample> Function({bool isOtwActive})
  _positionStreamFactory;
  final DateTime Function() _nowProvider;

  StreamSubscription<WorkerGpsSample>? _positionSub;
  DateTime? _lastPushAt;
  bool _isPushing = false;
  bool _disposed = false;

  bool get isTrackingStreamActive => _positionSub != null;

  static Future<WorkerGpsSample> _defaultFetchSample() async {
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
    return WorkerGpsSample(
      latitude: pos.latitude,
      longitude: pos.longitude,
      accuracyMeters: pos.accuracy.round(),
      timestamp: pos.timestamp,
    );
  }

  static Stream<WorkerGpsSample> _defaultPositionStream({
    bool isOtwActive = false,
  }) {
    final LocationSettings settings;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      settings = AndroidSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
        foregroundNotificationConfig: isOtwActive
            ? const ForegroundNotificationConfig(
                notificationTitle: 'SERVIO Pelacakan Aktif',
                notificationText:
                    'Lokasi perjalanan Anda sedang dibagikan ke penyedia jasa dan pelanggan.',
                enableWakeLock: true,
              )
            : null,
      );
    } else {
      settings = const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      );
    }

    return Geolocator.getPositionStream(locationSettings: settings).map(
      (pos) => WorkerGpsSample(
        latitude: pos.latitude,
        longitude: pos.longitude,
        accuracyMeters: pos.accuracy.round(),
        timestamp: pos.timestamp,
      ),
    );
  }

  /// Validates GPS service + permission without throwing unhandled exceptions.
  Future<WorkerLocationPermissionResult> ensurePermission() async {
    try {
      final serviceEnabled = await _isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const WorkerLocationPermissionResult(
          status: WorkerLocationPermissionStatus.serviceDisabled,
          errorMessage:
              'GPS perangkat nonaktif. Aktifkan layanan lokasi untuk melanjutkan.',
        );
      }

      var permission = await _checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const WorkerLocationPermissionResult(
          status: WorkerLocationPermissionStatus.denied,
          errorMessage:
              'Izin lokasi GPS ditolak. Izinkan akses lokasi agar dapat check-in dan melacak tugas.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        return const WorkerLocationPermissionResult(
          status: WorkerLocationPermissionStatus.deniedForever,
          errorMessage:
              'Izin lokasi GPS ditolak permanen. Buka Pengaturan aplikasi untuk mengaktifkan izin lokasi.',
        );
      }

      return const WorkerLocationPermissionResult(
        status: WorkerLocationPermissionStatus.granted,
      );
    } catch (_) {
      return const WorkerLocationPermissionResult(
        status: WorkerLocationPermissionStatus.serviceDisabled,
        errorMessage:
            'Layanan GPS tidak dapat diakses pada perangkat saat ini.',
      );
    }
  }

  /// Ensures GPS permissions are granted and captures the current [WorkerGpsSample].
  Future<({WorkerGpsSample? sample, String? errorMessage})>
  ensurePermissionAndCaptureSample({bool isOtwActive = false}) async {
    final perm = await ensurePermission();
    if (!perm.isGranted) {
      return (sample: null, errorMessage: perm.errorMessage);
    }
    try {
      final sample = await _fetchCurrentSample();
      return (sample: sample, errorMessage: null);
    } catch (_) {
      return (
        sample: null,
        errorMessage:
            'Gagal membaca koordinat GPS perangkat. Pastikan sinyal GPS aktif.',
      );
    }
  }

  /// Pushes current GPS coordinates to `:8001/worker/location` and optional `:8007` task tracking.
  Future<WorkerGpsTelemetryState?> pushCurrentTelemetry({
    WorkerGpsSample? overrideSample,
    String? activeTaskAssignmentId,
    int? etaMinutes,
    double? distanceKm,
    String sharedWithOrgName = 'Mitra Penyedia Jasa',
    String? address,
  }) async {
    if (_disposed) return null;

    WorkerGpsSample? sample = overrideSample;
    if (sample == null) {
      final captured = await ensurePermissionAndCaptureSample(
        isOtwActive:
            activeTaskAssignmentId != null &&
            activeTaskAssignmentId.trim().isNotEmpty,
      );
      sample = captured.sample;
    }
    if (sample == null || _disposed) return null;

    WorkerGpsTelemetryState? latestTelemetry;
    if (workerIdentityApi != null) {
      try {
        latestTelemetry = await workerIdentityApi!.updateLocation(
          isTracking: true,
          latitude: sample.latitude,
          longitude: sample.longitude,
          accuracyMeters: sample.accuracyMeters,
          address: address,
          sharedWithOrgName: sharedWithOrgName,
        );
      } catch (_) {
        // Keep task-level location ping alive even if profile telemetry endpoint fails transiently.
      }
    }

    final cleanAssignmentId = activeTaskAssignmentId?.trim();
    if (orderJasaApi != null &&
        cleanAssignmentId != null &&
        cleanAssignmentId.isNotEmpty) {
      try {
        await orderJasaApi!.updateWorkerTaskLocation(
          assignmentId: cleanAssignmentId,
          latitude: sample.latitude,
          longitude: sample.longitude,
          accuracyMeters: sample.accuracyMeters,
          etaMinutes: etaMinutes,
          distanceKm: distanceKm,
        );
      } catch (_) {
        // Background ping failures should not crash periodic GPS tracking.
      }
    }

    return latestTelemetry ??
        WorkerGpsTelemetryState(
          isActive: true,
          coordinateLabel:
              '${sample.latitude.toStringAsFixed(6)}, ${sample.longitude.toStringAsFixed(6)}',
          accuracyMeters: sample.accuracyMeters,
          lastUpdatedLabel: 'Baru saja',
          statusCode: 'TRACKING_ACTIVE',
          sharedWithOrgName: sharedWithOrgName,
          lastAddress: address ?? 'Belum tersedia',
        );
  }

  /// Starts throttled periodic GPS tracking for active `OTW` / `ARRIVED` assignments.
  void startPeriodicTracking({
    required bool Function() isOtwActiveProvider,
    required String? Function() activeTaskAssignmentIdProvider,
    void Function(WorkerGpsTelemetryState state)? onTelemetryUpdated,
    double? Function()? destinationLatProvider,
    double? Function()? destinationLngProvider,
    String sharedWithOrgName = 'Mitra Penyedia Jasa',
    Duration minPushInterval = const Duration(seconds: 10),
  }) {
    if (_disposed) return;
    unawaited(_positionSub?.cancel());
    _positionSub = null;

    Stream<WorkerGpsSample> stream;
    try {
      stream = _positionStreamFactory(isOtwActive: isOtwActiveProvider());
    } catch (_) {
      return;
    }

    _positionSub = stream.listen(
      (sample) {
        if (_disposed || _isPushing) return;
        final now = _nowProvider();
        if (_lastPushAt != null &&
            now.difference(_lastPushAt!) < minPushInterval) {
          return;
        }
        _isPushing = true;
        _lastPushAt = now;

        final destLat = destinationLatProvider?.call();
        final destLng = destinationLngProvider?.call();
        double? distanceKm;
        int? etaMinutes;
        if (destLat != null && destLng != null) {
          distanceKm = double.parse(
            DistanceCalculator.calculateKm(
              sample.latitude,
              sample.longitude,
              destLat,
              destLng,
            ).toStringAsFixed(2),
          );
          // Urban field technician average ~25 km/h (~2.4 min/km)
          etaMinutes = distanceKm < 0.05
              ? 0
              : ((distanceKm / 25.0) * 60).round().clamp(1, 180);
        }

        unawaited(
          pushCurrentTelemetry(
            overrideSample: sample,
            activeTaskAssignmentId: activeTaskAssignmentIdProvider(),
            etaMinutes: etaMinutes,
            distanceKm: distanceKm,
            sharedWithOrgName: sharedWithOrgName,
          ).then((state) {
            if (state != null && !_disposed) {
              onTelemetryUpdated?.call(state);
            }
          }).whenComplete(() {
            _isPushing = false;
          }),
        );
      },
      onError: (_) {
        // Swallow platform stream errors cleanly in background tracking.
      },
    );
  }

  /// Stops active GPS position stream subscription.
  Future<void> stopTracking() async {
    final sub = _positionSub;
    _positionSub = null;
    _lastPushAt = null;
    _isPushing = false;
    if (sub != null) {
      await sub.cancel();
    }
  }

  /// Disposes stream resources cleanly.
  Future<void> dispose() async {
    _disposed = true;
    await stopTracking();
  }
}
