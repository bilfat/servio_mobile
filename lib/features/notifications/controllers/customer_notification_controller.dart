import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_notifications.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';

/// Deterministic state manager for Customer notifications (`CUST-22`).
class CustomerNotificationController extends ChangeNotifier {
  CustomerNotificationController()
    : _notifications = List<CustomerNotificationItem>.of(
        MockNotifications.createInitialNotifications(),
      );

  List<CustomerNotificationItem> _notifications;

  List<CustomerNotificationItem> get notifications =>
      UnmodifiableListView(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  /// Filters notifications by [category], or returns all when `null`.
  List<CustomerNotificationItem> filteredBy(NotificationCategory? category) {
    if (category == null) return notifications;
    return UnmodifiableListView(
      _notifications.where((n) => n.category == category).toList(),
    );
  }

  /// Marks a single notification [notificationId] as read.
  void markAsRead(String notificationId) {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx < 0 || _notifications[idx].isRead) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();
  }

  /// Marks all customer notifications as read.
  void markAllRead() {
    var changed = false;
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].isRead) {
        _notifications[i] = _notifications[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  /// Restores seeded notifications on customer logout.
  void resetForLogout() {
    _notifications = List<CustomerNotificationItem>.of(
      MockNotifications.createInitialNotifications(),
    );
    notifyListeners();
  }
}
