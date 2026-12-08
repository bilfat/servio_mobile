import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_categories_domains.dart';
import '../../fixtures/mock_products.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_catalog_feed.dart';
import 'package:servio_mobile/features/discovery/screens/categories_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/products_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/unified_search_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/catalog_hero_visual.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_cart_action_button.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/provider_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/fly_to_cart_overlay.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FloatingToast.dismiss();
  });

  Widget wrapApp({
    required Widget child,
    ThemeData? theme,
    double width = 390,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: child,
      ),
    );
  }

  group('Phase 9 Task 4: Catalog Separation & Domain Palette Cohesion', () {
    test('CatalogHeroVisual.resolvePalette delegates to ServioDomainPalette across all 8 domains', () {
      for (final tokens in [ServioColorTokens.light, ServioColorTokens.dark]) {
        final seen = <String>{};
        for (final domainId in [
          'repair',
          'home',
          'cleaning',
          'maintenance',
          'environment',
          'automotive',
          'sparepart',
          'all',
        ]) {
          final resolved = ServioDomainPalette.resolve(tokens, domainId);
          final palette = CatalogHeroVisual.resolvePalette(tokens, domainId);
          expect(palette.start, resolved.background);
          expect(palette.accent, resolved.foreground);
          seen.add(
            '${palette.start.toARGB32()}-${palette.end.toARGB32()}-${palette.accent.toARGB32()}',
          );
        }
        expect(seen.length, 8);
      }
    });

    testWidgets(
      'ServicesCatalogScreen(embeddedInShell: true) vs ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), embeddedInShell: true) show distinct Jasa & Produk indicators',
      (tester) async {
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
        });

        await tester.pumpWidget(
          wrapApp(
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              embeddedInShell: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Layanan Teknisi Terverifikasi'), findsOneWidget);
        expect(find.text('Jasa'), findsOneWidget);
        expect(find.byType(ServiceCard), findsWidgets);
        expect(find.byType(ProductCard), findsNothing);
        expect(find.text('Suku Cadang & Peralatan Resmi'), findsNothing);

        await tester.pumpWidget(
          wrapApp(
            child: ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              cartController: cart,
              embeddedInShell: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Suku Cadang & Peralatan Resmi'), findsOneWidget);
        expect(find.text('Produk'), findsOneWidget);
        expect(find.byType(ProductCard), findsWidgets);
        expect(find.byType(ServiceCard), findsNothing);
        expect(find.text('Layanan Teknisi Terverifikasi'), findsNothing);
      },
    );

    testWidgets(
      'CategoriesScreen toggles Layanan Jasa vs Suku Cadang & Produk and filters by domain pills',
      (tester) async {
        await tester.pumpWidget(
          wrapApp(child: CategoriesScreen(catalogController: createSeededDiscoveryController())),
        );
        await tester.pumpAndSettle();

        expect(find.text('Layanan Jasa'), findsOneWidget);
        expect(find.text('Suku Cadang & Produk'), findsOneWidget);
        expect(find.text('Servis & Instalasi AC'), findsOneWidget);

        await tester.tap(
          find.byKey(const ValueKey('categories_master_produk')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Suku Cadang AC & Pendingin'), findsOneWidget);
        expect(find.text('Servis & Instalasi AC'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('categories_master_jasa')));
        await tester.pumpAndSettle();
        expect(find.text('Servis & Instalasi AC'), findsOneWidget);

        final automotivePill = find.byKey(
          const ValueKey('categories_domain_automotive'),
        );
        await tester.ensureVisible(automotivePill);
        await tester.tap(automotivePill);
        await tester.pumpAndSettle();
        expect(find.text('Servis & Instalasi AC'), findsNothing);
        expect(
          MockCategoriesDomains.serviceCategories
              .where((c) => c.domainId == 'automotive')
              .length,
          greaterThan(0),
        );
      },
    );

    testWidgets(
      'UnifiedSearchScreen filters across Semua, Jasa Teknisi, Barang & Sparepart, Mitra with active count & bounce Cart button',
      (tester) async {
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
        });

        await tester.pumpWidget(
          wrapApp(
            child: UnifiedSearchScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              cartController: cart,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Jasa Teknisi'), findsOneWidget);
        expect(find.text('Barang & Sparepart'), findsOneWidget);
        expect(find.text('Mitra'), findsOneWidget);
        expect(find.byType(DiscoveryCartActionButton), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('search_tab_services')));
        await tester.pumpAndSettle();
        expect(find.byType(ServiceCard), findsWidgets);
        expect(find.byType(ProductCard), findsNothing);
        expect(find.byType(ProviderCard), findsNothing);

        await tester.tap(find.byKey(const ValueKey('search_tab_products')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsWidgets);
        expect(find.byType(ServiceCard), findsNothing);
        expect(find.byType(ProviderCard), findsNothing);

        await tester.tap(find.byKey(const ValueKey('search_tab_providers')));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderCard), findsWidgets);
        expect(find.byType(ServiceCard), findsNothing);
        expect(find.byType(ProductCard), findsNothing);
      },
    );
  });

  group('Phase 9 Task 4: FlyToCartOverlay Wiring', () {
    testWidgets(
      'ProductCard launches FlyToCartOverlay into targetCartKey and increments cartBounceTick on tap',
      (tester) async {
        final product = MockProducts.all.first;
        final cartTargetKey = GlobalKey();
        var addedCount = 0;
        final initialTicks = FlyToCartOverlay.cartBounceTick.value;

        await tester.pumpWidget(
          wrapApp(
            child: Scaffold(
              appBar: AppBar(
                actions: [
                  DiscoveryCartActionButton(
                    cartKey: cartTargetKey,
                    count: addedCount,
                    onPressed: () {},
                  ),
                ],
              ),
              body: SingleChildScrollView(
                child: ProductCard(
                  product: product,
                  distanceKm: 1.5,
                  cartTargetKey: cartTargetKey,
                  onTap: () {},
                  onAddToCart: () => addedCount++,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('+ Keranjang'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 220));
        expect(addedCount, 1);

        await tester.pump(const Duration(milliseconds: 700));
        await tester.pumpAndSettle();
        expect(FlyToCartOverlay.cartBounceTick.value, initialTicks + 1);
      },
    );

    testWidgets(
      'HomeCatalogFeed passes cartTargetKey into ProductCard and launches FlyToCartOverlay',
      (tester) async {
        final location = createSeededLocationController();
        final cart = CartController();
        final cartTargetKey = GlobalKey();
        addTearDown(() {
          location.dispose();
          cart.dispose();
        });
        final initialTicks = FlyToCartOverlay.cartBounceTick.value;

        await tester.pumpWidget(
          wrapApp(
            child: Scaffold(
              appBar: AppBar(
                actions: [
                  DiscoveryCartActionButton(
                    cartKey: cartTargetKey,
                    count: 0,
                    onPressed: () {},
                  ),
                ],
              ),
              body: SingleChildScrollView(
                child: HomeCatalogFeed(catalogController: createSeededDiscoveryController(), 
                  locationController: location,
                  cartController: cart,
                  cartTargetKey: cartTargetKey,
                  onServiceTap: (_) {},
                  onProductTap: (_) {},
                  onProviderTap: (_) {},
                  onProviderBookTap: (_) {},
                  onMerchantTap: (_) {},
                  onViewAllTap: (_) {},
                  onChangeLocationTap: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Produk & Sparepart'));
        await tester.pumpAndSettle();

        final addBtn = find.byTooltip('+ Keranjang').first;
        await tester.ensureVisible(addBtn);
        await tester.tap(addBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 850));
        await tester.pumpAndSettle();

        expect(cart.totalItemCount, 1);
        expect(FlyToCartOverlay.cartBounceTick.value, initialTicks + 1);
      },
    );

    testWidgets(
      'ProductDetailScreen launches FlyToCartOverlay into _cartActionKey and updates cart badge + bounce tick',
      (tester) async {
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
        });
        final initialTicks = FlyToCartOverlay.cartBounceTick.value;

        await tester.pumpWidget(
          wrapApp(
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: MockProducts.all.first.id,
              session: session,
              locationController: location,
              cartController: cart,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(DiscoveryCartActionButton), findsOneWidget);

        await tester.tap(find.text('+ Keranjang').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('+ Tambah ke Keranjang'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 850));
        await tester.pumpAndSettle();

        expect(cart.totalItemCount, 1);
        expect(FlyToCartOverlay.cartBounceTick.value, initialTicks + 1);
        expect(
          find.descendant(
            of: find.byType(DiscoveryCartActionButton),
            matching: find.text('1'),
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('Phase 9 Task 4: 360px + 1.3x Light & Dark Mode Zero Overflow', () {
    for (final isDark in [false, true]) {
      testWidgets(
        'renders ServicesCatalog, ProductsCatalog, Categories, & UnifiedSearch with zero overflow at 360px + 1.3x (${isDark ? 'Dark' : 'Light'})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 740);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final session = AppSessionController();
          final location = createSeededLocationController();
          final cart = CartController();
          addTearDown(() {
            session.dispose();
            location.dispose();
            cart.dispose();
          });

          final screens = <Widget>[
            ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              embeddedInShell: true,
            ),
            ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              cartController: cart,
              embeddedInShell: true,
            ),
            CategoriesScreen(catalogController: createSeededDiscoveryController()),
            UnifiedSearchScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
              cartController: cart,
            ),
          ];

          for (final screen in screens) {
            await tester.pumpWidget(
              wrapApp(
                theme: isDark ? AppTheme.dark() : AppTheme.light(),
                width: 360,
                textScale: 1.3,
                child: screen,
              ),
            );
            await tester.pumpAndSettle();
            final ex = tester.takeException();
            expect(
              ex,
              isNull,
              reason:
                  'Overflow on ${screen.runtimeType} (${isDark ? 'Dark' : 'Light'}): $ex',
            );
          }
        },
      );
    }
  });
}
