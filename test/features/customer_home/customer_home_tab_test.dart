import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import '../../fixtures/mock_categories_domains.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/customer_home/widgets/active_order_banner.dart';
import 'package:servio_mobile/features/customer_home/widgets/ai_promo_sandbox_card.dart';
import 'package:servio_mobile/features/customer_home/widgets/big_category_grid.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_domain_chips.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_popular_services_carousel.dart';
import 'package:servio_mobile/features/customer_home/widgets/guest_home_hero_card.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_catalog_feed.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_wallet_loyalty_strip.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/provider_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/location/widgets/location_picker_sheet.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/shimmer_skeleton.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapTab({
    required AppSessionController session,
    required LocationController locationController,
    required CartController cartController,
    ThemeData? theme,
    double width = 390,
    double textScale = 1.0,
    List<String>? pushedRoutes,
    VoidCallback? onOpenAiTab,
    VoidCallback? onOpenOrdersTab,
    VoidCallback? onOpenLocationPicker,
    bool isFeedLoading = false,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        onGenerateRoute: (settings) {
          if (settings.name != null) {
            pushedRoutes?.add(settings.name!);
          }
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => Scaffold(
              body: Text('Route: ${settings.name ?? ''}'),
            ),
          );
        },
        home: Scaffold(
          body: CustomerHomeTab(catalogController: createSeededDiscoveryController(), spayWalletController: createSeededSPayWalletController(), serviceOrderController: createSeededServiceOrderController(), afterSalesController: createSeededAfterSalesController(), accountHubController: createSeededAccountHubController(), 
            session: session,
            locationController: locationController,
            cartController: cartController,
            onOpenAiTab: onOpenAiTab ?? () {},
            onOpenOrdersTab: onOpenOrdersTab ?? () {},
            onOpenLocationPicker: onOpenLocationPicker ?? () {},
            isFeedLoading: isFeedLoading,
          ),
        ),
      ),
    );
  }

  group('CustomerHomeTab - Guest vs Authenticated Customer', () {
    testWidgets(
      'renders GuestHomeHeroCard for Guest and hides wallet & active order banner',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        final pushedRoutes = <String>[];
        var aiOpened = false;

        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
            pushedRoutes: pushedRoutes,
            onOpenAiTab: () => aiOpened = true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GuestHomeHeroCard), findsOneWidget);
        expect(find.byType(HomeWalletLoyaltyStrip), findsNothing);
        expect(find.byType(ActiveOrderBanner), findsNothing);

        expect(find.text('Mode Tamu · Eksplorasi Katalog'), findsOneWidget);
        expect(find.text('Masuk / Daftar'), findsOneWidget);
        expect(find.text('Jelajahi Katalog'), findsOneWidget);
        expect(find.text('Coba Tanya AI'), findsOneWidget);

        await tester.tap(find.text('Coba Tanya AI'));
        await tester.pumpAndSettle();
        expect(aiOpened, isTrue);

        await tester.tap(find.text('Masuk / Daftar'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.login));
      },
    );

    testWidgets(
      'renders HomeWalletLoyaltyStrip with S-Pay eye toggle and ActiveOrderBanner for Authenticated Customer',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        final pushedRoutes = <String>[];
        var ordersOpened = false;

        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
            pushedRoutes: pushedRoutes,
            onOpenOrdersTab: () => ordersOpened = true,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(GuestHomeHeroCard), findsNothing);
        expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
        expect(find.byType(ActiveOrderBanner), findsOneWidget);

        // S-Pay balance displays with tabular figures
        final balanceFinder = find.text('Rp 285.000');
        expect(balanceFinder, findsOneWidget);
        final balanceText = tester.widget<Text>(balanceFinder);
        expect(
          balanceText.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        // Toggle eye masks and unmasks balance
        await tester.tap(find.byKey(const ValueKey('spay_eye_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Rp 285.000'), findsNothing);
        expect(find.text('Rp ••••••'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('spay_eye_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Rp 285.000'), findsOneWidget);

        // Active order banner tap opens orders tab
        await tester.tap(find.byType(ActiveOrderBanner));
        await tester.pumpAndSettle();
        expect(ordersOpened, isTrue);

        // Loyalty pill tap navigates to /loyalty
        await tester.tap(find.textContaining('Poin'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.loyalty));
      },
    );
  });

  group('HomeDomainChips, PopularServices & AiPromoSandboxCard', () {
    testWidgets(
      'displays scrollable domain chips (6 domains + Sparepart + Semua) and handles taps',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
            pushedRoutes: pushedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeDomainChips), findsOneWidget);
        expect(find.byType(BigCategoryGrid), findsNothing);
        expect(find.text('Repair & Teknis'), findsOneWidget);

        // Trailing chips live off-screen in the horizontal list.
        await tester.dragUntilVisible(
          find.text('Semua'),
          find.byType(HomeDomainChips),
          const Offset(-120, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sparepart'), findsOneWidget);
        expect(find.text('Semua'), findsOneWidget);

        await tester.dragUntilVisible(
          find.text('Repair & Teknis'),
          find.byType(HomeDomainChips),
          const Offset(120, 0),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Repair & Teknis'));
        await tester.pumpAndSettle();
        expect(
          pushedRoutes.last,
          RouteNames.searchWith(category: 'repair'),
        );
      },
    );

    testWidgets(
      'HomeDomainChips routes Sparepart to /products and Semua to /categories',
      (tester) async {
        final tappedDomains = <String>[];
        var productsTapped = false;
        var allCategoriesTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: HomeDomainChips(
                  onDomainTap: (domain) => tappedDomains.add(domain.id),
                  onProductsTap: () => productsTapped = true,
                  onAllCategoriesTap: () => allCategoriesTapped = true,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.dragUntilVisible(
          find.text('Semua'),
          find.byType(HomeDomainChips),
          const Offset(-120, 0),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sparepart'));
        await tester.tap(find.text('Semua'));
        await tester.pumpAndSettle();

        expect(productsTapped, isTrue);
        expect(allCategoriesTapped, isTrue);
      },
    );

    testWidgets(
      'CustomerHomeTab renders banner-free layout without AiPromoSandboxCard and shows domain chips above HomeCatalogFeed',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(AiPromoSandboxCard), findsNothing);
        expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
        expect(find.byType(HomeDomainChips), findsOneWidget);
        expect(find.byType(HomePopularServicesCarousel), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(HomeCatalogFeed),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(HomeCatalogFeed), findsOneWidget);
      },
    );
  });

  group('HomeCatalogFeed & Cart/Location Integration', () {
    testWidgets(
      'switches between Jasa Terdekat, Produk & Sparepart, and Teknisi Terpercaya and increments CartController',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(HomeCatalogFeed),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeCatalogFeed), findsOneWidget);
        expect(find.byType(ServiceCard), findsWidgets);

        // Switch to Produk & Sparepart
        final productTab = find.text('Produk & Sparepart');
        await tester.ensureVisible(productTab);
        await tester.tap(productTab);
        await tester.pumpAndSettle();

        expect(find.byType(ProductCard), findsWidgets);
        expect(cartController.totalItemCount, 0);

        final addCartButton = find.byTooltip('+ Keranjang').first;
        await tester.scrollUntilVisible(
          addCartButton,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(addCartButton);
        await tester.pumpAndSettle();

        expect(cartController.totalItemCount, 1);

        // Switch to Teknisi Terpercaya
        final providerTab = find.text('Teknisi Terpercaya');
        await tester.scrollUntilVisible(
          providerTab,
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(providerTab);
        await tester.pumpAndSettle();

        expect(find.byType(ProviderCard), findsWidgets);
      },
    );

    testWidgets(
      'shows ShimmerSkeleton when loading and EmptyStateView when location is outside 80 km coverage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        // First test loading shimmer
        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
            isFeedLoading: true,
          ),
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.byType(HomeCatalogFeed),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pump();
        expect(find.byType(ShimmerSkeleton), findsWidgets);

        // Move location far outside Jabodetabek/Bandung/Surabaya (Medan)
        locationController.addAddress(
          const SavedAddress(
            id: 'addr-medan-out',
            label: 'Medan',
            recipientName: 'Tester',
            phone: '081234567890',
            province: 'Sumatera Utara',
            city: 'Medan',
            district: 'Medan Baru',
            village: 'Babura',
            postalCode: '20154',
            streetAddress: 'Jl. Iskandar Muda No. 1',
            latitude: 3.5952,
            longitude: 98.6722,
            cityCode: 'MEDAN',
          ),
        );
        await tester.pumpWidget(
          wrapTab(
            session: session,
            locationController: locationController,
            cartController: cartController,
            isFeedLoading: false,
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(EmptyStateView),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateView), findsOneWidget);
        expect(find.text('Ganti Lokasi'), findsOneWidget);
      },
    );
  });

  group('CustomerPhase1ShellScreen Live Integration & Dark 360px + 1.3x', () {
    testWidgets(
      'opens LocationPickerSheet from header, updates header location, updates cart badge, and routes search',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final themeController = ThemeController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            onGenerateRoute: (settings) {
              if (settings.name != null) {
                pushedRoutes.add(settings.name!);
              }
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => Scaffold(
                  body: Text('Dest: ${settings.name}'),
                ),
              );
            },
            home: CustomerPhase1ShellScreen(catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
              session: session,
              themeController: themeController,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tap location in ShopeeTopHeader
        await tester.tap(find.text(locationController.activeLocation.label));
        await tester.pumpAndSettle();

        expect(find.byType(LocationPickerSheet), findsOneWidget);

        // Select Kantor (Jakarta Barat)
        await tester.tap(find.text('Kantor'));
        await tester.pumpAndSettle();

        expect(locationController.activeLocation.cityCode, 'JKT-BARAT');
        expect(
          find.text(locationController.activeLocation.label),
          findsOneWidget,
        );

        // Add product from feed and confirm header cart badge updates to 1
        final productTab = find.text('Produk & Sparepart');
        await tester.scrollUntilVisible(
          productTab,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(productTab);
        await tester.pumpAndSettle();

        final addBtn = find.byTooltip('+ Keranjang').first;
        await tester.scrollUntilVisible(
          addBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(addBtn);
        await tester.pumpAndSettle();

        expect(cartController.totalItemCount, 1);

        // Clear toast timer
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Home header is search-free by design: go to the Jasa tab, whose
        // header still carries the search pill, and confirm it opens /search.
        await tester.tap(find.text('Jasa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cari servis AC, sparepart...'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.search));
      },
    );

    testWidgets(
      'renders zero overflow at 360px width and 1.3x textScaler in Dark Mode for both Guest and Customer',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final session = AppSessionController();
        final themeController = ThemeController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          themeController.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 740),
              textScaler: TextScaler.linear(1.3),
            ),
            child: MaterialApp(
              theme: AppTheme.dark(),
              home: CustomerPhase1ShellScreen(catalogController: createSeededDiscoveryController(), serviceOrderController: createSeededServiceOrderController(), productOrderController: createSeededProductOrderController(), spayWalletController: createSeededSPayWalletController(), afterSalesController: createSeededAfterSalesController(), notificationController: createSeededNotificationController(), chatController: createSeededChatController(), accountHubController: createSeededAccountHubController(), aiController: createSeededAiController(thinkingDelay: Duration.zero), 
                session: session,
                themeController: themeController,
                locationController: locationController,
                cartController: cartController,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Switch to Customer role and test scroll + feed tabs + AI sandbox
        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final productTab = find.text('Produk & Sparepart');
        await tester.scrollUntilVisible(
          productTab,
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(productTab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final providerTab = find.text('Teknisi Terpercaya');
        await tester.ensureVisible(providerTab);
        await tester.tap(providerTab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
