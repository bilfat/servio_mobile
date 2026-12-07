import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/chat_models.dart';
import 'chat_json_mappers.dart';

/// Client for SERVIO Chat Service (`:8009`).
class ChatApiService {
  ChatApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(httpClient: httpClient, tokenStorage: tokenStorage),
       _baseUrl = (baseUrl ?? ApiConfig.chatBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;

  /// Closes the underlying HTTP client when owned by this service.
  void close() => _client.close();

  /// Lists user's conversations (`GET /chat/conversations`).
  Future<List<ChatConversationModel>> fetchConversations() async {
    final response = await _client.get('$_baseUrl/chat/conversations');
    final data = asChatMap(response['data']);
    return asChatList(data['conversations'])
        .map(mapInboxConversation)
        .toList(growable: false);
  }

  /// Initiates or retrieves a continuous direct conversation (`POST /chat/conversations/initiate`).
  Future<ChatConversationModel> initiateConversation({
    required String targetUserId,
    required String targetEntityType,
    required String targetEntityId,
    required String targetDisplayName,
    String? targetAvatarUrl,
    String? currentUserId,
  }) async {
    final response = await _client.post(
      '$_baseUrl/chat/conversations/initiate',
      body: <String, dynamic>{
        'target_user_id': targetUserId,
        'target_entity_type': targetEntityType,
        'target_entity_id': targetEntityId,
        'target_display_name': targetDisplayName,
        if (targetAvatarUrl != null && targetAvatarUrl.isNotEmpty)
          'target_avatar_url': targetAvatarUrl,
      },
    );
    return mapInitiatedConversation(
      asChatMap(response['data']),
      currentUserId: currentUserId,
    );
  }

  /// Lists paginated messages in [conversationId] (`GET /chat/conversations/{id}/messages`).
  Future<List<ChatMessageItem>> fetchMessages(
    String conversationId, {
    int limit = 50,
    String? before,
    String? currentUserId,
  }) async {
    final response = await _client.get(
      '$_baseUrl/chat/conversations/$conversationId/messages',
      queryParameters: <String, String>{
        'limit': '$limit',
        if (before != null && before.isNotEmpty) 'before': before,
      },
    );
    final data = asChatMap(response['data']);
    return asChatList(data['messages'])
        .map(
          (row) => mapChatMessage(
            row,
            currentUserId: currentUserId,
            baseUrl: _baseUrl,
          ),
        )
        .toList(growable: false);
  }

  /// Sends a text, image, or context card message (`POST /chat/conversations/{id}/messages`).
  Future<ChatMessageItem> sendMessage({
    required String conversationId,
    required String type,
    String? clientMsgId,
    String? body,
    String? mediaUrl,
    Map<String, dynamic>? contextMetadata,
    String? currentUserId,
  }) async {
    final response = await _client.post(
      '$_baseUrl/chat/conversations/$conversationId/messages',
      body: <String, dynamic>{
        'type': type,
        if (clientMsgId != null && clientMsgId.isNotEmpty)
          'client_msg_id': clientMsgId,
        if (body != null && body.isNotEmpty) 'body': body,
        if (mediaUrl != null && mediaUrl.isNotEmpty) 'media_url': mediaUrl,
        if (contextMetadata != null && contextMetadata.isNotEmpty)
          'context_metadata': contextMetadata,
      },
    );
    final data = asChatMap(response['data']);
    return mapChatMessage(
      asChatMap(data['message']).isNotEmpty ? asChatMap(data['message']) : data,
      currentUserId: currentUserId,
      baseUrl: _baseUrl,
    );
  }

  /// Marks messages as `delivered` or `read` (`PATCH /chat/conversations/{id}/status`).
  Future<void> updateMessageStatus({
    required String conversationId,
    required String status,
    List<String>? messageIds,
  }) async {
    await _client.patch(
      '$_baseUrl/chat/conversations/$conversationId/status',
      body: <String, dynamic>{
        'status': status,
        if (messageIds != null && messageIds.isNotEmpty)
          'message_ids': messageIds,
      },
    );
  }

  /// Uploads a chat image via multipart `POST /chat/upload-media`.
  Future<String?> uploadMedia({
    List<int>? fileBytes,
    String? filePath,
    required String fileName,
  }) async {
    final response = await _client.multipartPost(
      '$_baseUrl/chat/upload-media',
      fields: const <String, String>{},
      fileField: 'file',
      fileBytes: fileBytes,
      filePath: filePath,
      fileName: fileName,
    );
    final rawUrl = asChatMap(response['data'])['url']?.toString();
    return ApiConfig.resolveMediaUrl(rawUrl, baseUrl: _baseUrl) ?? rawUrl;
  }

  /// Sends user online & active conversation heartbeat (`POST /chat/presence/heartbeat`).
  Future<void> sendPresenceHeartbeat({
    bool isOnline = true,
    String? activeConversationId,
  }) async {
    await _client.post(
      '$_baseUrl/chat/presence/heartbeat',
      body: <String, dynamic>{
        'is_online': isOnline,
        if (activeConversationId != null && activeConversationId.isNotEmpty)
          'active_conversation_id': activeConversationId,
      },
    );
  }
}
