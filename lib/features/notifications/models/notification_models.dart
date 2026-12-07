/// Notification filter tabs for `CustomerNotificationsScreen` (`CUST-22`).
enum NotificationCategory {
  orderUpdate,
  warrantySpay,
  maintenancePromo;

  String get labelId => switch (this) {
    orderUpdate => 'Update Pesanan',
    warrantySpay => 'Garansi & S-Pay',
    maintenancePromo => 'Perawatan & Promo',
  };

  /// Maps `:8010` backend categories (`ORDER|PAYMENT|WARRANTY|CHAT|SYSTEM`) to UI tabs.
  static NotificationCategory fromBackendCategory(String? rawCategory) {
    return switch ((rawCategory ?? '').trim().toUpperCase()) {
      'ORDER' || 'CHAT' => NotificationCategory.orderUpdate,
      'PAYMENT' || 'WARRANTY' => NotificationCategory.warrantySpay,
      'SYSTEM' => NotificationCategory.maintenancePromo,
      _ => NotificationCategory.orderUpdate,
    };
  }
}

/// Customer notification entry with target deep-link route (`CUST-22`).
class CustomerNotificationItem {
  const CustomerNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.timestampLabel,
    required this.targetRoute,
    this.isRead = false,
    this.badgeLabel,
    this.backendCategory,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String summary;
  final String timestampLabel;
  final String targetRoute;
  final bool isRead;
  final String? badgeLabel;
  final String? backendCategory;

  CustomerNotificationItem copyWith({
    bool? isRead,
    String? backendCategory,
  }) {
    return CustomerNotificationItem(
      id: id,
      category: category,
      title: title,
      summary: summary,
      timestampLabel: timestampLabel,
      targetRoute: targetRoute,
      isRead: isRead ?? this.isRead,
      badgeLabel: badgeLabel,
      backendCategory: backendCategory ?? this.backendCategory,
    );
  }
}
