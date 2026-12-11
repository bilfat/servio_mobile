import '../../../core/network/api_config.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/chat_models.dart';

Map<String, dynamic> asChatMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asChatList(dynamic raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList(growable: false);
}

int asChatInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

String formatChatTimeLabel(dynamic rawIso) {
  final str = rawIso?.toString().trim() ?? '';
  if (str.isEmpty) return '';
  final dt = DateTime.tryParse(str);
  if (dt == null) return str;
  final local = dt.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

ChatPartnerRole parsePartnerRole(String? rawEntityType) {
  switch ((rawEntityType ?? '').trim().toLowerCase()) {
    case 'worker':
    case 'technician':
      return ChatPartnerRole.technician;
    case 'provider':
    case 'service_provider':
      return ChatPartnerRole.provider;
    case 'merchant':
      return ChatPartnerRole.merchant;
    case 'customer':
    default:
      return ChatPartnerRole.customer;
  }
}

ChatInboxFilter resolveInboxCategory(ChatPartnerRole role, String? msgType) {
  switch (role) {
    case ChatPartnerRole.technician:
      return ChatInboxFilter.order;
    case ChatPartnerRole.provider:
    case ChatPartnerRole.merchant:
      if (msgType == 'context_warranty') return ChatInboxFilter.warranty;
      if (msgType == 'context_order') return ChatInboxFilter.order;
      return ChatInboxFilter.catalog;
    case ChatPartnerRole.customer:
      return ChatInboxFilter.all;
  }
}

ChatDeliveryStatus parseDeliveryStatus(String? rawStatus) {
  switch ((rawStatus ?? '').trim().toLowerCase()) {
    case 'pending':
      return ChatDeliveryStatus.pending;
    case 'delivered':
      return ChatDeliveryStatus.delivered;
    case 'read':
      return ChatDeliveryStatus.read;
    case 'sent':
    default:
      return ChatDeliveryStatus.sent;
  }
}

String _resolveContextMediaBase(ChatContextType type) {
  switch (type) {
    case ChatContextType.catalogJasa:
      return ApiConfig.serviceBaseUrl;
    case ChatContextType.catalogBarang:
      return ApiConfig.productBaseUrl;
    case ChatContextType.orderBarang:
    case ChatContextType.orderJasa:
    case ChatContextType.warrantyBarang:
    case ChatContextType.warrantyJasa:
      return ApiConfig.chatBaseUrl;
  }
}

String? _parsePriceLabel(dynamic rawPriceLabel, dynamic rawNumericPrice) {
  final direct = rawPriceLabel?.toString().trim();
  if (direct != null && direct.isNotEmpty) return direct;
  if (rawNumericPrice is num && rawNumericPrice > 0) {
    return CurrencyFormatter.formatIdr(rawNumericPrice.round());
  }
  if (rawNumericPrice is String) {
    final parsed = num.tryParse(rawNumericPrice.trim());
    if (parsed != null && parsed > 0) {
      return CurrencyFormatter.formatIdr(parsed.round());
    }
  }
  return null;
}

ChatContextPayload? mapContextMetadata(dynamic rawMeta) {
  final meta = asChatMap(rawMeta);
  if (meta.isEmpty) return null;
  final rawType = (meta['sub_type'] ?? meta['type'])?.toString();
  final type = ChatContextType.fromCode(rawType);
  final targetId =
      (meta['target_id'] ??
              meta['catalog_id'] ??
              meta['order_id'] ??
              meta['warranty_id'] ??
              meta['id'] ??
              '')
          .toString();
  final defaultRoute = switch (type) {
    ChatContextType.catalogBarang => '/products/$targetId',
    ChatContextType.catalogJasa => '/services/$targetId',
    _ => '/',
  };
  final rawThumb =
      (meta['thumbnail_url'] ??
              meta['thumbnailUrl'] ??
              meta['thumbnail'] ??
              meta['image_url'] ??
              meta['imageUrl'] ??
              meta['ctx_thumb'])
          ?.toString();
  final resolvedThumb = (rawThumb != null && rawThumb.trim().isNotEmpty)
      ? ApiConfig.resolveMediaUrl(
          rawThumb,
          baseUrl: _resolveContextMediaBase(type),
        )
      : null;

  return ChatContextPayload(
    type: type,
    targetId: targetId,
    title: (meta['title'] ?? type.badgeLabel).toString(),
    subtitle: (meta['subtitle'] ?? meta['summary'] ?? type.defaultSummary)
        .toString(),
    targetRoute: (meta['target_route'] ?? meta['action_url'] ?? defaultRoute)
        .toString(),
    priceLabel: _parsePriceLabel(meta['price_label'], meta['price']),
    statusLabel: (meta['status_label'] ?? meta['status'])?.toString(),
    thumbnailUrl: resolvedThumb,
  );
}

ChatMessageItem mapChatMessage(
  Map<String, dynamic> raw, {
  String? currentUserId,
  String? baseUrl,
}) {
  final senderId = (raw['sender_id'] ?? '').toString();
  final bool isFromMe;
  if (raw['is_me'] is bool) {
    isFromMe = raw['is_me'] as bool;
  } else if (currentUserId != null && currentUserId.isNotEmpty) {
    isFromMe = senderId == currentUserId;
  } else {
    isFromMe = (raw['sender_entity_type'] ?? '').toString().toLowerCase() == 'customer';
  }

  final rawMedia = raw['media_url']?.toString();
  final resolvedMedia = (rawMedia != null && rawMedia.trim().isNotEmpty)
      ? (ApiConfig.resolveMediaUrl(
            rawMedia,
            baseUrl: baseUrl ?? ApiConfig.chatBaseUrl,
          ) ??
          rawMedia)
      : null;

  return ChatMessageItem(
    id: (raw['id'] ?? '').toString(),
    conversationId: (raw['conversation_id'] ?? '').toString(),
    isFromMe: isFromMe,
    senderName: (raw['sender_name'] ??
            (isFromMe ? 'Saya' : (raw['sender_entity_type'] ?? 'Mitra SERVIO')))
        .toString(),
    text: raw['body']?.toString(),
    imageAssetOrLabel: resolvedMedia,
    contextPayload: mapContextMetadata(raw['context_metadata']),
    timeLabel: formatChatTimeLabel(raw['created_at']).isNotEmpty
        ? formatChatTimeLabel(raw['created_at'])
        : 'Baru saja',
    status: parseDeliveryStatus(raw['status']?.toString()),
  );
}

ChatConversationModel mapInboxConversation(Map<String, dynamic> raw) {
  final partner = asChatMap(raw['partner']);
  final lastMsg = asChatMap(raw['last_message']);
  final role = parsePartnerRole(partner['entity_type']?.toString());
  final lastType = lastMsg['type']?.toString();
  final previewRaw = lastMsg['body']?.toString().trim() ?? '';
  final preview = previewRaw.isNotEmpty
      ? previewRaw
      : (lastType == 'image' ? '[Foto Lampiran]' : 'Mulai obrolan');

  return ChatConversationModel(
    id: (raw['conversation_id'] ?? raw['id'] ?? '').toString(),
    partnerId: (partner['user_id'] ?? partner['entity_id'] ?? '').toString(),
    partnerName: (partner['display_name'] ?? 'Mitra SERVIO').toString(),
    partnerRole: role,
    organizationName: partner['entity_id']?.toString(),
    category: resolveInboxCategory(role, lastType),
    isOnline: (partner['is_online'] as bool?) ?? false,
    lastMessagePreview: preview,
    lastTimeLabel:
        formatChatTimeLabel(lastMsg['created_at'] ?? raw['updated_at']),
    unreadCount: asChatInt(raw['unread_count']),
  );
}

ChatConversationModel mapInitiatedConversation(
  Map<String, dynamic> raw, {
  String? currentUserId,
}) {
  final conv = asChatMap(raw['conversation']);
  final participants = asChatList(conv['participants']);
  Map<String, dynamic>? partner;
  for (final p in participants) {
    final uid = p['user_id']?.toString();
    if (currentUserId != null && currentUserId.isNotEmpty && uid == currentUserId) {
      continue;
    }
    if ((p['entity_type'] ?? '').toString().toLowerCase() != 'customer' ||
        participants.length == 1) {
      partner = p;
      break;
    }
  }
  partner ??= participants.isNotEmpty ? participants.last : const <String, dynamic>{};
  final role = parsePartnerRole(partner['entity_type']?.toString());

  return ChatConversationModel(
    id: (conv['id'] ?? '').toString(),
    partnerId: (partner['user_id'] ?? partner['entity_id'] ?? '').toString(),
    partnerName: (partner['display_name'] ?? 'Mitra SERVIO').toString(),
    partnerRole: role,
    organizationName: partner['entity_id']?.toString(),
    category: resolveInboxCategory(role, null),
    isOnline: false,
    lastMessagePreview: 'Mulai obrolan baru',
    lastTimeLabel: 'Baru saja',
    unreadCount: 0,
  );
}
