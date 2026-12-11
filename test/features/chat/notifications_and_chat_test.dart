import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/screens/chat_inbox_screen.dart';
import 'package:servio_mobile/features/chat/screens/chat_room_screen.dart';
import 'package:servio_mobile/features/chat/services/chat_api_service.dart';
import 'package:servio_mobile/features/chat/widgets/camera_capture_sheet.dart';
import 'package:servio_mobile/features/chat/widgets/chat_context_card.dart';
import 'package:servio_mobile/features/notifications/screens/customer_notifications_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('CustomerNotificationsScreen (CUST-22)', () {
    testWidgets(
      'filters by 4 pills, marks single & all read, and shows Guest gate when logged out',
      (tester) async {
        final session = AppSessionController();
        final notifController = createSeededNotificationController();
        addTearDown(() {
          session.dispose();
          notifController.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: CustomerNotificationsScreen(
                session: session,
                controller: notifController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Masuk untuk Lihat Notifikasi'), findsOneWidget);

        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        expect(find.text('Notifikasi'), findsOneWidget);
        expect(find.text('Tandai Semua Dibaca'), findsOneWidget);
        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Update Pesanan'), findsOneWidget);
        expect(find.text('Garansi & S-Pay'), findsOneWidget);
        expect(find.text('Perawatan & Promo'), findsOneWidget);

        await tester.tap(find.text('Garansi & S-Pay'));
        await tester.pumpAndSettle();
        expect(find.textContaining('SLA 72 Jam'), findsOneWidget);
        expect(find.textContaining('Diagnosa #SRV-2026-108'), findsNothing);

        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();
        expect(notifController.unreadCount, greaterThan(0));

        await tester.tap(find.text('Tandai Semua Dibaca'));
        await tester.pumpAndSettle();
        expect(notifController.unreadCount, 0);
      },
    );
  });

  group('ChatInboxScreen & ChatRoomScreen (CUST-23)', () {
    testWidgets(
      'filters inbox by search & category tabs, opens room, sends context card, quick chip, and camera capture',
      (tester) async {
        final chat = createSeededChatController();
        addTearDown(chat.dispose);

        await tester.pumpWidget(
          _wrapTest(
            child: ChatInboxScreen(controller: chat),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Obrolan Pelanggan'), findsOneWidget);
        expect(find.text('Live'), findsOneWidget);
        expect(find.text('Ahmad Teknisi'), findsOneWidget);
        expect(find.text('DinginPart Store'), findsOneWidget);

        await tester.tap(find.text('Katalog'));
        await tester.pumpAndSettle();
        expect(find.text('DinginPart Store'), findsOneWidget);
        expect(find.text('Ahmad Teknisi'), findsNothing);

        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('chat_inbox_search_field')),
          'Ahmad',
        );
        await tester.pumpAndSettle();
        expect(find.text('Ahmad Teknisi'), findsOneWidget);
        expect(find.text('DinginPart Store'), findsNothing);

        // Open ChatRoomScreen
        await tester.tap(find.text('Ahmad Teknisi'));
        await tester.pumpAndSettle();
        expect(find.byType(ChatRoomScreen), findsOneWidget);
        expect(find.textContaining('Jangan bagikan PIN/Password'), findsOneWidget);
        expect(find.byType(ChatContextCard), findsWidgets);

        // Send floating context card
        await tester.tap(find.text('Kirim Kartu Ini'));
        await tester.pumpAndSettle();
        expect(chat.findConversation('conv-order-104')!.pendingContext, isNull);

        // Tap quick reply chip + send
        await tester.tap(find.text('Apakah sudah dekat?'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Kirim pesan'));
        await tester.pumpAndSettle();
        expect(find.text('Apakah sudah dekat?'), findsWidgets);

        // Open CameraCaptureSheet -> switch lens -> capture -> retake -> capture -> use photo
        CameraCaptureSheet.debugImagePickerOverride = (_) async => (
          bytes: const [1, 2, 3, 4],
          name: 'kamera_depan_test.jpg',
        );
        addTearDown(() => CameraCaptureSheet.debugImagePickerOverride = null);
        await tester.tap(find.byTooltip('Kamera Langsung'));
        await tester.pumpAndSettle();
        expect(find.byType(CameraCaptureSheet), findsOneWidget);

        await tester.tap(find.byTooltip('Ganti Kamera'));
        await tester.pumpAndSettle();
        expect(find.text('Kamera Depan'), findsOneWidget);

        await tester.tap(find.text('Ambil Foto'));
        await tester.pumpAndSettle();
        expect(find.text('Foto Ulang'), findsOneWidget);
        expect(find.text('Gunakan Foto'), findsOneWidget);

        await tester.tap(find.text('Gunakan Foto'));
        await tester.pumpAndSettle();
        expect(find.byType(CameraCaptureSheet), findsNothing);
        expect(
          chat.findConversation('conv-order-104')!.messages.last.imageAssetOrLabel,
          isNotNull,
        );
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across Notifications, Chat Inbox, Room & Camera',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final notif = createSeededNotificationController();
        final chat = createSeededChatController();
        addTearDown(() {
          session.dispose();
          notif.dispose();
          chat.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            themeMode: ThemeMode.dark,
            textScale: 1.3,
            child: Scaffold(
              body: CustomerNotificationsScreen(
                session: session,
                controller: notif,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          _wrapTest(
            themeMode: ThemeMode.dark,
            textScale: 1.3,
            child: ChatInboxScreen(controller: chat),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Ahmad Teknisi'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.byTooltip('Kamera Langsung'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'ChatGalleryPickerSheet displays feedback when device gallery is unsupported or uploadMediaRemote fails',
      (tester) async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('chat-jwt');
        addTearDown(() => CameraCaptureSheet.debugImagePickerOverride = null);

        final mockHttp = MockClient((req) async {
          if (req.url.path.endsWith('/chat/upload-media')) {
            return http.Response(
              jsonEncode({'message': 'Upload media gagal'}),
              500,
            );
          }
          if (req.url.path.endsWith('/messages')) {
            return http.Response(jsonEncode({'data': {'messages': []}}), 200);
          }
          return http.Response(jsonEncode({'data': {}}), 200);
        });

        final seeded = createSeededChatController();
        final remoteChat = ChatController(
          seedFactory: () => List.of(seeded.conversations),
          apiService: ChatApiService(
            client: ApiClient(httpClient: mockHttp, tokenStorage: tokenStorage),
          ),
          canUseRemote: () => true,
          currentUserIdProvider: () => 'user-cust-1',
        );
        seeded.dispose();
        addTearDown(remoteChat.dispose);

        await tester.pumpWidget(
          _wrapTest(
            child: ChatRoomScreen(
              conversationId: 'conv-order-104',
              controller: remoteChat,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Galeri Foto'));
        await tester.pumpAndSettle();
        expect(find.byType(ChatGalleryPickerSheet), findsOneWidget);

        // 1. Unsupported device gallery -> warning toast, sheet stays open
        CameraCaptureSheet.debugImagePickerOverride = (_) async =>
            throw MissingPluginException('unsupported');
        final deviceGalleryInkWell = find.descendant(
          of: find.byKey(const Key('chat_pick_device_gallery_btn')),
          matching: find.byType(InkWell),
        );
        await tester.tap(deviceGalleryInkWell);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Galeri perangkat tidak tersedia'),
          findsOneWidget,
        );
        expect(find.byType(ChatGalleryPickerSheet), findsOneWidget);
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // 2. Upload fails -> error toast, sheet stays open, loading clears
        CameraCaptureSheet.debugImagePickerOverride = (_) async => (
          bytes: const [1, 2, 3],
          name: 'gagal.jpg',
        );
        await tester.tap(deviceGalleryInkWell);
        await tester.pumpAndSettle();
        expect(find.textContaining('Upload media gagal'), findsOneWidget);
        expect(find.byType(ChatGalleryPickerSheet), findsOneWidget);
        expect(find.text('Pilih dari Galeri Perangkat'), findsOneWidget);
        FloatingToast.dismiss();
      },
    );
  });
}
