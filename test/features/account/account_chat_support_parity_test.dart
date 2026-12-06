import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/screens/contact_us_screen.dart';
import 'package:servio_mobile/features/account/screens/faq_screen.dart';
import 'package:servio_mobile/features/account/screens/favorites_screen.dart';
import 'package:servio_mobile/features/account/screens/how_it_works_screen.dart';
import 'package:servio_mobile/features/account/screens/loyalty_wallet_screen.dart';
import 'package:servio_mobile/features/account/screens/maintenance_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/profile_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/recommendations_screen.dart';
import 'package:servio_mobile/features/account/screens/security_screen.dart';
import 'package:servio_mobile/features/account/screens/service_logbook_screen.dart';
import 'package:servio_mobile/features/account/screens/support_hub_screen.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/chat/models/chat_models.dart';
import 'package:servio_mobile/features/chat/screens/chat_room_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FloatingToast.dismiss();
  });

  Widget wrapTest(
    WidgetTester tester, {
    required Widget child,
    List<String>? pushedRoutes,
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
    double width = 390,
  }) {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        key: UniqueKey(),
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        onGenerateRoute: (settings) {
          if (settings.name != null) pushedRoutes?.add(settings.name!);
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              appBar: AppBar(title: Text(settings.name ?? '')),
              body: Text('Dest: ${settings.name}'),
            ),
          );
        },
        home: child,
      ),
    );
  }

  group('Phase 7 Task 7: Chat, Profile, Ecosystem & Support Parity', () {
    testWidgets(
      'ChatRoomScreen & ChatContextCard: photo preview, Phone dialog, 3-dot Options -> Mediation, Detail shortcut & dismissible safety banner',
      (tester) async {
        final chat = ChatController();
        final pushed = <String>[];
        addTearDown(chat.dispose);

        final convId = chat.openOrCreateConversation(
          partnerId: 'prv-test',
          partnerName: 'Bengkel Dingin Prima',
          partnerRole: ChatPartnerRole.provider,
          context: const ChatContextPayload(
            targetId: 'ord-109',
            type: ChatContextType.orderJasa,
            title: 'Cuci AC Split 1 PK',
            subtitle: 'Order ORD-109 · Jadwal Hari Ini',
            priceLabel: 'Rp 120.000',
            targetRoute: '/orders/ord-109',
          ),
        );

        await tester.pumpWidget(
          wrapTest(
            tester,
            pushedRoutes: pushed,
            child: ChatRoomScreen(
              conversationId: convId,
              controller: chat,
              onNavigateRoute: (r) => pushed.add(r),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServioPhotoPreviewArt), findsWidgets);
        expect(find.byKey(const ValueKey('chat_safety_notice_banner')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('chat_dismiss_safety_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('chat_safety_notice_banner')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('chat_header_detail_btn')));
        await tester.pumpAndSettle();
        expect(pushed, contains('/orders/ord-109'));

        await tester.tap(find.byKey(const ValueKey('chat_header_phone_btn')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Hubungi Bengkel Dingin Prima'), findsOneWidget);
        await tester.tap(find.text('Batal'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('chat_header_options_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Laporkan / Mediasi'));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.complaintDetail('disp-901')));
      },
    );

    testWidgets(
      'ProfileDetailScreen, EditProfileSheet & SecurityScreen: avatar picker, Account ID, e-KTP modal, birthdate picker, Google SSO toggle & confirm revoke',
      (tester) async {
        final session = AppSessionController();
        final location = LocationController();
        final account = AccountHubController();
        await session.loginDemoRole(ServioRole.customer);
        addTearDown(() {
          session.dispose();
          location.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          wrapTest(
            tester,
            child: ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('ID Akun'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('profile_avatar_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Foto Studio A'));
        await tester.pumpAndSettle();
        expect(session.currentUser?.avatarLabel, 'Foto Studio A');

        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        final ktpBtn = find.byKey(const ValueKey('profile_ktp_preview_btn'));
        await tester.ensureVisible(ktpBtn);
        await tester.pumpAndSettle();
        await tester.tap(ktpBtn);
        await tester.pumpAndSettle();
        expect(find.text('Dokumen Resmi e-KTP'), findsOneWidget);
        expect(find.byType(ServioPhotoPreviewArt), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        final editBtn = find.text('Edit Profil');
        await tester.scrollUntilVisible(
          editBtn,
          -150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(editBtn);
        await tester.pumpAndSettle();
        await tester.tap(editBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('edit_profile_birthdate_picker_btn')),
          findsOneWidget,
        );
        Navigator.of(
          tester.element(find.byKey(const Key('edit_profile_birthdate_picker_btn'))),
        ).pop();
        await tester.pumpAndSettle();

        // SecurityScreen: confirmation dialog & Google SSO toggle
        await tester.pumpWidget(
          wrapTest(
            tester,
            child: SecurityScreen(session: session, accountController: account),
          ),
        );
        await tester.pumpAndSettle();

        final ssoBtn = find.byKey(const Key('security_google_sso_toggle_btn'));
        await tester.scrollUntilVisible(
          ssoBtn,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(ssoBtn);
        await tester.pumpAndSettle();
        await tester.tap(ssoBtn);
        await tester.pumpAndSettle();
        expect(session.currentUser?.googleLinked, isTrue);

        final revokeAllBtn = find.text('Cabut Semua Sesi Lain');
        await tester.scrollUntilVisible(
          revokeAllBtn,
          -150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(revokeAllBtn);
        await tester.pumpAndSettle();
        await tester.tap(revokeAllBtn);
        await tester.pumpAndSettle();
        expect(find.text('Cabut Semua Sesi Lain?'), findsOneWidget);
        await tester.tap(find.text('Ya, Cabut'));
        await tester.pumpAndSettle();
        expect(account.deviceSessions.length, 1);
      },
    );

    testWidgets(
      'Ecosystem & Support parity: Maintenance ID/channels, Loyalty coin redeem, Logbook rebookOrderId, Favorites toast, Recommendations source, Support/FAQ/HowItWorks/ContactUs',
      (tester) async {
        final account = AccountHubController();
        final pushed = <String>[];
        addTearDown(account.dispose);

        // 1. MaintenanceDetailScreen: ID Aset + channels + custom snooze button
        await tester.pumpWidget(
          wrapTest(
            tester,
            child: MaintenanceDetailScreen(
              planId: account.maintenancePlans.first.id,
              controller: account,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('ID Aset: AST-'), findsOneWidget);
        expect(find.text('Pengingat via WhatsApp'), findsOneWidget);
        expect(find.text('Pengingat via Email'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('maintenance_custom_snooze_btn')),
          findsOneWidget,
        );

        // 2. LoyaltyWalletScreen: redeem 1000 points into voucher + domainRestriction
        await tester.pumpWidget(
          wrapTest(tester, child: LoyaltyWalletScreen(controller: account)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Semua Transaksi'), findsWidgets);
        await tester.tap(find.byKey(const ValueKey('loyalty_redeem_points_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tukar Sekarang'));
        await tester.pumpAndSettle();
        expect(account.loyaltyWallet.coins, 3250);
        expect(find.textContaining('TUKARPOIN'), findsOneWidget);

        // 3. ServiceLogbookScreen passes rebookOrderId
        await tester.pumpWidget(
          wrapTest(
            tester,
            pushedRoutes: pushed,
            child: ServiceLogbookScreen(controller: account),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Panggil Teknisi yang Sama').first);
        await tester.pumpAndSettle();
        expect(pushed.last, contains('rebookOrderId='));

        // 4. FavoritesScreen shows Home Service & empty state CTA
        await tester.pumpWidget(
          wrapTest(
            tester,
            pushedRoutes: pushed,
            child: FavoritesScreen(controller: account),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Home Service'), findsWidgets);

        // 5. RecommendationsScreen shows category badge & source=ai-advisor
        await tester.pumpWidget(
          wrapTest(
            tester,
            pushedRoutes: pushed,
            child: RecommendationsScreen(controller: account),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Perawatan Preventif'), findsWidgets);
        await tester.tap(find.text('Panggil Teknisi Sesuai Saran').first);
        await tester.pumpAndSettle();
        expect(pushed.last, contains('source=ai-advisor'));

        // 6. SupportHubScreen, FaqScreen, HowItWorksScreen, ContactUsScreen
        await tester.pumpWidget(
          wrapTest(tester, pushedRoutes: pushed, child: const SupportHubScreen()),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('support_channel_chat')), findsOneWidget);
        expect(find.byKey(const ValueKey('support_channel_mediation')), findsOneWidget);
        expect(find.byKey(const ValueKey('support_channel_call')), findsOneWidget);

        await tester.pumpWidget(
          wrapTest(tester, pushedRoutes: pushed, child: const FaqScreen()),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Garansi').first);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('faq_reset_filter_btn')), findsOneWidget);

        await tester.pumpWidget(
          wrapTest(tester, pushedRoutes: pushed, child: const HowItWorksScreen()),
        );
        await tester.pumpAndSettle();
        final exploreBtn = find.byKey(const ValueKey('how_it_works_explore_btn'));
        await tester.scrollUntilVisible(
          exploreBtn,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(exploreBtn);
        await tester.pumpAndSettle();
        await tester.tap(exploreBtn);
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.services));

        await tester.pumpWidget(
          wrapTest(
            tester,
            pushedRoutes: pushed,
            child: ContactUsScreen(controller: account),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('contact_phone_field')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('contact_channel_livechat_btn')),
          findsOneWidget,
        );
        final attachBtn = find.byKey(const ValueKey('contact_add_attachment_btn'));
        await tester.scrollUntilVisible(
          attachBtn,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(attachBtn);
        await tester.pumpAndSettle();
        await tester.tap(attachBtn);
        await tester.pumpAndSettle();
        expect(find.text('lampiran_tiket_1.jpg'), findsOneWidget);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode Zero Overflow across all Task 7 parity screens',
      (tester) async {
        final session = AppSessionController();
        final location = LocationController();
        final account = AccountHubController();
        final chat = ChatController();
        await session.loginDemoRole(ServioRole.customer);
        addTearDown(() {
          session.dispose();
          location.dispose();
          account.dispose();
          chat.dispose();
        });

        for (final screen in <Widget>[
          ChatRoomScreen(
            conversationId: chat.conversations.first.id,
            controller: chat,
          ),
          ProfileDetailScreen(session: session, locationController: location),
          SecurityScreen(session: session, accountController: account),
          MaintenanceDetailScreen(
            planId: account.maintenancePlans.first.id,
            controller: account,
          ),
          LoyaltyWalletScreen(controller: account),
          ServiceLogbookScreen(controller: account),
          FavoritesScreen(controller: account),
          RecommendationsScreen(controller: account),
          const SupportHubScreen(),
          const FaqScreen(),
          const HowItWorksScreen(),
          ContactUsScreen(controller: account),
        ]) {
          await tester.pumpWidget(
            wrapTest(
              tester,
              width: 360,
              textScale: 1.3,
              themeMode: ThemeMode.dark,
              child: screen,
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow detected on ${screen.runtimeType}',
          );
        }
      },
    );
  });
}
