import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/notification_models.dart';
import 'notification_json_mappers.dart';

/// Typed result of fetching the `:8010` notification feed.
class NotificationFeedResult {
  const NotificationFeedResult({
    required this.items,
    required this.rawItems,
    required this.unreadCount,
  });

  final List<CustomerNotificationItem> items;
  final List<Map<String, dynamic>> rawItems;
  final int unreadCount;
}

/// Client for SERVIO Notification Service (`:8010`).
class NotificationsApiService {
  NotificationsApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = (baseUrl ?? ApiConfig.notificationBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Lists notifications via `GET /notifications`.
  Future<NotificationFeedResult> fetchNotifications({
    String? category,
    bool unreadOnly = false,
    int perPage = 30,
  }) async {
    final query = <String, String>{
      'per_page': '$perPage',
      if (category != null && category.trim().isNotEmpty)
        'category': category.trim().toUpperCase(),
      if (unreadOnly) 'unread_only': 'true',
    };

    final response = await _client.get(
      '$_baseUrl/notifications',
      queryParameters: query,
    );

    final rawData = response['data'];
    final List<Map<String, dynamic>> rawItems;
    int? parsedUnreadCount;

    if (rawData is List) {
      rawItems = asNotificationList(rawData);
    } else if (rawData is Map) {
      final dataMap = asNotificationMap(rawData);
      rawItems = asNotificationList(dataMap['items'] ?? dataMap['data']);
      if (dataMap.containsKey('unread_count') &&
          dataMap['unread_count'] != null) {
        parsedUnreadCount = asNotificationInt(dataMap['unread_count']);
      }
    } else {
      rawItems = asNotificationList(response['items']);
    }

    final items = rawItems
        .map(NotificationJsonMappers.toCustomerNotification)
        .toList(growable: false);
    final unreadCount =
        parsedUnreadCount ?? items.where((item) => !item.isRead).length;

    return NotificationFeedResult(
      items: items,
      rawItems: rawItems,
      unreadCount: unreadCount,
    );
  }

  /// Fetches unread notification count via `GET /notifications/unread-count`.
  Future<int> fetchUnreadCount() async {
    final response = await _client.get('$_baseUrl/notifications/unread-count');
    final data = asNotificationMap(response['data']);
    return asNotificationInt(data['unread_count']);
  }

  /// Marks a single notification as read via `POST /notifications/{id}/read`.
  Future<int?> markAsRead(String id) async {
    final response = await _client.post(
      '$_baseUrl/notifications/${Uri.encodeComponent(id)}/read',
    );
    final data = asNotificationMap(response['data']);
    if (data.containsKey('unread_count') && data['unread_count'] != null) {
      return asNotificationInt(data['unread_count']);
    }
    return null;
  }

  /// Marks all notifications (or all in [category]) as read via `POST /notifications/read-all`.
  Future<int?> markAllAsRead({String? category}) async {
    final trimmedCategory = category?.trim();
    final response = await _client.post(
      '$_baseUrl/notifications/read-all',
      body: (trimmedCategory != null && trimmedCategory.isNotEmpty)
          ? <String, dynamic>{'category': trimmedCategory.toUpperCase()}
          : null,
    );
    final data = asNotificationMap(response['data']);
    if (data.containsKey('unread_count') && data['unread_count'] != null) {
      return asNotificationInt(data['unread_count']);
    }
    return null;
  }
}
