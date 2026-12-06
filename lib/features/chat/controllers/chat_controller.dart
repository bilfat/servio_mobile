import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_chat_conversations.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';

/// State manager for Customer & Worker realtime chat simulation (`CUST-23` / `WORK-04`).
class ChatController extends ChangeNotifier {
  ChatController({
    List<ChatConversationModel> Function()? seedFactory,
  }) : _seedFactory =
           seedFactory ?? MockChatConversations.createInitialConversations,
       _conversations = List<ChatConversationModel>.of(
         (seedFactory ?? MockChatConversations.createInitialConversations)(),
       );

  /// Creates an isolated [ChatController] pre-seeded for the Worker Portal (`WORK-04`).
  factory ChatController.forWorker() => ChatController(
    seedFactory: MockWorkerPortal.createWorkerChatConversations,
  );

  final List<ChatConversationModel> Function() _seedFactory;
  List<ChatConversationModel> _conversations;
  int _nextSequence = 400;

  List<ChatConversationModel> get conversations =>
      UnmodifiableListView(_conversations);

  int get totalUnreadCount =>
      _conversations.fold<int>(0, (sum, c) => sum + c.unreadCount);

  /// Searches by partner name or last message text, and filters by [filter] category.
  List<ChatConversationModel> filteredConversations({
    String query = '',
    ChatInboxFilter filter = ChatInboxFilter.all,
  }) {
    final normalized = query.trim().toLowerCase();
    return _conversations
        .where((c) {
          if (filter != ChatInboxFilter.all && c.category != filter) {
            return false;
          }
          if (normalized.isEmpty) return true;
          return c.partnerName.toLowerCase().contains(normalized) ||
              c.lastMessagePreview.toLowerCase().contains(normalized) ||
              (c.organizationName?.toLowerCase().contains(normalized) ?? false);
        })
        .toList(growable: false);
  }

  ChatConversationModel? findConversation(String id) {
    final normalized = id.trim();
    for (final conv in _conversations) {
      if (conv.id == normalized || conv.partnerId == normalized) {
        return conv;
      }
    }
    return null;
  }

  /// Opens an existing conversation for [partnerId] or creates a new one, attaching optional [context].
  String openOrCreateConversation({
    required String partnerId,
    required String partnerName,
    required ChatPartnerRole partnerRole,
    String? organizationName,
    ChatContextPayload? context,
  }) {
    final idx = _conversations.indexWhere((c) => c.partnerId == partnerId);
    if (idx >= 0) {
      if (context != null) {
        _conversations[idx] = _conversations[idx].copyWith(
          pendingContext: context,
        );
        notifyListeners();
      }
      return _conversations[idx].id;
    }

    final seq = _nextSequence++;
    final newConv = ChatConversationModel(
      id: 'conv-$seq',
      partnerId: partnerId,
      partnerName: partnerName,
      partnerRole: partnerRole,
      organizationName: organizationName,
      category: context?.type.categoryFilter ?? ChatInboxFilter.catalog,
      isOnline: true,
      lastMessagePreview: context != null
          ? 'Konteks: ${context.title}'
          : 'Mulai obrolan baru',
      lastTimeLabel: 'Baru saja',
      unreadCount: 0,
      pendingContext: context,
      messages: const <ChatMessageItem>[],
    );
    _conversations.insert(0, newConv);
    notifyListeners();
    return newConv.id;
  }

  /// Marks all messages in [conversationId] as read and clears unread badge.
  void markConversationRead(String conversationId) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx < 0) return;
    final conv = _conversations[idx];
    final updatedMessages = conv.messages
        .map(
          (m) => (!m.isFromMe && m.status != ChatDeliveryStatus.read)
              ? m.copyWith(status: ChatDeliveryStatus.read)
              : m,
        )
        .toList(growable: false);
    if (conv.unreadCount == 0 && updatedMessages == conv.messages) return;

    _conversations[idx] = conv.copyWith(
      unreadCount: 0,
      messages: updatedMessages,
    );
    notifyListeners();
  }

  /// Dismisses the floating context card above the room composer.
  void dismissPendingContext(String conversationId) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx < 0 || _conversations[idx].pendingContext == null) return;
    _conversations[idx] = _conversations[idx].copyWith(clearPendingContext: true);
    notifyListeners();
  }

  /// Resolves query-param deep links (`roomId` or `partnerId` + optional `context*`) into a conversation ID.
  String? openFromDeepLink(Map<String, String> params) {
    final roomId = params['roomId']?.trim();
    if (roomId != null && roomId.isNotEmpty && findConversation(roomId) != null) {
      return roomId;
    }
    final partnerId = params['partnerId']?.trim();
    if (partnerId == null || partnerId.isEmpty) return null;

    final partnerName = params['partnerName']?.trim().isNotEmpty == true
        ? params['partnerName']!.trim()
        : 'Mitra Servio';
    final roleRaw = params['partnerRole']?.trim().toLowerCase() ?? '';
    final role = switch (roleRaw) {
      'technician' || 'worker' => ChatPartnerRole.technician,
      'provider' => ChatPartnerRole.provider,
      'merchant' => ChatPartnerRole.merchant,
      _ => ChatPartnerRole.customer,
    };

    ChatContextPayload? payload;
    final targetId = params['contextId']?.trim();
    if (targetId != null && targetId.isNotEmpty) {
      final ctxType = ChatContextType.fromCode(params['contextType']);
      payload = ChatContextPayload(
        type: ctxType,
        targetId: targetId,
        title: params['contextTitle']?.trim().isNotEmpty == true
            ? params['contextTitle']!.trim()
            : 'Konteks #$targetId',
        subtitle: params['contextSubtitle']?.trim().isNotEmpty == true
            ? params['contextSubtitle']!.trim()
            : ctxType.badgeLabel,
        targetRoute: params['contextRoute']?.trim().isNotEmpty == true
            ? params['contextRoute']!.trim()
            : '/worker/jobs/$targetId',
        priceLabel: params['contextPrice'],
        statusLabel: params['contextStatus'],
      );
    }

    return openOrCreateConversation(
      partnerId: partnerId,
      partnerName: partnerName,
      partnerRole: role,
      organizationName: params['organizationName'],
      context: payload,
    );
  }

  /// Appends a message with text, image attachment, and/or interactive context card.
  ChatMessageItem? sendMessage({
    required String conversationId,
    String? text,
    String? imageLabel,
    ChatContextPayload? context,
    bool isFromMe = true,
    String senderName = 'Rina Pelanggan',
    ChatDeliveryStatus initialStatus = ChatDeliveryStatus.delivered,
  }) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx < 0) return null;

    final trimmedText = text?.trim();
    final hasText = trimmedText != null && trimmedText.isNotEmpty;
    final hasImage = imageLabel != null && imageLabel.trim().isNotEmpty;
    if (!hasText && !hasImage && context == null) {
      return null;
    }

    final seq = _nextSequence++;
    final message = ChatMessageItem(
      id: 'msg-$seq',
      conversationId: conversationId,
      isFromMe: isFromMe,
      senderName: senderName,
      text: hasText ? trimmedText : null,
      imageAssetOrLabel: hasImage ? imageLabel.trim() : null,
      contextPayload: context,
      timeLabel: 'Baru saja',
      status: initialStatus,
    );

    final conv = _conversations[idx];
    final preview = hasText
        ? trimmedText
        : (hasImage ? '[Foto Lampiran]' : '[Kartu ${context!.title}]');
    final updated = conv.copyWith(
      lastMessagePreview: preview,
      lastTimeLabel: 'Baru saja',
      clearPendingContext: context != null,
      messages: [...conv.messages, message],
    );

    _conversations.removeAt(idx);
    _conversations.insert(0, updated);
    notifyListeners();
    return message;
  }

  /// Advances a message delivery status (`pending` -> `sent` -> `delivered` -> `read`).
  void advanceDeliveryStatus(
    String conversationId,
    String messageId,
    ChatDeliveryStatus status,
  ) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx < 0) return;
    final conv = _conversations[idx];
    final updatedMessages = conv.messages
        .map((m) => m.id == messageId ? m.copyWith(status: status) : m)
        .toList(growable: false);
    _conversations[idx] = conv.copyWith(messages: updatedMessages);
    notifyListeners();
  }

  /// Sends multiple gallery photos sequentially inside a single conversation.
  List<ChatMessageItem> sendMultipleImages({
    required String conversationId,
    required List<String> imageLabels,
    required String senderName,
  }) {
    final sent = <ChatMessageItem>[];
    for (final label in imageLabels) {
      final msg = sendMessage(
        conversationId: conversationId,
        imageLabel: label,
        senderName: senderName,
      );
      if (msg != null) sent.add(msg);
    }
    return sent;
  }

  /// Restores seeded conversations on logout.
  void resetForLogout() {
    _conversations = List<ChatConversationModel>.of(_seedFactory());
    _nextSequence = 400;
    notifyListeners();
  }
}
