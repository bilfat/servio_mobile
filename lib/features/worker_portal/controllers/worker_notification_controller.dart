import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';

/// State manager for Worker Notifications (`WORK-06`).
class WorkerNotificationController extends ChangeNotifier {
  WorkerNotificationController()
    : _items = List<WorkerNotificationItem>.of(
        MockWorkerPortal.createInitialNotifications(),
      );

  List<WorkerNotificationItem> _items;

  List<WorkerNotificationItem> get notifications => UnmodifiableListView(_items);

  int get unreadCount => _items.where((n) => !n.isRead).length;

  List<WorkerNotificationItem> filteredBy(WorkerNotificationCategory? category) {
    if (category == null) return notifications;
    return UnmodifiableListView(
      _items.where((n) => n.category == category).toList(),
    );
  }

  void markAsRead(String id) {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx < 0 || _items[idx].isRead) return;
    _items[idx] = _items[idx].copyWith(isRead: true);
    notifyListeners();
  }

  void markAllRead() {
    var changed = false;
    for (var i = 0; i < _items.length; i++) {
      if (!_items[i].isRead) {
        _items[i] = _items[i].copyWith(isRead: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void resetForLogout() {
    _items = List<WorkerNotificationItem>.of(
      MockWorkerPortal.createInitialNotifications(),
    );
    notifyListeners();
  }
}

