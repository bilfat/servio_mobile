import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/data/mock/mock_notifications.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';
import 'package:servio_mobile/features/notifications/services/notifications_api_service.dart';

/// State manager for Customer notifications (`CUST-22`), supporting seeded mocks & `:8010` remote sync.
class CustomerNotificationController extends ChangeNotifier {
  CustomerNotificationController({
    NotificationsApiService? apiService,
    bool Function()? canUseRemote,
  }) : _apiService = apiService,
       _canUseRemote = canUseRemote,
       _notifications =
           (apiService != null && (canUseRemote?.call() == true))
           ? <CustomerNotificationItem>[]
           : List<CustomerNotificationItem>.of(
               MockNotifications.createInitialNotifications(),
             );

  final NotificationsApiService? _apiService;
  final bool Function()? _canUseRemote;

  List<CustomerNotificationItem> _notifications;
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasSyncedRemote = false;
  bool _disposed = false;

  bool get _isRemoteEnabled =>
      _apiService != null && (_canUseRemote?.call() == true);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasSyncedRemote => _hasSyncedRemote;

  List<CustomerNotificationItem> get notifications =>
      UnmodifiableListView(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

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

  /// Filters notifications by [category], or returns all when `null`.
  List<CustomerNotificationItem> filteredBy(NotificationCategory? category) {
    if (category == null) return notifications;
    return UnmodifiableListView(
      _notifications.where((n) => n.category == category).toList(),
    );
  }

  /// Fetches notifications from `:8010` when remote sync is enabled.
  Future<void> syncRemote() async {
    if (!_isRemoteEnabled) return;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _apiService!.fetchNotifications();
      _notifications = List<CustomerNotificationItem>.of(result.items);
      _hasSyncedRemote = true;
      _errorMessage = null;
    } catch (error) {
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal memuat notifikasi. Silakan coba lagi.',
      );
    } finally {
      _isLoading = false;
      _safeNotify();
    }
  }

  /// Marks a single notification [notificationId] as read optimistically and syncs remotely when live.
  void markAsRead(String notificationId) {
    unawaited(markAsReadRemote(notificationId));
  }

  /// Marks a single notification [notificationId] as read and awaits `:8010` persistence when live.
  Future<void> markAsReadRemote(String notificationId) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0 || _notifications[idx].isRead) return;

    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    _safeNotify();

    if (!_isRemoteEnabled) return;

    try {
      await _apiService!.markAsRead(notificationId);
      if (_errorMessage != null) {
        _errorMessage = null;
        _safeNotify();
      }
    } catch (error) {
      final revertIdx = _notifications.indexWhere((n) => n.id == notificationId);
      if (revertIdx >= 0) {
        _notifications[revertIdx] = _notifications[revertIdx].copyWith(
          isRead: false,
        );
      }
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal menandai notifikasi sudah dibaca.',
      );
      _safeNotify();
    }
  }

  /// Marks all customer notifications as read optimistically and syncs remotely when live.
  void markAllRead() {
    unawaited(markAllReadRemote());
  }

  /// Marks all customer notifications as read and awaits `:8010` persistence when live.
  Future<void> markAllReadRemote() async {
    final previouslyUnreadIds = <String>{};
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        previouslyUnreadIds.add(_notifications[i].id);
        _notifications[i] = _notifications[i].copyWith(isRead: true);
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
      for (var i = 0; i < _notifications.length; i++) {
        if (previouslyUnreadIds.contains(_notifications[i].id)) {
          _notifications[i] = _notifications[i].copyWith(isRead: false);
        }
      }
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal menandai semua notifikasi sudah dibaca.',
      );
      _safeNotify();
    }
  }

  /// Restores seeded notifications and clears remote sync flags on customer logout.
  void resetForLogout() {
    _notifications = List<CustomerNotificationItem>.of(
      MockNotifications.createInitialNotifications(),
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
