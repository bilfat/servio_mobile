import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/service_orders/services/order_jasa_api_service.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_order_transitions.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_operational_models.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_identity_api_service.dart';
import 'package:servio_mobile/features/worker_portal/services/worker_location_sync_helper.dart';

part 'worker_portal_remote_sync.dart';
part 'worker_portal_offline_actions.dart';

/// Central Worker Portal state manager (`WORK-01`–`WORK-05`).
class WorkerPortalController extends ChangeNotifier {
  WorkerPortalController({
    List<ServiceOrderModel>? initialOrders,
    OrderJasaApiService? orderJasaApi,
    WorkerIdentityApiService? workerIdentityApi,
    bool Function()? canUseRemote,
    WorkerLocationSyncHelper? locationHelper,
    String? Function()? organizationNameProvider,
  }) : _orderJasaApi = orderJasaApi,
       _workerIdentityApi = workerIdentityApi,
       _canUseRemote = canUseRemote,
       _organizationNameProvider = organizationNameProvider,
       _ownsLocationHelper = locationHelper == null,
       _locationHelper =
           locationHelper ??
           WorkerLocationSyncHelper(
             workerIdentityApi: workerIdentityApi,
             orderJasaApi: orderJasaApi,
           ),
       _orders = (canUseRemote?.call() == true && initialOrders == null)
           ? <ServiceOrderModel>[]
           : List<ServiceOrderModel>.of(
               initialOrders ?? MockWorkerPortal.createInitialWorkerOrders(),
             ),
       _reworks = (canUseRemote?.call() == true && initialOrders == null)
           ? <WorkerWarrantyReworkModel>[]
           : List<WorkerWarrantyReworkModel>.of(
               MockWorkerPortal.createInitialReworkJobs(),
             ),
       _gpsTelemetry = (canUseRemote?.call() == true)
           ? _idleGpsTelemetry(organizationNameProvider?.call())
           : _defaultOfflineTelemetry;

  static WorkerGpsTelemetryState _idleGpsTelemetry(String? orgName) {
    final resolvedOrg = (orgName?.trim().isNotEmpty ?? false)
        ? orgName!.trim()
        : 'Mitra Penyedia Jasa';
    return WorkerGpsTelemetryState(
      isActive: false,
      coordinateLabel: 'Belum tersedia',
      accuracyMeters: 0,
      lastUpdatedLabel: 'Belum diperbarui',
      statusCode: 'TRACKING_OFF',
      sharedWithOrgName: resolvedOrg,
      lastAddress: 'Belum tersedia',
    );
  }

  static const WorkerGpsTelemetryState _defaultOfflineTelemetry =
      WorkerGpsTelemetryState(
        isActive: true,
        coordinateLabel: '-6.261493, 106.810600 (Kemang, Jaksel)',
        accuracyMeters: 12,
        lastUpdatedLabel: 'Baru saja',
        statusCode: 'TRACKING_ACTIVE',
        sharedWithOrgName: 'PT Servio Mandiri Teknik',
      );

  final OrderJasaApiService? _orderJasaApi;
  final WorkerIdentityApiService? _workerIdentityApi;
  final bool Function()? _canUseRemote;
  final String? Function()? _organizationNameProvider;
  final bool _ownsLocationHelper;
  final WorkerLocationSyncHelper _locationHelper;

  bool _isOnline = true;
  bool _isAvailable = true;
  bool _isSyncing = false;
  bool _isSubmitting = false;
  bool _hasSyncedRemote = false;
  bool _disposed = false;
  int _resetEpoch = 0;
  String? _avatarLabel;
  String? _actionErrorMessage;
  WorkerCheckInOverview? _checkInOverview;
  WorkerAvailabilitySnapshot? _availabilitySnapshot;
  List<ServiceOrderModel> _orders;
  List<WorkerWarrantyReworkModel> _reworks;
  final Set<String> _readyConfirmedJobIds = <String>{};
  final Map<String, List<WorkerLegacySopStep>> _legacySopStepsByJob =
      <String, List<WorkerLegacySopStep>>{};
  final Map<String, WorkerFieldIssueNote> _fieldIssuesByJob =
      <String, WorkerFieldIssueNote>{};
  final Map<String, WorkerLegacyDecisionSnapshot> _legacyDecisionsByJob =
      <String, WorkerLegacyDecisionSnapshot>{};
  DateTime _lastSyncedAt = DateTime.now();
  String _lastSyncLabel = 'Baru saja';
  WorkerOperationalAlertState _operationalAlert =
      const WorkerOperationalAlertState();
  WorkerGpsTelemetryState _gpsTelemetry;

  bool get _isRemoteEnabled =>
      (_canUseRemote?.call() == true) &&
      (_orderJasaApi != null || _workerIdentityApi != null);

  bool get isOnline => _isOnline;
  bool get isAvailable => _isAvailable;
  bool get isSyncing => _isSyncing;
  bool get isSubmitting => _isSubmitting;
  String? get actionErrorMessage => _actionErrorMessage;
  WorkerCheckInOverview? get checkInOverview => _checkInOverview;
  WorkerAvailabilitySnapshot? get availabilitySnapshot => _availabilitySnapshot;
  String? get providerOrganizationName {
    final fromSnap = _availabilitySnapshot?.organizationName?.trim();
    if (fromSnap != null && fromSnap.isNotEmpty) return fromSnap;
    final fromProvider = _organizationNameProvider?.call()?.trim();
    return (fromProvider != null && fromProvider.isNotEmpty)
        ? fromProvider
        : null;
  }

  String? get avatarLabel => _avatarLabel;
  DateTime get lastSyncedAt => _lastSyncedAt;
  String get lastSyncLabel => _lastSyncLabel;
  WorkerOperationalAlertState get operationalAlert => _operationalAlert;
  String? get lastCheckInLabel => _operationalAlert.lastCheckInLabel;
  bool get isCheckedIn => _operationalAlert.isCheckedIn;
  WorkerGpsTelemetryState get gpsTelemetry => _gpsTelemetry;
  List<ServiceOrderModel> get orders => UnmodifiableListView(_orders);
  List<WorkerWarrantyReworkModel> get reworks => UnmodifiableListView(_reworks);

  List<ServiceOrderModel> get ongoingOrders =>
      jobsForTab(WorkerJobTab.ongoing);
  List<ServiceOrderModel> get todayOrders => jobsForTab(WorkerJobTab.today);
  List<ServiceOrderModel> get futureOrders =>
      jobsForTab(WorkerJobTab.scheduled);

  int get completedMonthCount => jobsForTab(WorkerJobTab.completed).length;

  int get diagnosisOnlyCompletedCount => jobsForTab(WorkerJobTab.completed)
      .where(
        (o) =>
            o.diagnosis != null && o.proof == null && o.executionGrossTotal == 0,
      )
      .length;

  int get fullRepairCompletedCount =>
      math.max(0, completedMonthCount - diagnosisOnlyCompletedCount);

  int get pendingBadgeCount =>
      jobsForTab(WorkerJobTab.incoming).length +
      reworksForTab(WorkerJobTab.incoming).length;

  ServiceOrderModel? get heroActiveJob =>
      ongoingOrders.firstOrNull ??
      todayOrders.firstOrNull ??
      jobsForTab(WorkerJobTab.incoming).firstOrNull;

  String get workshopScheduleLabel => _isAvailable
      ? 'Sen–Sab, 08:30–17:00 WIB (Aktif)'
      : 'Sen–Sab · Sedang Jeda Tugas';

  double get workerRatingScore => 4.9;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    _safeNotify();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(
      _ownsLocationHelper
          ? _locationHelper.dispose()
          : _locationHelper.stopTracking(),
    );
    super.dispose();
  }

  List<ServiceOrderModel> jobsForTab(WorkerJobTab tab) =>
      UnmodifiableListView(_orders.where((o) => _matchesTab(o, tab)));

  List<WorkerWarrantyReworkModel> reworksForTab(WorkerJobTab tab) {
    return UnmodifiableListView(
      _reworks.where((r) => switch (r.status) {
        WorkerReworkStatus.assigned => tab == WorkerJobTab.incoming,
        WorkerReworkStatus.accepted =>
          r.isScheduledToday
              ? tab == WorkerJobTab.today
              : tab == WorkerJobTab.scheduled,
        WorkerReworkStatus.otw ||
        WorkerReworkStatus.inProgress => tab == WorkerJobTab.ongoing,
        WorkerReworkStatus.done => tab == WorkerJobTab.completed,
      }),
    );
  }

  List<ServiceOrderModel> filteredSchedule(
    WorkerScheduleFilter filter, {
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    final scoped = _orders.where((o) => switch (filter) {
      WorkerScheduleFilter.all => true,
      WorkerScheduleFilter.ongoing => _matchesTab(o, WorkerJobTab.ongoing),
      WorkerScheduleFilter.today => _matchesTab(o, WorkerJobTab.today),
      WorkerScheduleFilter.future => _matchesTab(o, WorkerJobTab.scheduled),
      WorkerScheduleFilter.completed => _matchesTab(o, WorkerJobTab.completed),
    });
    if (q.isEmpty) return UnmodifiableListView(scoped.toList());
    return UnmodifiableListView(
      scoped
          .where(
            (o) =>
                o.id.toLowerCase().contains(q) ||
                o.orderNumber.toLowerCase().contains(q) ||
                o.serviceTitle.toLowerCase().contains(q) ||
                (o.customerName?.toLowerCase().contains(q) ?? false) ||
                o.cityLabel.toLowerCase().contains(q) ||
                o.addressStreet.toLowerCase().contains(q) ||
                o.brand.toLowerCase().contains(q),
          )
          .toList(),
    );
  }

  ServiceOrderModel? findJobById(String jobId) {
    final normalized = jobId.trim();
    for (final order in _orders) {
      if (_matchesJobIdentifier(order, normalized)) return order;
    }
    return null;
  }

  WorkerWarrantyReworkModel? findReworkById(String reworkId) {
    final normalized = reworkId.trim();
    for (final rework in _reworks) {
      if (rework.id == normalized ||
          rework.caseNumber == normalized ||
          rework.caseNumber.replaceFirst('#', '') == normalized) {
        return rework;
      }
    }
    return null;
  }

  static const String readinessPrefKey = 'servio_worker_readiness';

  Future<void> loadReadinessPreference() async {
    if (_isRemoteEnabled && _hasSyncedRemote) return;
    final epoch = _resetEpoch;
    final prefs = await SharedPreferences.getInstance();
    if (_disposed || epoch != _resetEpoch) return;
    if (_isRemoteEnabled && _hasSyncedRemote) return;
    final saved = prefs.getBool(readinessPrefKey);
    if (saved == null || saved == _isOnline) return;
    _isOnline = saved;
    _isAvailable = saved;
    _safeNotify();
  }

  void toggleReadiness() => _isRemoteEnabled
      ? unawaited(toggleAvailabilityAsync())
      : _setReadiness(!_isOnline);

  void toggleAvailability() => _isRemoteEnabled
      ? unawaited(toggleAvailabilityAsync())
      : _setReadiness(!_isAvailable);

  void _setReadiness(bool next) {
    _isOnline = next;
    _isAvailable = next;
    _safeNotify();
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool(readinessPrefKey, next),
    );
  }

  /// Syncs remote tasks, warranty jobs, availability, check-ins & GPS telemetry.
  Future<void> syncRemote() async {
    if (!_isRemoteEnabled) {
      await refreshJobs();
      return;
    }
    final epoch = _resetEpoch;
    if (!_hasSyncedRemote) {
      _orders = <ServiceOrderModel>[];
      _reworks = <WorkerWarrantyReworkModel>[];
      _gpsTelemetry = _idleGpsTelemetry(providerOrganizationName);
      unawaited(_locationHelper.stopTracking());
    }
    _isSyncing = true;
    _actionErrorMessage = null;
    _safeNotify();

    try {
      final snapshot = await WorkerPortalRemoteSync.fetchSnapshot(
        orderJasaApi: _orderJasaApi,
        workerIdentityApi: _workerIdentityApi,
        sharedWithOrgName: providerOrganizationName ?? 'Mitra Penyedia Jasa',
      );
      if (_disposed || epoch != _resetEpoch) return;

      if (snapshot.orders != null) {
        _orders = List<ServiceOrderModel>.of(snapshot.orders!);
      }
      if (snapshot.reworks != null) {
        _reworks = List<WorkerWarrantyReworkModel>.of(snapshot.reworks!);
      }
      if (snapshot.availability != null) {
        _availabilitySnapshot = snapshot.availability;
        _isAvailable = snapshot.availability!.isAvailable;
        _isOnline = snapshot.availability!.isAvailable;
      }
      if (snapshot.checkInOverview != null) {
        _checkInOverview = snapshot.checkInOverview;
        final today = snapshot.checkInOverview!.todayCheckIn;
        _operationalAlert = today != null
            ? _operationalAlert.copyWith(
                lastCheckInLabel: WorkerPortalRemoteSync.formatCheckInLabel(
                  today,
                ),
              )
            : _operationalAlert.copyWith(clearCheckIn: true);
      }
      if (snapshot.gpsTelemetry != null) {
        _gpsTelemetry = snapshot.gpsTelemetry!;
      }

      _hasSyncedRemote = true;
      _actionErrorMessage = snapshot.errorMessage;
      _lastSyncedAt = DateTime.now();
      _lastSyncLabel =
          '${WorkerPortalRemoteSync.formatWibTime(_lastSyncedAt)} WIB';
      _syncPeriodicTrackingState();
    } finally {
      if (!_disposed && epoch == _resetEpoch) {
        _isSyncing = false;
        _safeNotify();
      }
    }
  }

  /// Toggles worker readiness via `PATCH /worker/availability` (reverting on error).
  Future<bool> toggleAvailabilityAsync() async {
    if (!_isRemoteEnabled || _workerIdentityApi == null) {
      _setReadiness(!_isAvailable);
      return true;
    }
    final epoch = _resetEpoch;
    final prev = _isAvailable;
    _isAvailable = !prev;
    _isOnline = !prev;
    _actionErrorMessage = null;
    _safeNotify();
    try {
      final snap = await _workerIdentityApi.updateAvailability(
        isAvailable: !prev,
      );
      if (_disposed || epoch != _resetEpoch) return false;
      _availabilitySnapshot = snap;
      _isAvailable = snap.isAvailable;
      _isOnline = snap.isAvailable;
      _safeNotify();
      return true;
    } catch (err) {
      if (_disposed || epoch != _resetEpoch) return false;
      _isAvailable = prev;
      _isOnline = prev;
      _actionErrorMessage = WorkerPortalRemoteSync.readableError(
        err,
        fallback: 'Gagal memperbarui status kesiapan.',
      );
      _safeNotify();
      return false;
    }
  }

  /// Submits daily GPS-backed check-in (`POST /worker/check-in`) or local fallback when offline.
  Future<({bool success, String message, WorkerCheckInRecord? record})>
  submitDailyCheckIn({String? locationLabel, String? notes}) async {
    if (!_isRemoteEnabled || _workerIdentityApi == null) {
      checkIn(locationLabel: locationLabel ?? 'Kemang, Jakarta Selatan');
      return (success: true, message: 'Check-in shift tercatat.', record: null);
    }
    final epoch = _resetEpoch;
    final res = await _runSubmitting(
      fallbackError: 'Gagal melakukan check-in shift.',
      action: (_) => WorkerPortalRemoteSync.submitRemoteCheckIn(
        locationHelper: _locationHelper,
        workerIdentityApi: _workerIdentityApi,
        previousOverview: _checkInOverview,
        locationLabel: locationLabel,
        notes: notes,
      ),
    );
    if (_disposed || epoch != _resetEpoch) {
      return (success: false, message: 'Sesi telah direset.', record: null);
    }
    if (res == null) {
      return (
        success: false,
        message: _actionErrorMessage ?? 'Gagal melakukan check-in shift.',
        record: null,
      );
    }
    if (!res.success) {
      _actionErrorMessage = res.message;
      _safeNotify();
      return (success: false, message: res.message, record: null);
    }
    _checkInOverview = res.overview;
    if (res.checkInLabel != null) {
      _operationalAlert = _operationalAlert.copyWith(
        lastCheckInLabel: res.checkInLabel,
      );
    }
    _safeNotify();
    return (success: true, message: res.message, record: res.record);
  }

  /// Loads monthly check-in recap via `GET /worker/check-ins`.
  Future<void> loadCheckInRecap({int? month, int? year}) async {
    if (!_isRemoteEnabled || _workerIdentityApi == null) return;
    final epoch = _resetEpoch;
    _isSyncing = true;
    _actionErrorMessage = null;
    _safeNotify();
    try {
      final overview = await _workerIdentityApi.fetchCheckIns(
        month: month,
        year: year,
      );
      if (_disposed || epoch != _resetEpoch) return;
      _checkInOverview = overview;
      if (overview.todayCheckIn != null) {
        _operationalAlert = _operationalAlert.copyWith(
          lastCheckInLabel: WorkerPortalRemoteSync.formatCheckInLabel(
            overview.todayCheckIn!,
          ),
        );
      }
    } catch (err) {
      if (_disposed || epoch != _resetEpoch) return;
      _actionErrorMessage = WorkerPortalRemoteSync.readableError(
        err,
        fallback: 'Gagal memuat rekap absensi check-in.',
      );
    } finally {
      if (!_disposed && epoch == _resetEpoch) {
        _isSyncing = false;
        _safeNotify();
      }
    }
  }

  /// Toggles GPS tracking via `POST /worker/location` in live mode or locally offline.
  Future<bool> toggleGpsTrackingAsync() async {
    if (!_isRemoteEnabled || _workerIdentityApi == null) {
      _toggleLocalGps();
      return true;
    }
    final epoch = _resetEpoch;
    _actionErrorMessage = null;
    try {
      final res = await WorkerPortalRemoteSync.toggleRemoteGps(
        targetActive: !_gpsTelemetry.isActive,
        isOtwActive: _activeTrackingOrder() != null,
        locationHelper: _locationHelper,
        workerIdentityApi: _workerIdentityApi,
        sharedWithOrgName: providerOrganizationName ?? 'Mitra Penyedia Jasa',
      );
      if (_disposed || epoch != _resetEpoch) return false;
      if (res.telemetry == null) {
        _actionErrorMessage = res.errorMessage ?? 'Lokasi GPS tidak tersedia.';
        _safeNotify();
        return false;
      }
      _gpsTelemetry = res.telemetry!;
      if (_gpsTelemetry.isActive) _syncPeriodicTrackingState();
      _safeNotify();
      return true;
    } catch (err) {
      if (_disposed || epoch != _resetEpoch) return false;
      _actionErrorMessage = WorkerPortalRemoteSync.readableError(
        err,
        fallback: 'Gagal memperbarui status GPS.',
      );
      _safeNotify();
      return false;
    }
  }

  /// Uploads worker evidence photo via `:8007/worker/media` or returns [fileName] offline.
  Future<String?> uploadMedia({
    List<int>? fileBytes,
    String? filePath,
    required String fileName,
    String? purpose,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) return fileName;
    return _runSubmitting(
      fallbackError: 'Gagal mengunggah foto bukti.',
      action: (_) => _orderJasaApi.uploadWorkerMedia(
        fileBytes: fileBytes,
        filePath: filePath,
        fileName: fileName,
        purpose: purpose,
      ),
    );
  }

  Future<void> refreshJobs() async {
    _orders = List<ServiceOrderModel>.of(_orders);
    _reworks = List<WorkerWarrantyReworkModel>.of(_reworks);
    _lastSyncedAt = DateTime.now();
    _lastSyncLabel =
        '${WorkerPortalRemoteSync.formatWibTime(_lastSyncedAt)} WIB';
    _safeNotify();
  }

  void checkIn({String locationLabel = 'Kemang, Jakarta Selatan'}) {
    _operationalAlert = _operationalAlert.copyWith(
      lastCheckInLabel:
          'Check-in ${WorkerPortalRemoteSync.formatWibTime(DateTime.now())} WIB · $locationLabel',
    );
    _safeNotify();
  }

  void toggleGpsTracking() => _isRemoteEnabled
      ? unawaited(toggleGpsTrackingAsync())
      : _toggleLocalGps();

  void _toggleLocalGps() {
    final next = !_gpsTelemetry.isActive;
    _gpsTelemetry = _gpsTelemetry.copyWith(
      isActive: next,
      lastUpdatedLabel: next ? 'Baru saja (Sinkron)' : 'Dihentikan manual',
      statusCode: next ? 'TRACKING_ACTIVE' : 'TRACKING_OFF',
    );
    _safeNotify();
  }

  void setGpsTrackingStatus(String statusCode) {
    final normalized = statusCode.trim().toUpperCase();
    _gpsTelemetry = _gpsTelemetry.copyWith(
      isActive: normalized == 'TRACKING_ACTIVE',
      lastUpdatedLabel: 'Baru saja',
      statusCode: normalized,
    );
    _safeNotify();
  }

  void updateAvatar(String label) {
    _avatarLabel = label;
    _safeNotify();
  }

  void removeAvatar() {
    _avatarLabel = null;
    _safeNotify();
  }

  void resetForLogout() {
    _resetEpoch++;
    unawaited(_locationHelper.stopTracking());
    _isOnline = true;
    _isAvailable = true;
    _isSyncing = false;
    _isSubmitting = false;
    _hasSyncedRemote = false;
    _avatarLabel = null;
    _actionErrorMessage = null;
    _checkInOverview = null;
    _availabilitySnapshot = null;
    final hasRemoteWiring = _orderJasaApi != null || _workerIdentityApi != null;
    _orders = hasRemoteWiring
        ? <ServiceOrderModel>[]
        : List<ServiceOrderModel>.of(
            MockWorkerPortal.createInitialWorkerOrders(),
          );
    _reworks = hasRemoteWiring
        ? <WorkerWarrantyReworkModel>[]
        : List<WorkerWarrantyReworkModel>.of(
            MockWorkerPortal.createInitialReworkJobs(),
          );
    _gpsTelemetry = hasRemoteWiring
        ? _idleGpsTelemetry(_organizationNameProvider?.call())
        : _defaultOfflineTelemetry;
    _readyConfirmedJobIds.clear();
    _legacySopStepsByJob.clear();
    _fieldIssuesByJob.clear();
    _legacyDecisionsByJob.clear();
    _lastSyncedAt = DateTime.now();
    _lastSyncLabel = 'Baru saja';
    _operationalAlert = const WorkerOperationalAlertState();
    _safeNotify();
  }

  Future<T?> _runSubmitting<T>({
    required String fallbackError,
    required Future<T> Function(bool Function() isStale) action,
  }) async {
    final epoch = _resetEpoch;
    bool isStale() => _disposed || epoch != _resetEpoch;

    _isSubmitting = true;
    _actionErrorMessage = null;
    _safeNotify();
    try {
      final result = await action(isStale);
      if (isStale()) return null;
      return result;
    } catch (err) {
      if (isStale()) return null;
      _actionErrorMessage = WorkerPortalRemoteSync.readableError(
        err,
        fallback: fallbackError,
      );
      return null;
    } finally {
      if (!isStale()) {
        _isSubmitting = false;
        _safeNotify();
      }
    }
  }

  Future<ServiceOrderModel?> _runOrderMutation(
    String jobId, {
    required String fallbackError,
    required Future<void> Function(
      String assignmentId,
      String orderId,
      bool Function() isStale,
    )
    action,
  }) {
    final assignmentId = _resolveAssignmentId(jobId);
    final orderId = _resolveOrderId(jobId);
    return _runSubmitting<ServiceOrderModel?>(
      fallbackError: fallbackError,
      action: (isStale) async {
        await action(assignmentId, orderId, isStale);
        if (isStale()) return null;
        final refreshed = await WorkerPortalRemoteSync.refreshOrderAfterMutation(
          orderJasaApi: _orderJasaApi!,
          assignmentId: assignmentId,
        );
        if (isStale()) return null;
        if (refreshed.fullList != null) {
          _orders = List<ServiceOrderModel>.of(refreshed.fullList!);
          return findJobById(orderId) ?? findJobById(assignmentId);
        }
        if (refreshed.order != null) {
          _upsertOrder(refreshed.order!);
          return refreshed.order!;
        }
        final found = findJobById(jobId);
        if (found == null) throw StateError('Order $jobId tidak ditemukan');
        return found;
      },
    );
  }

  void _upsertOrder(ServiceOrderModel order) {
    final idx = _orders.indexWhere(
      (o) =>
          o.id == order.id ||
          (order.assignmentId != null && o.assignmentId == order.assignmentId),
    );
    if (idx >= 0) {
      _orders[idx] = order;
    } else {
      _orders.insert(0, order);
    }
  }

  ServiceOrderModel? _activeTrackingOrder() {
    for (final o in _orders) {
      if (o.subStatus == ServiceOrderSubStatus.workerOtw ||
          o.subStatus == ServiceOrderSubStatus.workerArrived) {
        return o;
      }
    }
    return null;
  }

  void _syncPeriodicTrackingState() {
    final active = _activeTrackingOrder();
    if (active != null && _gpsTelemetry.isActive) {
      _startPeriodicTrackingFor(active);
    } else {
      unawaited(_locationHelper.stopTracking());
    }
  }

  void _startPeriodicTrackingFor(ServiceOrderModel active) {
    final epoch = _resetEpoch;
    _locationHelper.startPeriodicTracking(
      isOtwActiveProvider: () =>
          _activeTrackingOrder()?.subStatus == ServiceOrderSubStatus.workerOtw,
      activeTaskAssignmentIdProvider: () =>
          _activeTrackingOrder()?.assignmentId ?? _activeTrackingOrder()?.id,
      destinationLatProvider: () => _activeTrackingOrder()?.destinationLat,
      destinationLngProvider: () => _activeTrackingOrder()?.destinationLng,
      sharedWithOrgName: providerOrganizationName ?? 'Mitra Penyedia Jasa',
      onTelemetryUpdated: (state) {
        if (_disposed || epoch != _resetEpoch) return;
        _gpsTelemetry = state;
        _safeNotify();
      },
    );
  }

  String _resolveAssignmentId(String jobId) {
    final order = findJobById(jobId);
    final asg = order?.assignmentId?.trim();
    return (asg != null && asg.isNotEmpty) ? asg : (order?.id ?? jobId.trim());
  }

  String _resolveOrderId(String jobId) => findJobById(jobId)?.id ?? jobId.trim();

  bool _matchesTab(ServiceOrderModel order, WorkerJobTab tab) =>
      WorkerOrderTransitions.resolveJobTab(order) == tab;

  bool _matchesJobIdentifier(ServiceOrderModel o, String normalized) =>
      o.id == normalized ||
      o.orderNumber == normalized ||
      o.orderNumber.replaceFirst('#', '') == normalized ||
      (o.assignmentId != null && o.assignmentId == normalized);

  ServiceOrderModel? _mutateOrder(
    String jobId,
    ServiceOrderModel? Function(ServiceOrderModel current) transform,
  ) {
    final normalized = jobId.trim();
    final idx = _orders.indexWhere((o) => _matchesJobIdentifier(o, normalized));
    if (idx < 0) return null;
    final updated = transform(_orders[idx]);
    if (updated == null) return null;
    _orders[idx] = updated;
    _safeNotify();
    return updated;
  }
}
