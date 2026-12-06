import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/account/screens/customer_settings_screen.dart';
import 'package:servio_mobile/features/account/screens/profile_detail_screen.dart';
import 'package:servio_mobile/features/account/widgets/edit_profile_sheet.dart';
import 'package:servio_mobile/features/account/widgets/shopee_orders_shortcut_card.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/chat/controllers/chat_controller.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/notifications/controllers/customer_notification_controller.dart';
import 'package:servio_mobile/features/notifications/screens/customer_notifications_screen.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/models/order_hub_filters.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/shared/layouts/focused_page_scaffold.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_count_badge.dart';
import 'package:servio_mobile/shared/widgets/theme_switcher_tile.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
  List<String>? pushedRoutes,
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
    onGenerateRoute: (settings) {
      if (settings.name != null) pushedRoutes?.add(settings.name!);
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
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

  group('Phase 9 Task 5: Shopee Profil N1, Settings, Ubah Profil & Subpage Routes', () {
    testWidgets(
      'CustomerAccountHubTab renders gradient 3-icon header, removes ThemeSwitcherTile, shows semantic wells, and routes Solusi N1 + gear + avatar',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final account = AccountHubController();
        final pushed = <String>[];
        addTearDown(() {
          session.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            pushedRoutes: pushed,
            child: Scaffold(
              body: CustomerAccountHubTab(
                session: session,
                accountController: account,
                unreadNotifCount: 4,
                cartCount: 2,
                chatUnreadCount: 3,
                onLogin: () {},
                onRegister: () {},
                onLogout: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Gradient header exists outside GlassContainer and exposes 3 action buttons >= 48dp
        final gradientHeader = find.byWidgetPredicate((widget) {
          if (widget is Container && widget.decoration is BoxDecoration) {
            final box = widget.decoration! as BoxDecoration;
            return box.gradient == ServioColorTokens.spayGradient;
          }
          return false;
        });
        expect(gradientHeader, findsOneWidget);
        expect(find.byKey(const Key('profile_settings_btn')), findsOneWidget);
        expect(find.byTooltip('Pengaturan'), findsOneWidget);
        expect(find.byTooltip('Keranjang'), findsOneWidget);
        expect(find.byTooltip('Chat'), findsOneWidget);

        // Tap sizes are >= 48x48dp
        expect(
          tester.getSize(find.byKey(const Key('profile_settings_btn'))).width,
          greaterThanOrEqualTo(48),
        );
        expect(
          tester.getSize(find.byKey(const Key('profile_settings_btn'))).height,
          greaterThanOrEqualTo(48),
        );

        // ThemeSwitcherTile must NOT be present in CustomerAccountHubTab
        expect(find.byType(ThemeSwitcherTile), findsNothing);

        // NIK verification nudge is visible when user has no NIK
        expect(find.text('Lengkapi Profil & NIK 16 Digit'), findsOneWidget);

        // ShopeeOrdersShortcutCard renders 2-column grid (Pesanan Barang | Pesanan Jasa) with badges
        expect(find.byType(ShopeeOrdersShortcutCard), findsOneWidget);
        final productOrderCard = find.byKey(
          const Key('profile_orders_product_card'),
        );
        final serviceOrderCard = find.byKey(
          const Key('profile_orders_service_card'),
        );
        expect(productOrderCard, findsOneWidget);
        expect(serviceOrderCard, findsOneWidget);
        expect(find.text('Pesanan Barang'), findsOneWidget);
        expect(find.text('Pesanan Jasa'), findsOneWidget);
        expect(
          find.descendant(
            of: productOrderCard,
            matching: find.byType(ServioCountBadge),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: serviceOrderCard,
            matching: find.byType(ServioCountBadge),
          ),
          findsOneWidget,
        );
        final productRect = tester.getRect(productOrderCard);
        final serviceRect = tester.getRect(serviceOrderCard);
        expect(productRect.left, lessThan(serviceRect.left));
        expect(productRect.top, closeTo(serviceRect.top, 0.5));
        expect(productRect.height, closeTo(serviceRect.height, 0.5));

        // 2-column grid sections render equal-height paired cards for Wallet, Activity & Help
        expect(
          find.byKey(const Key('profile_wallet_protection_grid')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('profile_activity_settings_grid')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('profile_help_guide_grid')),
          findsOneWidget,
        );
        expect(find.text('S-Pay Refund'), findsOneWidget);
        expect(find.text('Servio Koin & Voucher'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('S-Pay Refund')).dy,
          closeTo(
            tester.getTopLeft(find.text('Servio Koin & Voucher')).dy,
            1.0,
          ),
        );
        expect(
          tester.getTopLeft(find.text('S-Pay Refund')).dx,
          lessThan(tester.getTopLeft(find.text('Servio Koin & Voucher')).dx),
        );
        await tester.scrollUntilVisible(
          find.text('Hubungi Kami'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Hubungi Kami'), findsOneWidget);

        // Tapping Pesanan Barang -> /orders?domain=product, Pesanan Jasa -> /orders?domain=service
        await tester.scrollUntilVisible(
          productOrderCard,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(productOrderCard);
        await tester.pumpAndSettle();
        await tester.tap(productOrderCard);
        await tester.pumpAndSettle();
        expect(
          pushed,
          contains(RouteNames.customerOrdersWith(domain: 'product')),
        );
        Navigator.of(
          tester.element(
            find.text(
              'Route: ${RouteNames.customerOrdersWith(domain: 'product')}',
            ),
          ),
        ).pop();
        await tester.pumpAndSettle();

        await tester.tap(serviceOrderCard);
        await tester.pumpAndSettle();
        expect(
          pushed,
          contains(RouteNames.customerOrdersWith(domain: 'service')),
        );
        Navigator.of(
          tester.element(
            find.text(
              'Route: ${RouteNames.customerOrdersWith(domain: 'service')}',
            ),
          ),
        ).pop();
        await tester.pumpAndSettle();

        // Solusi N1 notifications tile below orders shortcut shows unread badge
        final notifTile = find.byKey(const Key('profile_notifications_tile'));
        expect(notifTile, findsOneWidget);
        expect(find.text('Notifikasi & Info Terkini'), findsOneWidget);
        expect(
          find.descendant(
            of: notifTile,
            matching: find.byType(ServioCountBadge),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(of: notifTile, matching: find.text('4')),
          findsOneWidget,
        );

        // Scroll back to header before tapping top gear / avatar / cart / chat
        await tester.scrollUntilVisible(
          find.byKey(const Key('profile_settings_btn')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(
          find.byKey(const Key('profile_settings_btn')),
        );
        await tester.pumpAndSettle();

        // Tapping gear -> /settings
        await tester.tap(find.byKey(const Key('profile_settings_btn')));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.customerSettings));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.customerSettings}')),
        ).pop();
        await tester.pumpAndSettle();

        // Tapping avatar/name -> /profile
        await tester.tap(find.byKey(const Key('profile_header_edit_tap')));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.customerProfile));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.customerProfile}')),
        ).pop();
        await tester.pumpAndSettle();

        // Tapping Keranjang & Chat
        await tester.tap(find.byTooltip('Keranjang'));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.cart));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.cart}')),
        ).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Chat'));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.chat));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.chat}')),
        ).pop();
        await tester.pumpAndSettle();

        // Tapping Notifikasi Terbaru -> /notifications
        await tester.ensureVisible(notifTile);
        await tester.pumpAndSettle();
        await tester.tap(notifTile);
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.notifications));
      },
    );

    testWidgets(
      'CustomerPhase1ShellScreen passes unreadNotifCount, cartCount & chatUnreadCount to CustomerAccountHubTab',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final cart = CartController();
        final notif = CustomerNotificationController();
        final chat = ChatController();
        addTearDown(() {
          session.dispose();
          cart.dispose();
          notif.dispose();
          chat.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: CustomerPhase1ShellScreen(
              session: session,
              themeController: ThemeController(),
              cartController: cart,
              notificationController: notif,
              chatController: chat,
              initialTabIndex: 4,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final accountTab = tester.widget<CustomerAccountHubTab>(
          find.byType(CustomerAccountHubTab),
        );
        expect(accountTab.unreadNotifCount, notif.unreadCount);
        expect(accountTab.cartCount, cart.totalItemCount);
        expect(accountTab.chatUnreadCount, chat.totalUnreadCount);
      },
    );

    testWidgets(
      'CustomerSettingsScreen toggles ThemeController via settings_dark_mode_switch, biometric switch, routes & logout',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        var loggedOut = false;
        final pushed = <String>[];
        addTearDown(() {
          session.dispose();
          themeController.dispose();
        });

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: themeController,
            builder: (context, _) => _wrapTest(
              themeMode: themeController.themeMode,
              pushedRoutes: pushed,
              child: CustomerSettingsScreen(
                session: session,
                themeController: themeController,
                onLogout: () => loggedOut = true,
                onNavigateRoute: (route) => pushed.add(route),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pengaturan'), findsOneWidget);
        expect(find.text('Akun & Verifikasi'), findsOneWidget);
        expect(find.text('Tampilan & Preferensi'), findsOneWidget);
        expect(find.text('Keamanan'), findsOneWidget);

        final darkSwitchFinder = find.byKey(
          const Key('settings_dark_mode_switch'),
        );
        expect(darkSwitchFinder, findsOneWidget);
        expect(themeController.isDark, isFalse);

        await tester.tap(darkSwitchFinder);
        await tester.pumpAndSettle();
        expect(themeController.isDark, isTrue);
        expect(themeController.themeMode, ThemeMode.dark);

        await tester.tap(darkSwitchFinder);
        await tester.pumpAndSettle();
        expect(themeController.isDark, isFalse);
        expect(themeController.themeMode, ThemeMode.light);

        // Biometric switch simulated toggle + toast
        final bioSwitch = find.byKey(const Key('settings_biometric_switch'));
        await tester.scrollUntilVisible(
          bioSwitch,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(bioSwitch);
        await tester.pumpAndSettle();
        expect(find.textContaining('biometrik'), findsWidgets);
        FloatingToast.dismiss();

        // Navigation rows
        await tester.scrollUntilVisible(
          find.text('Pembayaran & Bantuan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Pembayaran & Bantuan'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Rekening Bank S-Pay'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Rekening Bank S-Pay'));
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.spay));

        // Logout button
        final logoutBtn = find.byKey(const Key('settings_logout_btn'));
        await tester.scrollUntilVisible(
          logoutBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(logoutBtn);
        await tester.pumpAndSettle();
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();
        expect(loggedOut, isTrue);
      },
    );

    testWidgets(
      'ProfileDetailScreen Ubah Profil shows centered avatar + Ubah pill and Shopee inline rows',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final location = LocationController();
        addTearDown(() {
          session.dispose();
          location.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ubah Profil'), findsOneWidget);
        expect(find.byKey(const ValueKey('profile_avatar_btn')), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('profile_avatar_btn')),
            matching: find.text('Ubah'),
          ),
          findsOneWidget,
        );

        // Shopee rows
        expect(find.text('Nama'), findsOneWidget);
        expect(find.text('Bio'), findsOneWidget);
        expect(find.text('Jenis Kelamin'), findsOneWidget);
        expect(find.text('Tanggal Lahir'), findsOneWidget);
        expect(find.text('NIK (16 Digit)'), findsOneWidget);
        expect(find.text('No. Handphone'), findsOneWidget);
        expect(find.text('Email'), findsOneWidget);

        // Tap Nama row -> opens EditProfileSheet and updates name + phone
        await tester.tap(find.byKey(const Key('profile_row_nama')));
        await tester.pumpAndSettle();
        expect(find.byType(EditProfileSheet), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('edit_profile_name_field')),
          'Rina Shopee',
        );
        await tester.enterText(
          find.byKey(const Key('edit_profile_phone_field')),
          '081299998888',
        );
        await tester.ensureVisible(find.text('Simpan Perubahan'));
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(session.currentUser?.name, 'Rina Shopee');
        expect(session.currentUser?.phone, '081299998888');
        expect(find.text('081299998888'), findsOneWidget);
      },
    );

    testWidgets(
      'OrdersHubTab(showScaffoldAppBar: true) and CustomerNotificationsScreen(showScaffoldAppBar: true) wrap in FocusedPageScaffold',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final ordersController = ServiceOrderController();
        final notifController = CustomerNotificationController();
        addTearDown(() {
          session.dispose();
          ordersController.dispose();
          notifController.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: OrdersHubTab(
              showScaffoldAppBar: true,
              session: session,
              serviceOrderController: ordersController,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FocusedPageScaffold), findsOneWidget);
        expect(find.text('Pesanan Saya'), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsOneWidget);

        await tester.pumpWidget(
          _wrapTest(
            child: CustomerNotificationsScreen(
              showScaffoldAppBar: true,
              session: session,
              controller: notifController,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(FocusedPageScaffold), findsOneWidget);
        expect(find.text('Notifikasi'), findsOneWidget);
        expect(find.text('Tandai Semua Dibaca'), findsOneWidget);
        expect(find.byTooltip('Kembali'), findsOneWidget);
      },
    );

    testWidgets(
      'ServioApp routes /smart-discovery -> tab 2, /account -> tab 4, /orders, /notifications, /settings + logout',
      (tester) async {
        final session = AppSessionController();
        await session.markOnboardingSeen();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
        });

        await tester.pumpWidget(
          ServioApp(
            sessionController: session,
            themeController: themeController,
          ),
        );
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();

        final nav = Navigator.of(
          tester.element(find.byType(CustomerPhase1ShellScreen)),
        );

        nav.pushNamed(RouteNames.smartDiscovery);
        await tester.pumpAndSettle();
        expect(find.byType(AiDiscoveryTab), findsOneWidget);

        nav.pushNamed(RouteNames.customerOrders);
        await tester.pumpAndSettle();
        expect(find.byType(OrdersHubTab), findsOneWidget);
        expect(find.byType(FocusedPageScaffold), findsOneWidget);
        expect(
          tester.widget<OrdersHubTab>(find.byType(OrdersHubTab)).initialDomain,
          OrderHubDomain.service,
        );
        nav.pop();
        await tester.pumpAndSettle();

        nav.pushNamed(RouteNames.customerOrdersWith(domain: 'product'));
        await tester.pumpAndSettle();
        expect(find.byType(OrdersHubTab), findsOneWidget);
        expect(
          tester.widget<OrdersHubTab>(find.byType(OrdersHubTab)).initialDomain,
          OrderHubDomain.product,
        );
        nav.pop();
        await tester.pumpAndSettle();

        nav.pushNamed(RouteNames.notifications);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
        expect(find.byType(FocusedPageScaffold), findsOneWidget);
        nav.pop();
        await tester.pumpAndSettle();

        nav.pushNamed(RouteNames.customerAccount);
        await tester.pumpAndSettle();
        expect(find.byType(CustomerAccountHubTab), findsOneWidget);

        await tester.tap(find.byKey(const Key('profile_settings_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(CustomerSettingsScreen), findsOneWidget);

        // Logout from CustomerSettingsScreen clears session and returns to LoginScreen
        final logoutBtn = find.byKey(const Key('settings_logout_btn'));
        await tester.scrollUntilVisible(
          logoutBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(logoutBtn);
        await tester.pumpAndSettle();
        await tester.tap(logoutBtn);
        await tester.pumpAndSettle();
        expect(session.isGuest, isTrue);
        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      '360px + 1.3x Light & Dark Mode zero overflow across Profil, Settings, Ubah Profil, Orders & Notifications',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        final account = AccountHubController();
        final location = LocationController();
        final ordersController = ServiceOrderController();
        final notifController = CustomerNotificationController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
          account.dispose();
          location.dispose();
          ordersController.dispose();
          notifController.dispose();
        });

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await themeController.setThemeMode(mode);
          final screens = <Widget>[
            Scaffold(
              body: CustomerAccountHubTab(
                session: session,
                accountController: account,
                unreadNotifCount: 5,
                cartCount: 3,
                chatUnreadCount: 2,
                onLogin: () {},
                onRegister: () {},
                onLogout: () {},
              ),
            ),
            CustomerSettingsScreen(
              session: session,
              themeController: themeController,
              onLogout: () {},
            ),
            ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
            OrdersHubTab(
              showScaffoldAppBar: true,
              session: session,
              serviceOrderController: ordersController,
            ),
            CustomerNotificationsScreen(
              showScaffoldAppBar: true,
              session: session,
              controller: notifController,
            ),
          ];

          for (final screen in screens) {
            await tester.pumpWidget(
              _wrapTest(
                themeMode: mode,
                textScale: 1.3,
                child: screen,
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Overflow on ${screen.runtimeType} in $mode',
            );
          }
        }
      },
    );
  });
}
