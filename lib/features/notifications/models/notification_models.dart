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
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String summary;
  final String timestampLabel;
  final String targetRoute;
  final bool isRead;
  final String? badgeLabel;

  CustomerNotificationItem copyWith({bool? isRead}) {
    return CustomerNotificationItem(
      id: id,
      category: category,
      title: title,
      summary: summary,
      timestampLabel: timestampLabel,
      targetRoute: targetRoute,
      isRead: isRead ?? this.isRead,
      badgeLabel: badgeLabel,
    );
  }
}
