import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/chat/services/chat_api_service.dart';
import 'package:servio_mobile/features/chat/services/chat_json_mappers.dart';
import 'package:servio_mobile/features/chat/services/reverb_socket_client.dart';

class _FakeReverbTransport implements ReverbTransport {
  final StreamController<String> incoming = StreamController<String>.broadcast();
  final List<String> sentFrames = <String>[];
  bool closed = false;

  @override
  Stream<String> get stream => incoming.stream;

  @override
  void send(String data) => sentFrames.add(data);

  @override
  Future<void> close() async {
    closed = true;
    await incoming.close();
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'servio_auth_bearer_token': 'cust_chat_token',
    });
  });

  test('ApiConfig resolves Reverb WebSocket URL', () {
    expect(ApiConfig.reverbWsUrl, contains(':8089/app/'));
    expect(ApiConfig.reverbWsUrl, contains('protocol=7'));
  });

  test('ChatApiService handles inbox, initiate, messages, send, read status, and presence', () async {
    final headersList = <Map<String, String>>[];
    final mockClient = MockClient((req) async {
      headersList.add(req.headers);
      final path = req.url.path;
      if (req.method == 'GET' && path.endsWith('/chat/conversations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'total_unread': 1,
              'conversations': [
                {
                  'conversation_id': 'conv-live-1',
                  'type': 'direct',
                  'partner': {
                    'user_id': 'wrk-user-1',
                    'entity_type': 'worker',
                    'entity_id': 'wrk-1',
                    'display_name': 'Ahmad Teknisi',
                    'is_online': true,
                  },
                  'unread_count': 1,
                  'last_message': {
                    'id': 'msg-1',
                    'body': 'Saya sedang OTW ke lokasi',
                    'type': 'text',
                    'status': 'sent',
                    'created_at': '2026-12-07T09:15:00Z',
                    'is_me': false,
                  },
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/chat/conversations/initiate')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'conversation': {
                'id': 'conv-live-2',
                'type': 'direct',
                'participants': [
                  {
                    'user_id': 'cust-1',
                    'entity_type': 'customer',
                    'display_name': 'Rina',
                  },
                  {
                    'user_id': 'mrc-user-1',
                    'entity_type': 'merchant',
                    'entity_id': 'mrc-1',
                    'display_name': 'Sentra Sparepart',
                  },
                ],
              },
              'is_new': true,
            },
          }),
          201,
        );
      }
      if (req.method == 'GET' && path.endsWith('/chat/conversations/conv-live-1/messages')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'conversation_id': 'conv-live-1',
              'messages': [
                {
                  'id': 'msg-1',
                  'conversation_id': 'conv-live-1',
                  'sender_id': 'wrk-user-1',
                  'sender_entity_type': 'worker',
                  'is_me': false,
                  'type': 'text',
                  'body': 'Saya sedang OTW ke lokasi',
                  'status': 'sent',
                  'created_at': '2026-12-07T09:15:00Z',
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/chat/conversations/conv-live-1/messages')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'message': {
                'id': 'msg-2',
                'conversation_id': 'conv-live-1',
                'sender_id': 'cust-1',
                'sender_entity_type': 'customer',
                'is_me': true,
                'type': 'text',
                'body': 'Baik pak ditunggu',
                'status': 'sent',
                'created_at': '2026-12-07T09:16:00Z',
              },
            },
          }),
          201,
        );
      }
      if (req.method == 'PATCH' && path.endsWith('/chat/conversations/conv-live-1/status')) {
        return http.Response(
          jsonEncode({'success': true, 'data': {'status': 'read', 'updated_count': 1}}),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/chat/presence/heartbeat')) {
        return http.Response(
          jsonEncode({'success': true, 'data': {'user_id': 'cust-1', 'is_online': true}}),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final service = ChatApiService(
      client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
      baseUrl: 'http://127.0.0.1:8009/api/v1',
    );

    final inbox = await service.fetchConversations();
    expect(inbox.single.id, 'conv-live-1');
    expect(inbox.single.partnerName, 'Ahmad Teknisi');
    expect(inbox.single.unreadCount, 1);

    final created = await service.initiateConversation(
      targetUserId: 'mrc-user-1',
      targetEntityType: 'merchant',
      targetEntityId: 'mrc-1',
      targetDisplayName: 'Sentra Sparepart',
    );
    expect(created.id, 'conv-live-2');

    final msgs = await service.fetchMessages('conv-live-1');
    expect(msgs.single.text, 'Saya sedang OTW ke lokasi');

    final sent = await service.sendMessage(
      conversationId: 'conv-live-1',
      type: 'text',
      body: 'Baik pak ditunggu',
    );
    expect(sent.id, 'msg-2');
    expect(sent.isFromMe, isTrue);

    await service.updateMessageStatus(conversationId: 'conv-live-1', status: 'read');
    await service.sendPresenceHeartbeat(isOnline: true, activeConversationId: 'conv-live-1');
    expect(headersList.every((h) => h['Authorization'] == 'Bearer cust_chat_token'), isTrue);
  });

  test('ChatController + ReverbSocketClient sync inbox, send live messages, and process Reverb push events', () async {
    final transport = _FakeReverbTransport();
    final reverb = ReverbSocketClient(
      wsUrl: 'ws://127.0.0.1:8089/app/servio-chat-key-2026',
      connector: (_) async => transport,
    );

    final mockClient = MockClient((req) async {
      final path = req.url.path;
      if (req.method == 'GET' && path.endsWith('/chat/conversations')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'total_unread': 0,
              'conversations': [
                {
                  'conversation_id': 'conv-ws-1',
                  'type': 'direct',
                  'partner': {
                    'user_id': 'wrk-ws-1',
                    'entity_type': 'worker',
                    'display_name': 'Teknisi Reverb',
                    'is_online': true,
                  },
                  'unread_count': 0,
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.method == 'GET' && path.endsWith('/chat/conversations/conv-ws-1/messages')) {
        return http.Response(
          jsonEncode({'success': true, 'data': {'messages': []}}),
          200,
        );
      }
      if (req.method == 'POST' && path.endsWith('/chat/conversations/conv-ws-1/messages')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'message': {
                'id': 'msg-sent-ws',
                'conversation_id': 'conv-ws-1',
                'sender_id': 'cust-me',
                'sender_entity_type': 'customer',
                'is_me': true,
                'type': 'text',
                'body': 'Halo via Reverb!',
                'status': 'sent',
                'created_at': '2026-12-07T09:20:00Z',
              },
            },
          }),
          201,
        );
      }
      if (req.method == 'POST' && path.endsWith('/chat/presence/heartbeat')) {
        return http.Response(jsonEncode({'success': true, 'data': {'is_online': true}}), 200);
      }
      if (req.method == 'PATCH' && path.endsWith('/chat/conversations/conv-ws-1/status')) {
        return http.Response(jsonEncode({'success': true, 'data': {'status': 'read'}}), 200);
      }
      return http.Response('{}', 404);
    });

    final controller = ChatController(
      apiService: ChatApiService(
        client: ApiClient(tokenStorage: TokenStorage(), httpClient: mockClient),
        baseUrl: 'http://127.0.0.1:8009/api/v1',
      ),
      reverbClient: reverb,
      canUseRemote: () => true,
      currentUserIdProvider: () => 'cust-me',
      seedFactory: () => const [],
    );

    await controller.syncInboxRemote();
    expect(controller.conversations.single.id, 'conv-ws-1');

    await controller.attachRoomRealtime('conv-ws-1');
    transport.incoming.add(jsonEncode({
      'event': 'pusher:connection_established',
      'data': jsonEncode({'socket_id': '123.456', 'activity_timeout': 30}),
    }));
    await Future<void>.delayed(Duration.zero);
    expect(transport.sentFrames.any((f) => f.contains('pusher:subscribe') && f.contains('chat.conv-ws-1')), isTrue);

    final sent = await controller.sendMessageRemote(
      conversationId: 'conv-ws-1',
      text: 'Halo via Reverb!',
    );
    expect(sent?.status, ChatDeliveryStatus.sent);

    // Simulate incoming Reverb broadcast event from partner
    transport.incoming.add(jsonEncode({
      'event': 'message.new',
      'channel': 'chat.conv-ws-1',
      'data': jsonEncode({
        'id': 'msg-push-99',
        'conversation_id': 'conv-ws-1',
        'sender_id': 'wrk-ws-1',
        'sender_entity_type': 'worker',
        'type': 'text',
        'body': 'Siap kak, 5 menit lagi sampai!',
        'status': 'sent',
        'created_at': '2026-12-07T09:21:00Z',
      }),
    }));
    await Future<void>.delayed(Duration.zero);

    final conv = controller.findConversation('conv-ws-1')!;
    expect(conv.messages.map((m) => m.id), containsAll(['msg-sent-ws', 'msg-push-99']));
    expect(conv.messages.last.isFromMe, isFalse);

    // Simulate read receipt status update pushed over Reverb
    transport.incoming.add(jsonEncode({
      'event': 'message.status_updated',
      'channel': 'chat.conv-ws-1',
      'data': jsonEncode({
        'conversation_id': 'conv-ws-1',
        'status': 'read',
        'message_ids': ['msg-sent-ws'],
      }),
    }));
    await Future<void>.delayed(Duration.zero);
    expect(
      controller.findConversation('conv-ws-1')!.messages.first.status,
      ChatDeliveryStatus.read,
    );

    await controller.detachRoomRealtime('conv-ws-1');
    controller.dispose();
  });

  test('Chat metadata & deep-link parser preserve thumbnailUrl for catalog_jasa and catalog_barang', () {
    final jasaFromWeb = mapContextMetadata({
      'type': 'catalog',
      'sub_type': 'catalog_jasa',
      'catalog_id': 'srv-1',
      'title': 'Cuci AC Split',
      'summary': 'Mitra: Mandiri Teknik',
      'price': 150000,
      'thumbnail': '/api/v1/service-media/sm-1',
      'action_url': '/services/srv-1',
    });
    expect(jasaFromWeb?.type, ChatContextType.catalogJasa);
    expect(jasaFromWeb?.targetId, 'srv-1');
    expect(
      jasaFromWeb?.thumbnailUrl,
      endsWith(':8004/api/v1/service-media/sm-1'),
    );
    expect(jasaFromWeb?.priceLabel, contains('150.000'));

    final parsedDeepLink = ChatController.parseContextFromParams({
      'contextType': 'catalog_barang',
      'contextId': 'prd-1',
      'contextTitle': 'Freon R32',
      'contextSubtitle': 'Toko: Glodok',
      'contextRoute': '/products/prd-1',
      'contextPrice': 'Rp285.000',
      'contextThumb': 'http://127.0.0.1:8003/api/v1/product-media/pm-1',
    });
    expect(parsedDeepLink?.type, ChatContextType.catalogBarang);
    expect(parsedDeepLink?.thumbnailUrl, 'http://127.0.0.1:8003/api/v1/product-media/pm-1');
  });
}
