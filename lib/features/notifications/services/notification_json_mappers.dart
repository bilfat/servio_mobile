import '../../worker_portal/models/worker_portal_enums.dart';
import '../../worker_portal/models/worker_portal_models.dart';
import '../models/notification_models.dart';

/// Safely coerces dynamic JSON into a `Map<String, dynamic>`.
Map<String, dynamic> asNotificationMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

/// Safely coerces dynamic JSON into a list of `Map<String, dynamic>` rows.
List<Map<String, dynamic>> asNotificationList(dynamic raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList(growable: false);
}

/// Safely parses an integer count from dynamic JSON.
int asNotificationInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

/// JSON mappers and formatting helpers for `:8010` `notification-service`.
class NotificationJsonMappers {
  const NotificationJsonMappers._();

  static final RegExp _workerJobRoutePattern = RegExp(
    r'^/worker/jobs/([^/?#]+)',
    caseSensitive: false,
  );
  static final RegExp _trackingServiceRoutePattern = RegExp(
    r'^/tracking/service/([^/?#]+)',
    caseSensitive: false,
  );
  static final RegExp _orderRoutePattern = RegExp(
    r'^/orders/(?:products/)?([^/?#]+)',
    caseSensitive: false,
  );

  /// Maps `:8010` backend `category` to customer [NotificationCategory].
  static NotificationCategory toCustomerCategory(String? backendCategory) {
    return NotificationCategory.fromBackendCategory(backendCategory);
  }

  /// Maps `:8010` backend payload into [WorkerNotificationCategory].
  static WorkerNotificationCategory toWorkerCategory(
    Map<String, dynamic> json,
  ) {
    final category = (json['category'] ?? '').toString().trim().toUpperCase();
    final eventType = (json['event_type'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final title = (json['title'] ?? '').toString().trim().toLowerCase();
    final combined = '$eventType $title';

    if (eventType.startsWith('visit.delayed') ||
        eventType.startsWith('followup.proposed') ||
        eventType.startsWith('worker.availability') ||
        eventType.startsWith('worker.checkin')) {
      return WorkerNotificationCategory.assignment;
    }
    if (category == 'WARRANTY' ||
        combined.contains('warranty') ||
        combined.contains('garansi') ||
        combined.contains('rework')) {
      return WorkerNotificationCategory.warrantyRework;
    }
    if (category == 'PAYMENT' ||
        combined.contains('bayar') ||
        combined.contains('setuju') ||
        combined.contains('consent') ||
        combined.contains('payment') ||
        combined.contains('paid') ||
        combined.contains('refund')) {
      return WorkerNotificationCategory.approvalPayment;
    }
    return WorkerNotificationCategory.assignment;
  }

  /// Extracts `targetJobId` for [WorkerNotificationItem] from `metadata` or `target_route`.
  static String extractTargetJobId(Map<String, dynamic> json) {
    final metadata = asNotificationMap(json['metadata']);
    final metaJobId = metadata['job_id']?.toString().trim() ?? '';
    if (metaJobId.isNotEmpty) return metaJobId;

    final metaAssignmentId =
        metadata['assignment_id']?.toString().trim() ?? '';
    if (metaAssignmentId.isNotEmpty) return metaAssignmentId;

    final metaOrderId = metadata['order_id']?.toString().trim() ?? '';
    if (metaOrderId.isNotEmpty) return metaOrderId;

    final route = (json['target_route'] ?? '').toString().trim();
    if (route.isEmpty) return '';

    final workerMatch = _workerJobRoutePattern.firstMatch(route);
    if (workerMatch != null) {
      return workerMatch.group(1)?.trim() ?? '';
    }
    final trackingMatch = _trackingServiceRoutePattern.firstMatch(route);
    if (trackingMatch != null) {
      return trackingMatch.group(1)?.trim() ?? '';
    }
    final orderMatch = _orderRoutePattern.firstMatch(route);
    if (orderMatch != null) {
      return orderMatch.group(1)?.trim() ?? '';
    }
    return '';
  }

  /// Formats ISO-8601 [rawIso] into Indonesian relative time labels.
  static String formatRelativeTime(
    dynamic rawIso, {
    String? fallbackLabel,
    DateTime? now,
  }) {
    final raw = rawIso?.toString().trim() ?? '';
    if (raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        final current = (now ?? DateTime.now()).toUtc();
        final target = parsed.toUtc();
        final diff = current.difference(target);
        if (diff.inSeconds < 60) {
          return 'Baru saja';
        }
        if (diff.inMinutes < 60) {
          return '${diff.inMinutes} menit lalu';
        }
        if (diff.inHours < 24) {
          return '${diff.inHours} jam lalu';
        }
        if (diff.inDays == 1) {
          return 'Kemarin';
        }
        return '${diff.inDays} hari lalu';
      }
    }

    final trimmedFallback = fallbackLabel?.trim() ?? '';
    return trimmedFallback.isNotEmpty ? trimmedFallback : 'Baru saja';
  }

  /// Resolves a safe deep-link `targetRoute`, inferring a fallback from `category`.
  static String resolveTargetRoute(Map<String, dynamic> json) {
    final rawRoute = (json['target_route'] ?? '').toString().trim();
    final lowerRoute = rawRoute.toLowerCase();
    final jobId = extractTargetJobId(json);

    if (lowerRoute == 'follow_up' ||
        lowerRoute == 'follow-up' ||
        lowerRoute == '/follow_up' ||
        lowerRoute == '/follow-up' ||
        lowerRoute.contains('/follow_up') ||
        lowerRoute.contains('/follow-up')) {
      return jobId.isNotEmpty ? '/orders/$jobId' : '/orders';
    }

    if (rawRoute.isNotEmpty) {
      if (rawRoute.startsWith('/') && !rawRoute.startsWith('//')) {
        return rawRoute;
      }
      if (!rawRoute.contains('://') &&
          (lowerRoute.startsWith('tracking/service/') ||
              lowerRoute.startsWith('worker/jobs/') ||
              lowerRoute.startsWith('orders/'))) {
        return '/$rawRoute';
      }
    }

    final eventType = (json['event_type'] ?? '').toString().trim().toLowerCase();
    if (eventType.contains('followup') || eventType.contains('follow_up')) {
      return jobId.isNotEmpty ? '/orders/$jobId' : '/orders';
    }
    if (eventType.contains('visit.delayed') && jobId.isNotEmpty) {
      return '/tracking/service/$jobId';
    }

    final category = (json['category'] ?? '').toString().trim().toUpperCase();
    return switch (category) {
      'ORDER' => '/orders',
      'PAYMENT' => '/spay',
      'WARRANTY' => '/warranties',
      'CHAT' => '/chat',
      _ => '/notifications',
    };
  }

  /// Parses `is_read` boolean or falls back to non-empty `read_at`.
  static bool parseIsRead(Map<String, dynamic> json) {
    final rawIsRead = json['is_read'];
    if (rawIsRead is bool) return rawIsRead;
    if (rawIsRead is num) return rawIsRead != 0;
    if (rawIsRead is String) {
      final normalized = rawIsRead.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1') return true;
      if (normalized == 'false' || normalized == '0') return false;
    }
    final readAt = json['read_at']?.toString().trim() ?? '';
    return readAt.isNotEmpty;
  }

  /// Maps a `:8010` notification JSON object into [CustomerNotificationItem].
  static CustomerNotificationItem toCustomerNotification(
    Map<String, dynamic> json, {
    DateTime? now,
  }) {
    final rawCategory = (json['category'] ?? '').toString().trim().toUpperCase();
    final rawBadge = json['badge_label']?.toString().trim() ?? '';
    return CustomerNotificationItem(
      id: (json['id'] ?? '').toString(),
      category: toCustomerCategory(rawCategory),
      backendCategory: rawCategory.isNotEmpty ? rawCategory : null,
      title: (json['title'] ?? 'Notifikasi SERVIO').toString(),
      summary: (json['summary'] ?? '').toString(),
      timestampLabel: formatRelativeTime(
        json['created_at'],
        fallbackLabel: json['timestamp_label']?.toString(),
        now: now,
      ),
      targetRoute: resolveTargetRoute(json),
      isRead: parseIsRead(json),
      badgeLabel: rawBadge.isNotEmpty ? rawBadge : null,
    );
  }

  /// Maps a `:8010` notification JSON object into [WorkerNotificationItem].
  static WorkerNotificationItem toWorkerNotification(
    Map<String, dynamic> json, {
    DateTime? now,
  }) {
    final rawBadge = json['badge_label']?.toString().trim() ?? '';
    return WorkerNotificationItem(
      id: (json['id'] ?? '').toString(),
      category: toWorkerCategory(json),
      title: (json['title'] ?? 'Notifikasi Teknisi').toString(),
      summary: (json['summary'] ?? '').toString(),
      timestampLabel: formatRelativeTime(
        json['created_at'],
        fallbackLabel: json['timestamp_label']?.toString(),
        now: now,
      ),
      targetJobId: extractTargetJobId(json),
      badgeLabel: rawBadge.isNotEmpty ? rawBadge : null,
      isRead: parseIsRead(json),
    );
  }
}
