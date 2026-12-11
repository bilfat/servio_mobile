import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/data/mock/mock_worker_sop_guide.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/chat/screens/chat_inbox_screen.dart';
import 'package:servio_mobile/features/chat/widgets/camera_capture_sheet.dart';
import 'package:servio_mobile/features/chat/widgets/chat_context_card.dart';
import 'package:servio_mobile/features/chat/widgets/chat_message_bubble.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_guide_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_profile_hub_screen.dart';
import 'package:servio_mobile/shared/layouts/worker_shell_scaffold.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('Phase 8 Task 7A — Worker Chat Parity', () {
    test('ChatController.forWorker supports deep-link creation, delivery ticks, and multi-photo', () {
      final controller = ChatController.forWorker();
      expect(controller.conversations.length, greaterThanOrEqualTo(3));

      final existingId = controller.openFromDeepLink({'roomId': 'wconv-cust-01'});
      expect(existingId, 'wconv-cust-01');

      final dynamicId = controller.openFromDeepLink({
        'partnerId': 'cust-deep-99',
        'partnerName': 'Pak Bambang Deep',
        'partnerRole': 'CUSTOMER',
        'organizationName': 'Tebet Barat',
        'contextType': 'ORDER_JASA',
        'contextId': 'ord-deep-99',
        'contextTitle': 'Perbaikan Kulkas 2 Pintu',
        'contextSubtitle': 'Kompresor panas · Jakarta Selatan',
        'contextPrice': 'Rp 350.000',
        'contextStatus': 'DIAGNOSING',
      });
      expect(dynamicId, isNotNull);
      final conv = controller.findConversation(dynamicId!)!;
      expect(conv.partnerName, 'Pak Bambang Deep');
      expect(conv.pendingContext?.type, ChatContextType.orderJasa);

      final msg = controller.sendMessage(
        conversationId: dynamicId,
        text: 'Saya dalam perjalanan.',
        senderName: 'Ahmad Teknisi',
        initialStatus: ChatDeliveryStatus.pending,
      )!;
      expect(msg.status, ChatDeliveryStatus.pending);

      controller.advanceDeliveryStatus(dynamicId, msg.id, ChatDeliveryStatus.sent);
      expect(
        controller.findConversation(dynamicId)!.messages.last.status,
        ChatDeliveryStatus.sent,
      );

      controller.advanceDeliveryStatus(dynamicId, msg.id, ChatDeliveryStatus.read);
      expect(
        controller.findConversation(dynamicId)!.messages.last.status,
        ChatDeliveryStatus.read,
      );

      final photos = controller.sendMultipleImages(
        conversationId: dynamicId,
        imageLabels: const ['foto_unit_1.jpg', 'foto_unit_2.jpg'],
        senderName: 'Ahmad Teknisi',
      );
      expect(photos.length, 2);
      expect(controller.findConversation(dynamicId)!.messages.length, 3);
    });

    testWidgets('ChatInboxScreen worker mode renders dual badge, context CTA & opens room + multi-photo', (tester) async {
      final controller = ChatController.forWorker();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) => MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route:${s.name}')),
          ),
          home: Scaffold(
            body: ChatInboxScreen(
              controller: controller,
              isWorkerMode: true,
              showBackButton: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pelanggan'), findsWidgets);
      expect(find.text('Bengkel Induk · Jakarta Selatan'), findsOneWidget);

      // Tap first worker conversation to open ChatRoomScreen
      await tester.tap(find.text('Ibu Rina Kartika'));
      await tester.pumpAndSettle();

      // Context card renders domain summary + domain CTA
      expect(find.byType(ChatContextCard), findsWidgets);
      expect(find.text(ChatContextType.orderJasa.defaultCtaLabel), findsWidgets);

      // Multi-photo gallery sheet
      await tester.tap(find.byTooltip('Galeri Foto'));
      await tester.pumpAndSettle();
      final sendMultiBtn = find.byKey(const Key('chat_send_multi_photos_btn'));
      expect(sendMultiBtn, findsOneWidget);
      await tester.ensureVisible(sendMultiBtn);
      await tester.pumpAndSettle();
      await tester.tap(sendMultiBtn);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      expect(find.byType(ChatMessageBubble), findsWidgets);

      // Deep-link auto-open with TECHNICIAN dual badge ('Teknisi Lapangan' + 'Naungan: ...')
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) => MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route:${s.name}')),
          ),
          home: Scaffold(
            body: ChatInboxScreen(
              key: const ValueKey('deep_link_inbox'),
              controller: ChatController.forWorker(),
              isWorkerMode: true,
              showBackButton: false,
              initialQueryParams: const {
                'partnerId': 'tech-peer-1',
                'partnerName': 'Budi Teknisi Rekan',
                'partnerRole': 'TECHNICIAN',
                'organizationName': 'PT Servio Mandiri Teknik',
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Teknisi Lapangan'), findsWidgets);
      expect(find.text('Naungan: PT Servio Mandiri Teknik'), findsWidgets);
    });
  });

  group('Phase 8 Task 7B — Worker Profile, Competency & GPS Telemetry', () {
    testWidgets('WorkerProfileHubScreen renders rating, email contact, avatar, schedule & 4 GPS states', (tester) async {
      final session = AppSessionController();
      await tester.runAsync(() => session.loginDemoRole(ServioRole.worker));
      final themeController = ThemeController();
      final workerController = WorkerPortalController();
      workerController.updateAvatar('ahmad_avatar.jpg');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WorkerProfileHubScreen(
              session: session,
              themeController: themeController,
              controller: workerController,
              onLogout: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('4.9'), findsWidgets);
      expect(find.text('Kontak WA & Email'), findsOneWidget);
      expect(find.textContaining(MockAuthUsers.demoWorkerEmail), findsOneWidget);
      expect(find.byType(ServioPhotoPreviewArt), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Tujuan Berbagi Lokasi:'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tujuan Berbagi Lokasi:'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Lokasi Terakhir'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Lokasi Terakhir'), findsOneWidget);

      final initialSchedule = workerController.workshopScheduleLabel;
      workerController.toggleAvailability();
      expect(workerController.workshopScheduleLabel, isNot(equals(initialSchedule)));

      for (final statusCode in const [
        'TRACKING_PENDING_PERMISSION',
        'TRACKING_PERMISSION_DENIED',
        'TRACKING_LOCATION_UNAVAILABLE',
        'TRACKING_ACTIVE',
      ]) {
        workerController.setGpsTrackingStatus(statusCode);
        await tester.pumpAndSettle();
        expect(workerController.gpsTelemetry.statusCode, statusCode);
      }
    });
  });

  group('Phase 8 Task 7C — Worker 4-Tab SOP Guide', () {
    testWidgets('WorkerGuideScreen renders Hero, search empty state, SOP context & Tab 3 Price/Presence/Blocking', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) => MaterialPageRoute(
            builder: (_) => Scaffold(body: Text('Route:${s.name}')),
          ),
          home: const WorkerGuideScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Tabs visible
      expect(find.text('8 Langkah SOP'), findsOneWidget);
      expect(find.text('Batasan Wewenang'), findsOneWidget);
      expect(find.text('Biaya & Sparepart'), findsOneWidget);
      expect(find.text('Garansi & Uang Aman'), findsOneWidget);

      // Step 1 expanded by default shows Simulasi Konteks Order Nyata + Dampak Sistem (Aftermath)
      expect(find.text('Simulasi Konteks Order Nyata'), findsWidgets);
      expect(find.text('Dampak Sistem (Aftermath)'), findsWidgets);

      // Expand all to verify Aturan Khusus on Step 5
      await tester.tap(find.text('Buka Semua'));
      await tester.pumpAndSettle();
      expect(find.text('Aturan Khusus'), findsWidgets);

      // Search non-existent keyword -> EmptyStateView + Reset Pencarian
      await tester.enterText(find.byKey(const Key('guide_sop_search_field')), 'zzz_no_match_999');
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsOneWidget);
      final resetSearchBtn = find.text('Reset Pencarian');
      await tester.ensureVisible(resetSearchBtn);
      await tester.pumpAndSettle();
      await tester.tap(resetSearchBtn);
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsNothing);

      // Switch to Tab 3 (Biaya & Sparepart) -> scroll back up first so tabs are visible
      final biayaTab = find.text('Biaya & Sparepart');
      await tester.scrollUntilVisible(
        biayaTab,
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(biayaTab);
      await tester.pumpAndSettle();
      expect(find.text(MockWorkerSopGuide.serviceBlockingRuleTitle), findsOneWidget);
      for (final mode in MockWorkerSopGuide.presenceModes) {
        expect(find.textContaining(mode.title), findsWidgets);
      }

      final jobsBtn = find.text('Daftar Pekerjaan');
      await tester.scrollUntilVisible(
        jobsBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(jobsBtn);
      await tester.pumpAndSettle();
      await tester.tap(jobsBtn);
      await tester.pumpAndSettle();
      expect(find.text('Route:${RouteNames.workerJobs}'), findsOneWidget);
    });
  });

  group('Phase 8 Task 7 — 360px Dark Mode Accessibility Overflow Gate', () {
    testWidgets('ChatInboxScreen, WorkerProfileHubScreen & WorkerGuideScreen zero overflow on 360px + 1.3x Dark', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Widget wrapDark(Widget child) {
        return MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, inner) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: inner!,
          ),
          home: child,
        );
      }

      await tester.pumpWidget(
        wrapDark(
          Scaffold(
            body: ChatInboxScreen(
              controller: ChatController.forWorker(),
              isWorkerMode: true,
              showBackButton: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final workerSession = AppSessionController();
      await tester.runAsync(
        () => workerSession.loginDemoRole(ServioRole.worker),
      );

      await tester.pumpWidget(
        wrapDark(
          Scaffold(
            body: WorkerProfileHubScreen(
              session: workerSession,
              themeController: ThemeController(),
              controller: WorkerPortalController(),
              onLogout: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(wrapDark(const WorkerGuideScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('CameraCaptureSheet uploads picked image bytes and WorkerShellScaffold drawer shows Provider Naungan', (tester) async {
      addTearDown(() => CameraCaptureSheet.debugImagePickerOverride = null);
      CameraCaptureSheet.debugImagePickerOverride = (source) async => (
        bytes: const <int>[1, 2, 3, 4, 5],
        name: 'chat_unit_foto.jpg',
      );

      String? uploadedResult;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  uploadedResult = await CameraCaptureSheet.show(
                    ctx,
                    onUploadBytes: (bytes, name) async =>
                        'https://cdn.servio.test/chat/${bytes.length}_$name',
                  );
                },
                child: const Text('Open Cam'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Cam'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat_camera_capture_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat_camera_use_btn')));
      await tester.pumpAndSettle();
      expect(uploadedResult, 'https://cdn.servio.test/chat/5_chat_unit_foto.jpg');

      final scaffoldKey = GlobalKey<ScaffoldState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WorkerShellScaffold(
            key: scaffoldKey,
            currentIndex: 0,
            onTabTap: (_) {},
            orgName: 'PT Dingin Sejahtera Abadi',
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () => Scaffold.of(ctx).openDrawer(),
                child: const Text('Open Drawer'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Drawer'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('worker_drawer_org_name')), findsOneWidget);
      expect(find.text('Naungan: PT Dingin Sejahtera Abadi'), findsOneWidget);
    });
  });
}
