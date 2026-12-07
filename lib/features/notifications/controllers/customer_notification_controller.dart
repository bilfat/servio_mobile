import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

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
       _notifications = (apiService != null && (canUseRemote?.call() == true))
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
  int _resetEpoch = 0;
  int _syncSeq = 0;
  int _activeSyncs = 0;
  int _mutationSeq = 0;
  int _markAllSeq = 0;
  int _syncCompletedAfterSeq = 0;
  int _markAllSucceededAfterSeq = 0;
  int? _remoteUnreadCount;
  final Map<String, int> _optimisticReadSeqById = <String, int>{};

  bool get _isRemoteEnabled =>
      _apiService != null && (_canUseRemote?.call() == true);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasSyncedRemote => _hasSyncedRemote;

  List<CustomerNotificationItem> get notifications =>
      UnmodifiableListView(_notifications);

  int get unreadCount {
    final localCount = _notifications.where((n) => !n.isRead).length;
    if (_isRemoteEnabled && _hasSyncedRemote) {
      return _remoteUnreadCount ?? localCount;
    }
    return localCount;
  }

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
    final reqSeq = ++_syncSeq;
    final epoch = _resetEpoch;
    final syncStartMutationSeq = _mutationSeq;
    _activeSyncs++;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    try {
      final result = await _apiService!.fetchNotifications();
      if (_disposed || epoch != _resetEpoch || reqSeq != _syncSeq) {
        return;
      }

      var syncedItems = result.items;
      var syncedUnreadCount = result.unreadCount;

      if (_mutationSeq != syncStartMutationSeq) {
        final markedAllDuringFlight = _markAllSeq > syncStartMutationSeq;
        var extraOptimisticReads = 0;
        syncedItems = syncedItems
            .map((item) {
              if (item.isRead) return item;
              final readSeq = _optimisticReadSeqById[item.id] ?? 0;
              if (markedAllDuringFlight || readSeq > syncStartMutationSeq) {
                extraOptimisticReads++;
                return item.copyWith(isRead: true);
              }
              return item;
            })
            .toList(growable: false);

        if (markedAllDuringFlight) {
          syncedUnreadCount = 0;
        } else if (extraOptimisticReads > 0) {
          syncedUnreadCount = math.max(
            0,
            syncedUnreadCount - extraOptimisticReads,
          );
        }
      }

      _notifications = List<CustomerNotificationItem>.of(syncedItems);
      _remoteUnreadCount = syncedUnreadCount;
      _hasSyncedRemote = true;
      _syncCompletedAfterSeq = _mutationSeq;
      _errorMessage = null;
    } catch (error) {
      if (_disposed || epoch != _resetEpoch || reqSeq != _syncSeq) {
        return;
      }
      _errorMessage = _readableError(
        error,
        fallback: 'Gagal memuat notifikasi. Silakan coba lagi.',
      );
    } finally {
      if (!_disposed && epoch == _resetEpoch) {
        _activeSyncs = math.max(0, _activeSyncs - 1);
        _isLoading = _activeSyncs > 0;
        _safeNotify();
      }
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

    final opSeq = ++_mutationSeq;
    final opEpoch = _resetEpoch;
    _optimisticReadSeqById[notificationId] = opSeq;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);

    final hadRemoteCount = _remoteUnreadCount != null;
    if (_remoteUnreadCount != null && _remoteUnreadCount! > 0) {
      _remoteUnreadCount = _remoteUnreadCount! - 1;
    }
    _safeNotify();

    if (!_isRemoteEnabled) return;

    try {
      final serverUnread = await _apiService!.markAsRead(notificationId);
      if (_disposed || opEpoch != _resetEpoch) return;
      if (serverUnread != null && _mutationSeq == opSeq) {
        _remoteUnreadCount = serverUnread;
      }
      if (_errorMessage != null) {
        _errorMessage = null;
      }
      _safeNotify();
    } catch (error) {
      if (_disposed || opEpoch != _resetEpoch) return;
      final canRevert =
          _syncCompletedAfterSeq <= opSeq &&
          _markAllSucceededAfterSeq <= opSeq;
      if (canRevert) {
        final revertIdx = _notifications.indexWhere(
          (n) => n.id == notificationId,
        );
        if (revertIdx >= 0 && _notifications[revertIdx].isRead) {
          _notifications[revertIdx] = _notifications[revertIdx].copyWith(
            isRead: false,
          );
          if (hadRemoteCount &&
              _remoteUnreadCount != null &&
              _markAllSeq <= opSeq) {
            _remoteUnreadCount = _remoteUnreadCount! + 1;
          }
        }
        if (_optimisticReadSeqById[notificationId] == opSeq) {
          _optimisticReadSeqById.remove(notificationId);
        }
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
    final hasUnreadItems = _notifications.any((n) => !n.isRead);
    final hasRemoteUnread = (_remoteUnreadCount ?? 0) > 0;
    if (!hasUnreadItems && !hasRemoteUnread) return;

    final opSeq = ++_mutationSeq;
    _markAllSeq = opSeq;
    final opEpoch = _resetEpoch;
    final previousRemoteUnread = _remoteUnreadCount;

    final previouslyUnreadIds = <String>{};
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        final id = _notifications[i].id;
        previouslyUnreadIds.add(id);
        _optimisticReadSeqById[id] = opSeq;
        _notifications[i] = _notifications[i].copyWith(isRead: true);
      }
    }
    if (_remoteUnreadCount != null) {
      _remoteUnreadCount = 0;
    }
    _safeNotify();

    if (!_isRemoteEnabled) return;

    try {
      final serverUnread = await _apiService!.markAllAsRead();
      if (_disposed || opEpoch != _resetEpoch) return;
      _markAllSucceededAfterSeq = math.max(_markAllSucceededAfterSeq, opSeq);
      for (var i = 0; i < _notifications.length; i++) {
        if (!_notifications[i].isRead) {
          _notifications[i] = _notifications[i].copyWith(isRead: true);
        }
      }
      if (_mutationSeq == opSeq) {
        _remoteUnreadCount = serverUnread ?? 0;
      }
      if (_errorMessage != null) {
        _errorMessage = null;
      }
      _safeNotify();
    } catch (error) {
      if (_disposed || opEpoch != _resetEpoch) return;
      final canRevert = _syncCompletedAfterSeq <= opSeq;
      if (canRevert) {
        for (var i = 0; i < _notifications.length; i++) {
          final id = _notifications[i].id;
          if (previouslyUnreadIds.contains(id) &&
              (_optimisticReadSeqById[id] ?? 0) <= opSeq) {
            _notifications[i] = _notifications[i].copyWith(isRead: false);
            _optimisticReadSeqById.remove(id);
          }
        }
        if (previousRemoteUnread != null && _markAllSeq <= opSeq) {
          _remoteUnreadCount = previousRemoteUnread;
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
    _resetEpoch++;
    _syncSeq++;
    _activeSyncs = 0;
    _mutationSeq++;
    _markAllSeq = 0;
    _syncCompletedAfterSeq = 0;
    _markAllSucceededAfterSeq = 0;
    _remoteUnreadCount = null;
    _optimisticReadSeqById.clear();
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
