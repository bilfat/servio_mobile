import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import '../../fixtures/mock_ai_diagnosis.dart';
import 'package:servio_mobile/features/ai_diagnosis/controllers/ai_diagnosis_controller.dart';
import 'package:servio_mobile/features/ai_diagnosis/models/ai_diagnosis_models.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_attachment_picker_bar.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_guest_gate_card.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_structured_result_card.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FloatingToast.dismiss();
  });

  Widget wrapTab({
    required WidgetTester tester,
    required AppSessionController session,
    AiDiagnosisController? controller,
    VoidCallback? onBackToHome,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        key: UniqueKey(),
        theme: theme ?? AppTheme.light(),
        onGenerateRoute: (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              body: Text('Dest: ${settings.name ?? ''}'),
            ),
          );
        },
        home: Scaffold(
          body: AiDiscoveryTab(catalogController: createSeededDiscoveryController(), 
            session: session,
            controller: controller,
            onBackToHome: onBackToHome,
          ),
        ),
      ),
    );
  }

  group('AiDiscoveryTab - Guest Gate', () {
    testWidgets(
      'displays AiGuestGateCard for Guest and navigates to login, catalog, or home',
      (tester) async {
        final session = AppSessionController();
        addTearDown(session.dispose);

        final pushedRoutes = <String>[];
        var backToHomeCalled = false;

        await tester.pumpWidget(
          wrapTab(
            tester: tester,
            session: session,
            pushedRoutes: pushedRoutes,
            onBackToHome: () => backToHomeCalled = true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiGuestGateCard), findsOneWidget);
        expect(find.byType(AiAttachmentPickerBar), findsNothing);
        expect(find.text('Masuk / Daftar Sekarang'), findsOneWidget);
        expect(find.text('Kembali ke Beranda'), findsOneWidget);
        expect(find.text('Jelajahi Katalog'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Kembali ke Beranda'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kembali ke Beranda'));
        await tester.pumpAndSettle();
        expect(backToHomeCalled, isTrue);

        await tester.scrollUntilVisible(
          find.text('Jelajahi Katalog'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jelajahi Katalog'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.services));

        // Re-pump to test Login CTA cleanly from tab root
        await tester.pumpWidget(
          wrapTab(
            tester: tester,
            session: session,
            pushedRoutes: pushedRoutes,
            onBackToHome: () => backToHomeCalled = true,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Masuk / Daftar Sekarang'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Masuk / Daftar Sekarang'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.login));
      },
    );
  });

  group('AiDiscoveryTab - Multimodal Attachments & Structured Diagnosis', () {
    testWidgets(
      'enforces max 8 attachments per turn with TabularFigures counter and blocks 9th',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = createSeededAiController(thinkingDelay: Duration.zero);
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          wrapTab(tester: tester, session: session, controller: controller),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiGuestGateCard), findsNothing);
        expect(find.byType(AiAttachmentPickerBar), findsOneWidget);

        final counterFinder = find.text('0 / 8');
        expect(counterFinder, findsOneWidget);
        final counterText = tester.widget<Text>(counterFinder);
        expect(
          counterText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Verify remove button has >= 48dp touch target and removes cleanly
        await tester.tap(find.byKey(const ValueKey('ai_add_photo_button')));
        await tester.pumpAndSettle();
        final firstAttId = controller.pendingAttachments.first.id;
        final removeFinder = find.byKey(ValueKey('remove_attachment_$firstAttId'));
        expect(removeFinder, findsOneWidget);
        final removeSize = tester.getSize(removeFinder);
        expect(removeSize.width, greaterThanOrEqualTo(48));
        expect(removeSize.height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(removeFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();
        expect(controller.pendingAttachments.length, 0);

        // Add 8 attachments across Foto, Video, and Audio
        for (var i = 0; i < 4; i++) {
          await tester.tap(find.byKey(const ValueKey('ai_add_photo_button')));
          await tester.pump();
        }
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byKey(const ValueKey('ai_add_video_button')));
          await tester.pump();
        }
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.byKey(const ValueKey('ai_add_audio_button')));
          await tester.pump();
        }
        await tester.pumpAndSettle();

        expect(controller.pendingAttachments.length, 8);
        expect(find.text('8 / 8'), findsOneWidget);

        // 9th attachment must be blocked with warning
        await tester.tap(find.byKey(const ValueKey('ai_add_photo_button')));
        await tester.pump();

        expect(controller.pendingAttachments.length, 8);
        expect(
          find.text('Maksimal ${MockAiDiagnosis.maxAttachmentsPerTurn} lampiran per pesan'),
          findsWidgets,
        );

        // Dismiss toast timer cleanly
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Send message with the 8 attachments
        await tester.enterText(
          find.byKey(const ValueKey('ai_composer_text_field')),
          'AC tidak dingin & menetes air',
        );
        await tester.tap(find.byKey(const ValueKey('ai_send_button')));
        await tester.pumpAndSettle();

        expect(controller.pendingAttachments, isEmpty);
        expect(find.text('0 / 8'), findsOneWidget);
        expect(find.byType(AiStructuredResultCard), findsOneWidget);
        expect(
          find.text('Pendingin Ruangan (AC Split / Inverter)'),
          findsWidgets,
        );
        expect(find.text('SEDANG'), findsOneWidget);
        expect(find.textContaining('8 lampiran visual'), findsOneWidget);
      },
    );

    testWidgets(
      'displays K3 safetyWarning and navigates when tapping recommended service or product',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = createSeededAiController(thinkingDelay: Duration.zero);
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          wrapTab(
            tester: tester,
            session: session,
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        // Tap quick symptom chip for MCB listrik
        final chipFinder = find.text(MockAiDiagnosis.quickSymptomChips[1]);
        await tester.scrollUntilVisible(
          chipFinder,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(chipFinder);
        await tester.pumpAndSettle();

        expect(find.text('TINGGI'), findsOneWidget);
        expect(find.text('Peringatan Keselamatan K3'), findsOneWidget);
        expect(
          find.textContaining('Jangan menyentuh panel MCB dengan tangan basah'),
          findsOneWidget,
        );

        final chatScrollable = find.descendant(
          of: find.byKey(const ValueKey('ai_chat_list')),
          matching: find.byType(Scrollable),
        );
        final serviceCta = find.byKey(const ValueKey('ai_rec_service_srv-listrik-mcb'));
        await tester.scrollUntilVisible(
          serviceCta,
          200,
          scrollable: chatScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(serviceCta);
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.serviceDetail('srv-listrik-mcb')));

        // Re-render tab and tap recommended product
        await tester.pumpWidget(
          wrapTab(
            tester: tester,
            session: session,
            controller: controller,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        final productCta = find.byKey(
          const ValueKey('ai_rec_product_prd-mcb-schneider'),
        );
        await tester.scrollUntilVisible(
          productCta,
          200,
          scrollable: find.descendant(
            of: find.byKey(const ValueKey('ai_chat_list')),
            matching: find.byType(Scrollable),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(productCta);
        await tester.pumpAndSettle();
        expect(
          pushedRoutes,
          contains(RouteNames.productDetail('prd-mcb-schneider')),
        );
      },
    );

    testWidgets(
      'preserves active AC device context on quick reply, toggles feedback votes, and resets via Konsultasi Baru',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final controller = createSeededAiController(thinkingDelay: Duration.zero);
        addTearDown(() {
          session.dispose();
          controller.dispose();
        });

        await tester.pumpWidget(
          wrapTab(tester: tester, session: session, controller: controller),
        );
        await tester.pumpAndSettle();

        // Start AC thread
        await tester.tap(find.text(MockAiDiagnosis.quickSymptomChips.first));
        await tester.pumpAndSettle();

        expect(
          controller.activeDeviceCategory,
          'Pendingin Ruangan (AC Split / Inverter)',
        );

        // Tap quick reply 'Ada bunga es di pipa tembaga' -> MUST stay AC!
        final quickReplyFinder = find.text('Ada bunga es di pipa tembaga');
        await tester.ensureVisible(quickReplyFinder);
        await tester.tap(quickReplyFinder);
        await tester.pumpAndSettle();

        expect(
          controller.activeDeviceCategory,
          'Pendingin Ruangan (AC Split / Inverter)',
        );
        final lastAssistantMsg = controller.messages.lastWhere(
          (m) => m.sender == AiChatSender.assistant,
        );
        expect(
          lastAssistantMsg.diagnosis?.deviceCategory,
          'Pendingin Ruangan (AC Split / Inverter)',
        );

        // Toggle feedback 👍 on, then off, then 👎 on
        final upButton = find
            .byKey(ValueKey('ai_feedback_up_${lastAssistantMsg.id}'));
        await tester.ensureVisible(upButton);
        await tester.tap(upButton);
        await tester.pumpAndSettle();
        expect(
          controller.messages
              .firstWhere((m) => m.id == lastAssistantMsg.id)
              .feedbackVote,
          AiFeedbackVote.up,
        );

        await tester.tap(upButton);
        await tester.pumpAndSettle();
        expect(
          controller.messages
              .firstWhere((m) => m.id == lastAssistantMsg.id)
              .feedbackVote,
          isNull,
        );

        final downButton = find
            .byKey(ValueKey('ai_feedback_down_${lastAssistantMsg.id}'));
        await tester.tap(downButton);
        await tester.pumpAndSettle();
        expect(
          controller.messages
              .firstWhere((m) => m.id == lastAssistantMsg.id)
              .feedbackVote,
          AiFeedbackVote.down,
        );

        // Tap Konsultasi Baru -> resets thread & context
        await tester.tap(find.text('Konsultasi Baru'));
        await tester.pumpAndSettle();

        expect(controller.activeDeviceCategory, isNull);
        expect(controller.messages.length, 1);
        expect(find.byType(AiStructuredResultCard), findsNothing);
      },
    );
  });

  group('AiDiscoveryTab inside CustomerPhase1ShellScreen - 360px Dark 1.3x', () {
    testWidgets(
      'renders zero overflow at 360px width and 1.3x textScaler in Dark Mode for Guest and Customer',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        final themeController = ThemeController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
        });

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 740),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: CustomerPhase1ShellScreen(locationController: createSeededLocationController(), catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
                session: session,
                themeController: themeController,
                initialTabIndex: 2,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiGuestGateCard), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Login as Customer and exercise chat + structured card at 360px 1.3x Dark
        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        expect(find.byType(AiAttachmentPickerBar), findsOneWidget);
        final err = tester.takeException();
        expect(err, isNull, reason: '$err');

        final mcbChip = find.text(MockAiDiagnosis.quickSymptomChips[1]);
        await tester.scrollUntilVisible(
          mcbChip,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(mcbChip);
        await tester.pumpAndSettle();
        expect(find.byType(AiStructuredResultCard), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'CustomerPhase1ShellScreen opens Tanya AI Tab 2 with prefilled query, preserves state across tabs, and disposes safely mid-thinking',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: CustomerPhase1ShellScreen(locationController: createSeededLocationController(), catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
              session: session,
              themeController: themeController,
              initialTabIndex: 2,
              initialAiQuery: 'AC kamar tidak dingin',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiDiscoveryTab), findsOneWidget);
        final composerTextField = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('ai_composer_text_field')),
            matching: find.byType(EditableText),
          ),
        );
        expect(composerTextField.controller.text, 'AC kamar tidak dingin');

        // Send prefilled query, switch to Beranda (Tab 0) and back to Tanya AI (Tab 2)
        await tester.tap(find.byKey(const ValueKey('ai_send_button')));
        await tester.pumpAndSettle();
        expect(find.byType(AiStructuredResultCard), findsOneWidget);
        expect(composerTextField.controller.text, isEmpty);

        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tanya AI').last);
        await tester.pumpAndSettle();

        // Conversation state persists and initialQuery is NOT re-injected
        expect(find.byType(AiStructuredResultCard), findsOneWidget);
        final revisitedComposer = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(const ValueKey('ai_composer_text_field')),
            matching: find.byType(EditableText),
          ),
        );
        expect(revisitedComposer.controller.text, isEmpty);

        // Also verify thinkingDelay controller cancels safely on reset & dispose mid-turn
        final timedController = createSeededAiController(
          thinkingDelay: const Duration(milliseconds: 500),
        );
        final resetFuture = timedController.sendMessage('AC bocor');
        expect(timedController.isThinking, isTrue);
        timedController.startNewConsultation();
        await resetFuture;
        expect(timedController.isThinking, isFalse);
        expect(timedController.messages.length, 1);

        final disposeFuture = timedController.sendMessage('AC bocor');
        expect(timedController.isThinking, isTrue);
        timedController.dispose();
        await disposeFuture;
      },
    );
  });
}
