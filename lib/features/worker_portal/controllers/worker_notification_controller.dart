import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/notifications/services/notification_json_mappers.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';

/// State manager for Worker Notifications (`WORK-06`), supporting seeded mocks & `:8010` remote sync.
class WorkerNotificationController extends ChangeNotifier {
  WorkerNotificationController({
    NotificationsApiService? apiService,
    bool Function()? canUseRemote,
  }) : _apiService = apiService,
       _canUseRemote = canUseRemote,
       _items =
           (apiService != null && (canUseRemote?.call() == true))
           ? <WorkerNotificationItem>[]
           : List<WorkerNotificationItem>.of(
               MockWorkerPortal.createInitialNotifications(),
             );

  final NotificationsApiService? _apiService;
  final bool Function()? _canUseRemote;

  List<WorkerNotificationItem> _items;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasSyncedRemote = false;
  bool _disposed = false;

  bool get _isRemoteEnabled =>
      _apiService != null && (_canUseRemote?.call() == true);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasSyncedRemote => _hasSyncedRemote;

  List<WorkerNotificationItem> get notifications => UnmodifiableListView(_items);

  int get unreadCount => _items.where((n) => !n.isRead).length;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  List<WorkerNotificationItem> filteredBy(
    WorkerNotificationCategory? category,
  ) {
    if (category == null) return notifications;
    return UnmodifiableListView(
      _items.where((n) => n.category == category).toList(),
    );
  }

  /// Fetches worker notifications from `:8010` when remote sync is enabled.
  Future<void> syncRemote() async {
    if (!_isRemoteEnabled) return;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _apiService!.fetchNotifications();
      _items = result.rawItems
          .map(NotificationJsonMappers.toWorkerNotification)
          .toList();
      _hasSyncedRemote = true;
      _errorMessage = null;
    } catch (error) {
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal memuat notifikasi teknisi. Silakan coba lagi.',
      );
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Marks a single notification [id] as read optimistically and syncs remotely when live.
  void markAsRead(String id) {
    unawaited(markAsReadRemote(id));
  }

  /// Marks a single notification [id] as read and awaits `:8010` persistence when live.
  Future<void> markAsReadRemote(String id) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx < 0 || _items[idx].isRead) return;

    _items[idx] = _items[idx].copyWith(isRead: true);
    _safeNotify();

    if (!_isRemoteEnabled) return;

    try {
      await _apiService!.markAsRead(id);
      if (_errorMessage != null) {
        _errorMessage = null;
        _safeNotify();
      }
    } catch (error) {
      final revertIdx = _items.indexWhere((n) => n.id == id);
      if (revertIdx >= 0) {
        _items[revertIdx] = _items[revertIdx].copyWith(isRead: false);
      }
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal menandai notifikasi sudah dibaca.',
      );
      _safeNotify();
    }
  }

  /// Marks all worker notifications as read optimistically and syncs remotely when live.
  void markAllRead() {
    unawaited(markAllReadRemote());
  }

  /// Marks all worker notifications as read and awaits `:8010` persistence when live.
  Future<void> markAllReadRemote() async {
    final previouslyUnreadIds = <String>{};
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        previouslyUnreadIds.add(_items[i].id);
        _items[i] = _items[i].copyWith(isRead: true);
      }
    }
    if (previouslyUnreadIds.isEmpty) return;
    _safeNotify();

    if (!_isRemoteEnabled) return;

    try {
      await _apiService!.markAllAsRead();
      if (_errorMessage != null) {
        _errorMessage = null;
        _safeNotify();
      }
    } catch (error) {
      for (var i = 0; i < _items.length; i++) {
        if (previouslyUnreadIds.contains(_items[i].id)) {
          _items[i] = _items[i].copyWith(isRead: false);
        }
      }
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal menandai semua notifikasi sudah dibaca.',
      );
      _safeNotify();
    }
  }

  /// Restores seeded worker notifications and clears remote sync flags on logout.
  void resetForLogout() {
    _items = List<WorkerNotificationItem>.of(
      MockWorkerPortal.createInitialNotifications(),
    );
    _isLoading = false;
    _errorMessage = null;
    _hasSyncedRemote = false;
    _safeNotify();
  }

  String _readableError(Object error, {required String fallback}) {
    if (error is ApiException && error.message.trim().isNotEmpty) {
      return error.message.trim();
    }
    return fallback;
  }
}
