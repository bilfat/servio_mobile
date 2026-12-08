import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_radius.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/customer_home/widgets/ai_promo_sandbox_card.dart';
import 'package:servio_mobile/features/customer_home/widgets/big_category_grid.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_wallet_loyalty_strip.dart';
import 'package:servio_mobile/features/discovery/screens/products_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/shared/layouts/worker_shell_scaffold.dart';
import 'package:servio_mobile/shared/widgets/worker_top_header.dart';
import 'package:servio_mobile/shared/widgets/fly_to_cart_overlay.dart';
import 'package:servio_mobile/shared/widgets/servio_count_badge.dart';
import 'package:servio_mobile/shared/widgets/shopee_top_header.dart';
import 'package:servio_mobile/shared/widgets/telegram_bottom_bar.dart';
import '../../fixtures/test_seeded_controllers.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 9 Task 3: 5-Tab AI-Center Shell & Dynamic 2-Icon Header', () {
    testWidgets(
      'CustomerShellScaffold exposes 5 tabs with spotlightIndex 2 and Profil unread dot (Solusi N1)',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final notifController = createSeededNotificationController();
        expect(notifController.unreadCount, greaterThan(0));

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: CustomerPhase1ShellScreen(locationController: createSeededLocationController(), catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
              session: session,
              themeController: ThemeController(),
              notificationController: notifController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final bottomBar = tester.widget<TelegramBottomBar>(
          find.byType(TelegramBottomBar),
        );
        expect(bottomBar.spotlightIndex, 2);
        expect(bottomBar.items.map((e) => e.label).toList(), <String>[
          'Beranda',
          'Jasa',
          'Tanya AI',
          'Produk',
          'Profil',
        ]);

        // Solusi N1: unread notifications trigger Profil red dot even when authenticated
        expect(bottomBar.items[4].showDot, isTrue);
        expect(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.byType(ServioCountBadge),
          ),
          findsOneWidget,
        );

        // When all notifications are marked read for authenticated user, Profil dot clears
        notifController.markAllRead();
        await tester.pumpAndSettle();
        final updatedBar = tester.widget<TelegramBottomBar>(
          find.byType(TelegramBottomBar),
        );
        expect(updatedBar.items[4].showDot, isFalse);

        // Center AI tab switches to index 2 and displays aiStudioGradient active highlight
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Tanya AI'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AiDiscoveryTab), findsOneWidget);

        final activeAiHighlight = find.descendant(
          of: find.byType(TelegramBottomBar),
          matching: find.byWidgetPredicate((widget) {
            if (widget is AnimatedContainer && widget.decoration is BoxDecoration) {
              final box = widget.decoration! as BoxDecoration;
              return box.gradient == ServioColorTokens.aiStudioGradient;
            }
            return false;
          }),
        );
        expect(activeAiHighlight, findsOneWidget);
      },
    );

    testWidgets(
      'WorkerShellScaffold uses Sidebar Drawer without TelegramBottomBar and renders all 5 menu items',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            home: WorkerShellScaffold(
              currentIndex: 0,
              onTabTap: (_) {},
              topHeader: WorkerTopHeader(
                pageTitle: 'Dashboard',
                isOnline: true,
                notifCount: 1,
                onToggleOnline: () {},
                onNotifTap: () {},
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );

        expect(find.byType(TelegramBottomBar), findsNothing);
        await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Dashboard'), findsWidgets);
        expect(find.text('Pekerjaan Saya'), findsOneWidget);
        expect(find.text('Chat Pelanggan'), findsOneWidget);
        expect(find.text('Bantuan & SOP'), findsOneWidget);
        expect(find.text('Profil & Portofolio'), findsOneWidget);
      },
    );

    testWidgets(
      'ShopeeTopHeader has strictly 2 right-side icons, shows on tabs 0/1/3, hides on tabs 2/4, and bounces on cartBounceTick',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              if (settings.name != null) {
                pushedRoutes.add(settings.name!);
              }
              return MaterialPageRoute<void>(
                builder: (_) => Scaffold(body: Text(settings.name ?? '')),
              );
            },
            home: CustomerPhase1ShellScreen(locationController: createSeededLocationController(), catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
              session: session,
              themeController: ThemeController(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab 0: Beranda -> ShopeeTopHeader visible with strictly 2 right-side icons (Keranjang & Chat)
        expect(find.byType(ShopeeTopHeader), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ShopeeTopHeader),
            matching: find.byTooltip('Keranjang'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ShopeeTopHeader),
            matching: find.byTooltip('Chat'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ShopeeTopHeader),
            matching: find.byIcon(PhosphorIconsRegular.bell),
          ),
          findsNothing,
        );

        final header = tester.widget<ShopeeTopHeader>(
          find.byType(ShopeeTopHeader),
        );
        expect(header.cartIconKey, isNotNull);
        expect(header.cartIconKey!.currentContext, isNotNull);
        expect(header.cartBounceListenable, same(FlyToCartOverlay.cartBounceTick));

        // Trigger cart bounce listenable cleanly
        FlyToCartOverlay.cartBounceTick.value++;
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        // Tab 1: Jasa -> embedded ServicesCatalogScreen + ShopeeTopHeader visible
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Jasa'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ServicesCatalogScreen), findsOneWidget);
        expect(find.byType(ShopeeTopHeader), findsOneWidget);
        expect(find.text('Katalog Jasa'), findsNothing);

        // Tab 2: Tanya AI -> AiDiscoveryTab + ShopeeTopHeader hidden
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Tanya AI'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AiDiscoveryTab), findsOneWidget);
        expect(find.byType(ShopeeTopHeader), findsNothing);

        // Tab 3: Produk -> embedded ProductsCatalogScreen + ShopeeTopHeader visible
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Produk'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProductsCatalogScreen), findsOneWidget);
        expect(find.byType(ShopeeTopHeader), findsOneWidget);
        expect(find.text('Katalog Produk'), findsNothing);

        // AI camera icon on header switches to Tab 2 (Tanya AI)
        await tester.tap(find.byTooltip('Diagnosa Kamera AI'));
        await tester.pumpAndSettle();
        expect(find.byType(AiDiscoveryTab), findsOneWidget);
        expect(find.byType(ShopeeTopHeader), findsNothing);

        // Tab 4: Profil -> CustomerAccountHubTab + ShopeeTopHeader hidden
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Profil'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CustomerAccountHubTab), findsOneWidget);
        expect(find.byType(ShopeeTopHeader), findsNothing);

        // Tab 0 onOpenOrdersTab routes to RouteNames.customerOrders
        await tester.tap(
          find.descendant(
            of: find.byType(TelegramBottomBar),
            matching: find.text('Beranda'),
          ),
        );
        await tester.pumpAndSettle();
        final homeTab = tester.widget<CustomerHomeTab>(
          find.byType(CustomerHomeTab),
        );
        homeTab.onOpenOrdersTab();
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.customerOrders));
      },
    );
  });

  group('Phase 9 Task 3: Banner-Free Home, Web S-Pay Card & 8 Colored Categories', () {
    testWidgets(
      'CustomerHomeTab omits AiPromoSandboxCard and renders Web S-Pay gradient card with spay_eye_toggle',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: CustomerHomeTab(catalogController: createSeededDiscoveryController(), spayWalletController: createSeededSPayWalletController(), serviceOrderController: createSeededServiceOrderController(), afterSalesController: createSeededAfterSalesController(), accountHubController: createSeededAccountHubController(), 
                session: session,
                locationController: createSeededLocationController(),
                cartController: CartController(),
                onOpenAiTab: () {},
                onOpenOrdersTab: () {},
                onOpenLocationPicker: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiPromoSandboxCard), findsNothing);
        expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
        expect(find.byType(BigCategoryGrid), findsOneWidget);

        // Verify S-Pay Web-style gradient card & inner escrow elements
        final spayHero = find.descendant(
          of: find.byType(HomeWalletLoyaltyStrip),
          matching: find.byWidgetPredicate((widget) {
            if (widget is Container && widget.decoration is BoxDecoration) {
              final box = widget.decoration! as BoxDecoration;
              return box.gradient == ServioColorTokens.spayGradient &&
                  box.borderRadius == AppRadius.heroAll;
            }
            return false;
          }),
        );
        expect(spayHero, findsOneWidget);

        expect(find.text('S-Pay Refund'), findsOneWidget);
        expect(find.text('Escrow Terproteksi'), findsOneWidget);
        expect(find.text('1. Titip Dana'), findsOneWidget);
        expect(find.text('2. SOP Kerja'), findsOneWidget);
        expect(find.text('3. Rilis/Refund'), findsOneWidget);
        expect(find.text('Mutasi S-Pay'), findsOneWidget);
        expect(find.text('Garansi'), findsOneWidget);
        expect(find.text('Rp 285.000'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('spay_eye_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Rp ••••••'), findsOneWidget);
        expect(find.text('Rp 285.000'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('spay_eye_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Rp 285.000'), findsOneWidget);
      },
    );

    for (final isDark in [false, true]) {
      testWidgets(
        'BigCategoryGrid resolves 8 distinct domain box colors (${isDark ? 'Dark' : 'Light'})',
        (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: BigCategoryGrid(
                    onDomainTap: (_) {},
                    onProductsTap: () {},
                    onAllCategoriesTap: () {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final tileContainers = tester.widgetList<Container>(
            find.descendant(
              of: find.byType(BigCategoryGrid),
              matching: find.byWidgetPredicate((widget) {
                if (widget is Container &&
                    widget.constraints?.minWidth == 48 &&
                    widget.constraints?.maxWidth == 48 &&
                    widget.decoration is BoxDecoration) {
                  return true;
                }
                return false;
              }),
            ),
          ).toList();

          expect(tileContainers.length, 8);
          final resolvedColors = isDark
              ? ServioColorTokens.dark
              : ServioColorTokens.light;
          const expectedKeys = <String>[
            'repair',
            'home',
            'cleaning',
            'maintenance',
            'environment',
            'automotive',
            'sparepart',
            'all',
          ];
          final seenPalettes = <String>{};
          for (var i = 0; i < expectedKeys.length; i++) {
            final expected = ServioDomainPalette.resolve(
              resolvedColors,
              expectedKeys[i],
            );
            final box = tileContainers[i].decoration! as BoxDecoration;
            final icon = tileContainers[i].child! as Icon;
            expect(box.color, expected.background);
            expect(icon.color, expected.foreground);
            seenPalettes.add(
              '${box.color?.toARGB32()}-${icon.color?.toARGB32()}-${box.border}',
            );
          }
          expect(seenPalettes.length, 8);
        },
      );
    }
  });

  group('Phase 9 Task 3: 360px + 1.3x Light & Dark Mode Zero Overflow', () {
    for (final isDark in [false, true]) {
      testWidgets(
        'CustomerPhase1ShellScreen 5 tabs render without overflow at 360px & 1.3x (${isDark ? 'Dark' : 'Light'})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 740);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final session = AppSessionController();
          await session.loginDemoRole(ServioRole.customer);

          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? AppTheme.dark() : AppTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(1.3),
                ),
                child: child!,
              ),
              home: CustomerPhase1ShellScreen(locationController: createSeededLocationController(), catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
                session: session,
                themeController: ThemeController(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          for (final label in <String>['Jasa', 'Tanya AI', 'Produk', 'Profil', 'Beranda']) {
            await tester.tap(
              find.descendant(
                of: find.byType(TelegramBottomBar),
                matching: find.text(label),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'Unexpected overflow/exception on tab $label (${isDark ? 'Dark' : 'Light'})',
            );
          }
        },
      );
    }
  });
}
