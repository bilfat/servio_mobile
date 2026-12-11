import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/chat/services/chat_api_service.dart';
import 'package:servio_mobile/features/chat/services/chat_json_mappers.dart';
import 'package:servio_mobile/features/chat/services/reverb_socket_client.dart';

List<ChatConversationModel> _emptyConversationsSeed() =>
    const <ChatConversationModel>[];

/// State manager for Customer & Worker realtime chat (`CUST-23` / `WORK-04`).
class ChatController extends ChangeNotifier {
  ChatController({
    List<ChatConversationModel> Function()? seedFactory,
    ChatApiService? apiService,
    ReverbSocketClient? reverbClient,
    bool Function()? canUseRemote,
    String? Function()? currentUserIdProvider,
  }) : _seedFactory = seedFactory ?? _emptyConversationsSeed,
       _apiService = apiService,
       _reverbClient = reverbClient,
       _canUseRemote = canUseRemote,
       _currentUserIdProvider = currentUserIdProvider,
       _conversations = List<ChatConversationModel>.of(
         (seedFactory ?? _emptyConversationsSeed)(),
       ) {
    if (_reverbClient != null) {
      _reverbMessageSub = _reverbClient.onMessage.listen(_onReverbMessage);
      _reverbStatusSub = _reverbClient.onStatusUpdate.listen(_onReverbStatus);
    }
  }

  /// Creates an isolated [ChatController] pre-seeded for the Worker Portal (`WORK-04`).
  factory ChatController.forWorker() => ChatController(
    seedFactory: MockWorkerPortal.createWorkerChatConversations,
  );

  final List<ChatConversationModel> Function() _seedFactory;
  final ChatApiService? _apiService;
  final ReverbSocketClient? _reverbClient;
  final bool Function()? _canUseRemote;
  final String? Function()? _currentUserIdProvider;
  List<ChatConversationModel> _conversations;
  int _nextSequence = 400;
  bool _isSyncing = false;
  String? _syncError;
  bool _hasSyncedRemote = false;
  bool _disposed = false;
  StreamSubscription<ReverbIncomingMessageEvent>? _reverbMessageSub;
  StreamSubscription<ReverbStatusUpdateEvent>? _reverbStatusSub;
  Timer? _roomPollTimer;

  bool get hasRemoteSupport =>
      _apiService != null && (_canUseRemote?.call() ?? true);
  bool get isSyncing => _isSyncing;
  String? get syncError => _syncError;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _roomPollTimer?.cancel();
    _reverbMessageSub?.cancel();
    _reverbStatusSub?.cancel();
    if (_reverbClient != null) {
      unawaited(_reverbClient.disconnect());
    }
    super.dispose();
  }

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

  /// Parses optional chat context query parameters into a [ChatContextPayload].
  static ChatContextPayload? parseContextFromParams(Map<String, String> params) {
    final targetId =
        (params['contextId'] ?? params['ctx_id'] ?? params['orderId'] ?? '')
            .trim();
    if (targetId.isEmpty) return null;
    final rawType = params['contextType'] ?? params['ctx_type'];
    final ctxType = ChatContextType.fromCode(rawType);
    final rawTitle = (params['contextTitle'] ?? params['ctx_title'])?.trim();
    final rawSubtitle =
        (params['contextSubtitle'] ?? params['ctx_summary'])?.trim();
    final rawRoute = (params['contextRoute'] ?? params['ctx_url'])?.trim();
    final defaultRoute = switch (ctxType) {
      ChatContextType.catalogBarang => '/products/$targetId',
      ChatContextType.catalogJasa => '/services/$targetId',
      ChatContextType.orderBarang => '/orders/products/$targetId',
      ChatContextType.orderJasa => '/orders/$targetId',
      ChatContextType.warrantyBarang ||
      ChatContextType.warrantyJasa => '/warranties/$targetId',
    };
    final rawThumb =
        (params['contextThumb'] ??
                params['ctx_thumb'] ??
                params['thumbnailUrl'])
            ?.trim();
    return ChatContextPayload(
      type: ctxType,
      targetId: targetId,
      title: (rawTitle != null && rawTitle.isNotEmpty)
          ? rawTitle
          : 'Konteks #$targetId',
      subtitle: (rawSubtitle != null && rawSubtitle.isNotEmpty)
          ? rawSubtitle
          : ctxType.badgeLabel,
      targetRoute:
          (rawRoute != null && rawRoute.isNotEmpty) ? rawRoute : defaultRoute,
      priceLabel: params['contextPrice'] ?? params['ctx_price'],
      statusLabel: params['contextStatus'] ?? params['ctx_status'],
      thumbnailUrl: (rawThumb != null && rawThumb.isNotEmpty) ? rawThumb : null,
    );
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

    final payload = parseContextFromParams(params);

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

  /// Syncs inbox conversations from `:8009` `GET /chat/conversations`.
  Future<void> syncInboxRemote() async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return;
    _isSyncing = true;
    _syncError = null;
    _safeNotify();
    try {
      final fetched = await api.fetchConversations();
      final existingMsgsById = <String, List<ChatMessageItem>>{
        for (final c in _conversations)
          if (c.messages.isNotEmpty) c.id: c.messages,
      };
      _conversations = fetched
          .map(
            (c) => existingMsgsById.containsKey(c.id)
                ? c.copyWith(messages: existingMsgsById[c.id])
                : c,
          )
          .toList();
      _hasSyncedRemote = true;
    } catch (error) {
      _syncError = error.toString();
    } finally {
      _isSyncing = false;
      _safeNotify();
    }
  }

  /// Opens or initiates a direct conversation on `:8009` via deep-link or partner context.
  Future<String?> openOrCreateConversationRemote({
    required String partnerId,
    required String partnerName,
    required ChatPartnerRole partnerRole,
    String? organizationId,
    ChatContextPayload? context,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return openOrCreateConversation(
        partnerId: partnerId,
        partnerName: partnerName,
        partnerRole: partnerRole,
        organizationName: organizationId,
        context: context,
      );
    }
    try {
      final entityType = switch (partnerRole) {
        ChatPartnerRole.technician => 'worker',
        ChatPartnerRole.provider => 'provider',
        ChatPartnerRole.merchant => 'merchant',
        ChatPartnerRole.customer => 'customer',
      };
      final conv = await api.initiateConversation(
        targetUserId: partnerId,
        targetEntityType: entityType,
        targetEntityId: organizationId ?? partnerId,
        targetDisplayName: partnerName,
        currentUserId: _currentUserIdProvider?.call(),
      );
      final withContext = context != null
          ? conv.copyWith(pendingContext: context)
          : conv;
      _upsertConversation(withContext);
      _syncError = null;
      _safeNotify();
      return withContext.id;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Loads message history for [conversationId] from `:8009`.
  Future<void> loadMessagesRemote(String conversationId) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return;
    try {
      final msgs = await api.fetchMessages(
        conversationId,
        currentUserId: _currentUserIdProvider?.call(),
      );
      final idx = _conversations.indexWhere((c) => c.id == conversationId);
      if (idx >= 0) {
        _conversations[idx] = _conversations[idx].copyWith(messages: msgs);
        _safeNotify();
      }
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
    }
  }

  /// Uploads a chat image via `:8009` `POST /chat/upload-media` or returns [fileName] offline.
  Future<String?> uploadMediaRemote({
    required List<int> bytes,
    required String fileName,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return fileName;
    try {
      return await api.uploadMedia(fileBytes: bytes, fileName: fileName);
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Sends a real message via `:8009` `POST /chat/conversations/{id}/messages`.
  Future<ChatMessageItem?> sendMessageRemote({
    required String conversationId,
    String? text,
    String? imageLabel,
    ChatContextPayload? context,
  }) async {
    final api = _apiService;
    if (api == null || !hasRemoteSupport) {
      return sendMessage(
        conversationId: conversationId,
        text: text,
        imageLabel: imageLabel,
        context: context,
      );
    }
    final trimmed = text?.trim();
    final hasText = trimmed != null && trimmed.isNotEmpty;
    final hasImg = imageLabel != null && imageLabel.trim().isNotEmpty;
    if (!hasText && !hasImg && context == null) return null;

    final String msgType;
    Map<String, dynamic>? contextMeta;
    if (context != null) {
      msgType = switch (context.type) {
        ChatContextType.catalogBarang ||
        ChatContextType.catalogJasa => 'context_catalog',
        ChatContextType.warrantyBarang ||
        ChatContextType.warrantyJasa => 'context_warranty',
        ChatContextType.orderBarang ||
        ChatContextType.orderJasa => 'context_order',
      };
      contextMeta = <String, dynamic>{
        'type': context.type.code,
        'sub_type': context.type.code,
        'target_id': context.targetId,
        if (context.type == ChatContextType.catalogBarang ||
            context.type == ChatContextType.catalogJasa)
          'catalog_id': context.targetId,
        'title': context.title,
        'subtitle': context.subtitle,
        'summary': context.subtitle,
        'target_route': context.targetRoute,
        'action_url': context.targetRoute,
        if (context.priceLabel != null) 'price_label': context.priceLabel,
        if (context.statusLabel != null) 'status_label': context.statusLabel,
        if (context.thumbnailUrl != null && context.thumbnailUrl!.isNotEmpty) ...{
          'thumbnail': context.thumbnailUrl,
          'thumbnail_url': context.thumbnailUrl,
          'image_url': context.thumbnailUrl,
        },
      };
    } else if (hasImg) {
      msgType = 'image';
    } else {
      msgType = 'text';
    }

    try {
      final sent = await api.sendMessage(
        conversationId: conversationId,
        type: msgType,
        clientMsgId: 'mob-msg-${DateTime.now().microsecondsSinceEpoch}',
        body: hasText ? trimmed : null,
        mediaUrl: hasImg ? imageLabel.trim() : null,
        contextMetadata: contextMeta,
        currentUserId: _currentUserIdProvider?.call(),
      );
      _appendMessageToConversation(
        conversationId,
        sent,
        clearPendingContext: context != null,
      );
      _syncError = null;
      _safeNotify();
      return sent;
    } catch (error) {
      _syncError = error.toString();
      _safeNotify();
      return null;
    }
  }

  /// Marks conversation read both locally and on `:8009`.
  Future<void> markConversationReadRemote(String conversationId) async {
    markConversationRead(conversationId);
    final api = _apiService;
    if (api == null || !hasRemoteSupport) return;
    try {
      await api.updateMessageStatus(
        conversationId: conversationId,
        status: 'read',
      );
    } catch (_) {}
  }

  /// Attaches Reverb channel subscription + periodic sync fallback while chat room is open.
  Future<void> attachRoomRealtime(String conversationId) async {
    if (!hasRemoteSupport) return;
    await loadMessagesRemote(conversationId);
    await markConversationReadRemote(conversationId);
    unawaited(
      _apiService!.sendPresenceHeartbeat(
        isOnline: true,
        activeConversationId: conversationId,
      ),
    );
    final wsConnected =
        await _reverbClient?.subscribe('chat.$conversationId') ?? false;
    _roomPollTimer?.cancel();
    if (!wsConnected) {
      _roomPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!_disposed && hasRemoteSupport) {
          unawaited(loadMessagesRemote(conversationId));
        }
      });
    }
  }

  /// Detaches Reverb subscription and room polling when leaving [conversationId].
  Future<void> detachRoomRealtime(String conversationId) async {
    _roomPollTimer?.cancel();
    _roomPollTimer = null;
    await _reverbClient?.unsubscribe('chat.$conversationId');
  }

  void _onReverbMessage(ReverbIncomingMessageEvent event) {
    if (_disposed) return;
    final msg = mapChatMessage(
      event.payload,
      currentUserId: _currentUserIdProvider?.call(),
    );
    final convId = msg.conversationId.isNotEmpty
        ? msg.conversationId
        : event.channel.replaceFirst('chat.', '');
    _appendMessageToConversation(convId, msg);
    _safeNotify();
  }

  void _onReverbStatus(ReverbStatusUpdateEvent event) {
    if (_disposed) return;
    final status = parseDeliveryStatus(event.status);
    final idx = _conversations.indexWhere((c) => c.id == event.conversationId);
    if (idx < 0) return;
    final conv = _conversations[idx];
    final updated = conv.messages
        .map((m) {
          if (event.messageIds.isEmpty || event.messageIds.contains(m.id)) {
            return m.copyWith(status: status);
          }
          return m;
        })
        .toList(growable: false);
    _conversations[idx] = conv.copyWith(messages: updated);
    _safeNotify();
  }

  void _upsertConversation(ChatConversationModel conv) {
    final idx = _conversations.indexWhere((c) => c.id == conv.id);
    if (idx >= 0) {
      _conversations[idx] = conv;
    } else {
      _conversations.insert(0, conv);
    }
  }

  void _appendMessageToConversation(
    String conversationId,
    ChatMessageItem msg, {
    bool clearPendingContext = false,
  }) {
    final idx = _conversations.indexWhere((c) => c.id == conversationId);
    if (idx < 0) return;
    final conv = _conversations[idx];
    final exists = conv.messages.any((m) => m.id == msg.id);
    final nextMessages = exists
        ? conv.messages
        : <ChatMessageItem>[...conv.messages, msg];
    final preview = (msg.text?.trim().isNotEmpty == true)
        ? msg.text!.trim()
        : (msg.imageAssetOrLabel != null
              ? '[Foto Lampiran]'
              : '[Kartu Konteks]');
    final updated = conv.copyWith(
      lastMessagePreview: preview,
      lastTimeLabel: msg.timeLabel,
      clearPendingContext: clearPendingContext,
      messages: nextMessages,
    );
    _conversations.removeAt(idx);
    _conversations.insert(0, updated);
  }

  /// Restores seeded conversations on logout.
  void resetForLogout() {
    _roomPollTimer?.cancel();
    _roomPollTimer = null;
    if (_reverbClient != null) {
      unawaited(_reverbClient.disconnect());
    }
    _isSyncing = false;
    _syncError = null;
    if (_hasSyncedRemote) {
      _hasSyncedRemote = false;
      _conversations = <ChatConversationModel>[];
    } else {
      _conversations = List<ChatConversationModel>.of(_seedFactory());
    }
    _nextSequence = 400;
    _safeNotify();
  }
}
