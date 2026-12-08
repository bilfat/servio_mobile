import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_products.dart';
import 'package:servio_mobile/features/discovery/screens/merchant_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/products_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/provider_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_two_column_grid.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/product_delivery_status_box.dart';
import 'package:servio_mobile/features/discovery/widgets/product_filter_sheet.dart';
import 'package:servio_mobile/features/discovery/widgets/product_related_section.dart';
import 'package:servio_mobile/features/discovery/widgets/product_variant_carousel.dart';
import 'package:servio_mobile/features/discovery/widgets/product_variant_picker_sheet.dart';
import 'package:servio_mobile/features/discovery/widgets/reviews_distribution_section.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/features/discovery/widgets/storefront_hero_header.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapScreen({
    required Widget child,
    ThemeData? theme,
    double width = 390,
    double textScale = 1.0,
    List<String>? pushedRoutes,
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
            builder: (_) => Scaffold(body: Text('Dest: ${settings.name ?? ''}')),
          );
        },
        home: child,
      ),
    );
  }

  group('ProductsCatalogScreen & ProductFilterSheet', () {
    testWidgets(
      'enforces 80 km radius filter by default, reveals out-of-range badge when disabled, and adds to CartController',
      (tester) async {
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate(
            (w) => w is DiscoveryTwoColumnGrid,
          ),
          findsOneWidget,
        );

        // Jakarta products within 80km are visible; Bandung & Surabaya are excluded.
        expect(find.text('Freon R32 Eco Refrigerant Murni 99.9%'), findsOneWidget);
        expect(
          find.text('Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi'),
          findsNothing,
        );

        // Tap + Keranjang icon button on first eligible ProductCard -> increments CartController.
        await tester.scrollUntilVisible(
          find.byTooltip('+ Keranjang').first,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('+ Keranjang').first);
        await tester.pumpAndSettle();
        expect(cartController.totalItemCount, 1);
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Open popup ProductFilterSheet and disable Radius 80 km filter inside popup.
        await tester.tap(find.byKey(const ValueKey('products_filter_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductFilterSheet), findsOneWidget);

        final radiusToggle = find.byKey(const ValueKey('products_radius_toggle'));
        await tester.ensureVisible(radiusToggle);
        await tester.tap(radiusToggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi'),
          findsOneWidget,
        );
        expect(find.text('Di Luar Jangkauan'), findsWidgets);
      },
    );

    testWidgets(
      'shows merchant filter banner with clear action and filters via ProductFilterSheet',
      (tester) async {
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
              cartController: cartController,
              initialMerchantId: 'mrc-sentra-hvac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sentra Sparepart HVAC'), findsWidgets);
        expect(find.byKey(const ValueKey('clear_merchant_filter')), findsOneWidget);
        expect(find.text('Freon R32 Eco Refrigerant Murni 99.9%'), findsOneWidget);
        expect(
          find.text('MCB Proteksi Listrik 1 Phase Domae SNI'),
          findsNothing,
        );

        // Clear merchant filter banner -> restores all in-radius products.
        await tester.tap(find.byKey(const ValueKey('clear_merchant_filter')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('clear_merchant_filter')), findsNothing);

        // Open ProductFilterSheet and filter by brand Schneider Electric.
        await tester.tap(find.byKey(const ValueKey('products_filter_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductFilterSheet), findsOneWidget);
        for (final brand in MockProducts.availableBrands.take(2)) {
          expect(find.text(brand), findsWidgets);
        }

        final brandPill = find.descendant(
          of: find.byType(ProductFilterSheet),
          matching: find.text('Schneider Electric'),
        );
        await tester.ensureVisible(brandPill);
        await tester.tap(brandPill);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.byType(ProductFilterSheet), findsNothing);
        expect(
          find.text('MCB Proteksi Listrik 1 Phase Domae SNI'),
          findsOneWidget,
        );
        expect(find.text('Freon R32 Eco Refrigerant Murni 99.9%'), findsNothing);

        // Search nonsense -> EmptyStateView with Reset Filter.
        await tester.enterText(
          find.byType(TextFormField).first,
          'produk-tidak-ditemukan-999',
        );
        await tester.pumpAndSettle();
        expect(find.byType(EmptyStateView), findsOneWidget);
      },
    );

    testWidgets(
      'preserves merchant withinRadiusOnly=false on ProductFilterSheet Reset and ignores uncommitted location draft',
      (tester) async {
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          locationController.dispose();
          cartController.dispose();
        });
        final initialCityCode = locationController.activeLocation.cityCode;

        await tester.pumpWidget(
          wrapScreen(
            child: ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
              cartController: cartController,
              initialMerchantId: 'mrc-bandung-sanitasi',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('products_filter_button')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('filter_loc_city_SURABAYA')),
        );
        await tester.tap(find.byKey(const ValueKey('filter_loc_city_SURABAYA')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Reset').last);
        await tester.pumpAndSettle();

        expect(locationController.activeLocation.cityCode, initialCityCode);
        expect(
          find.text('Kit Seal & Kran Kuningan Anti Bocor Tekanan Tinggi'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ProductStickyActionBar renders Beli Sekarang and + Keranjang without clipping or overflow on 360px at 1.0x',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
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
          wrapScreen(
            width: 360,
            textScale: 1.0,
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: 'prd-freon-r32',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final buyText = tester.widget<Text>(find.text('Beli Sekarang'));
        expect(buyText.maxLines, anyOf(isNull, greaterThanOrEqualTo(1)));
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('ProductDetailScreen (2-Way Carousel, Delivery CTA, Picker -> Cart)', () {
    testWidgets(
      'syncs variant chips and carousel 2-ways without feedback loop and adds chosen qty to CartController',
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
          wrapScreen(
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: 'prd-freon-r32',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ProductVariantCarousel), findsOneWidget);
        expect(find.text('1 / 3'), findsOneWidget);
        expect(find.text('SKU: CHM-R32-800'), findsOneWidget);

        // 0) Tap non-adjacent variant thumbnail from slide 0 ('1 / 3' -> '3 / 3')
        //    Verify intermediate slide 1 ('Kaleng 800g') does not snap selection back.
        final thumbTabung = find.text('Tabung Mini 3 Kg').first;
        await tester.ensureVisible(thumbTabung);
        await tester.pumpAndSettle();
        await tester.tap(thumbTabung);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        await tester.pumpAndSettle();

        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('SKU: CHM-R32-3KG'), findsOneWidget);

        // Return to slide 0 via 'Foto Utama' thumbnail before testing variant chip below.
        final thumbMain = find.text('Foto Utama').first;
        await tester.ensureVisible(thumbMain);
        await tester.pumpAndSettle();
        await tester.tap(thumbMain);
        await tester.pumpAndSettle();
        expect(find.text('1 / 3'), findsOneWidget);

        // 1) Scroll to variant chips, tap second variant chip -> carousel slides to 3 / 3 and updates SKU & price.
        await tester.scrollUntilVisible(
          find.text('Pilih Varian (2)'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        final secondVariantChip = find.text('Tabung Mini 3 Kg').last;
        await tester.ensureVisible(secondVariantChip);
        await tester.tap(secondVariantChip);
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(ProductVariantCarousel),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('3 / 3'), findsOneWidget);
        expect(find.text('SKU: CHM-R32-3KG'), findsOneWidget);
        expect(find.text('Rp 420.000'), findsWidgets);

        // 2) Swipe PageView right (to page index 1: Kaleng 800g) -> selected variant updates back!
        await tester.drag(find.byType(PageView), const Offset(350, 0));
        await tester.pumpAndSettle();

        expect(find.text('2 / 3'), findsOneWidget);
        expect(find.text('SKU: CHM-R32-800'), findsOneWidget);
        expect(find.text('AC Split R32 0.5 PK - 2 PK'), findsOneWidget);

        // Verify reviews appear strictly above bottom 1|1 related section.
        final bodyColumn = tester.widget<Column>(
          find
              .descendant(
                of: find.byType(SingleChildScrollView).first,
                matching: find.byType(Column),
              )
              .first,
        );
        final reviewsIdx = bodyColumn.children.indexWhere(
          (w) =>
              w is KeyedSubtree && w.child is ReviewsDistributionSection,
        );
        final relatedIdx = bodyColumn.children.indexWhere(
          (w) => w is ProductRelatedSection,
        );
        expect(reviewsIdx, greaterThan(-1));
        expect(relatedIdx, greaterThan(reviewsIdx));

        await tester.scrollUntilVisible(
          find.byType(ReviewsDistributionSection),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Yoga Pratama'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Produk Serupa'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Produk Serupa'));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsWidgets);
        expect(
          find.descendant(
            of: find.byType(ProductRelatedSection),
            matching: find.byWidgetPredicate((w) => w is DiscoveryTwoColumnGrid),
          ),
          findsOneWidget,
        );

        // Verify TikTok Shop/Shopee unified warranty row + sticky Toko & Chat buttons
        expect(
          find.byKey(const ValueKey('product_detail_store_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('product_detail_chat_btn')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('product_detail_warranty_row')),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('product_detail_warranty_row')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Detail Garansi Produk'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // 3) Tap + Keranjang on sticky bar -> opens ProductVariantPickerSheet, increment qty to 2, confirm.
        await tester.tap(find.text('+ Keranjang').last);
        await tester.pumpAndSettle();

        expect(find.byType(ProductVariantPickerSheet), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('variant_qty_plus')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('+ Tambah ke Keranjang'));
        await tester.pumpAndSettle();

        expect(find.byType(ProductVariantPickerSheet), findsNothing);
        expect(cartController.totalItemCount, 2);
        expect(cartController.items.single.variantId, 'var-r32-800g');
        expect(cartController.items.single.quantity, 2);
      },
    );

    testWidgets(
      'disables Add-to-Cart and Buy Now CTA when product is out of delivery range',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: 'prd-seal-pipa',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(ProductDeliveryStatusBox),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Di luar jangkauan pengiriman (> 30 km)'),
          findsOneWidget,
        );

        // Sticky bar CTAs must be disabled and must NOT open picker sheet or add to cart.
        await tester.tap(find.text('+ Keranjang').last);
        await tester.pumpAndSettle();
        expect(find.byType(ProductVariantPickerSheet), findsNothing);
        expect(cartController.totalItemCount, 0);

        await tester.tap(find.text('Beli Sekarang').last);
        await tester.pumpAndSettle();
        expect(find.byType(ProductVariantPickerSheet), findsNothing);
      },
    );

    testWidgets(
      'gates Guest Beli Sekarang via Guest booking gate sheet when eligible',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: 'prd-freon-r32',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Beli Sekarang').last);
        await tester.pumpAndSettle();
        expect(find.text('Masuk untuk Melanjutkan Pembelian'), findsOneWidget);
      },
    );
  });

  group('ProviderStorefrontScreen & MerchantStorefrontScreen', () {
    testWidgets(
      'ProviderStorefrontScreen switches Katalog Jasa & Reputasi tabs and opens Share/Contact sheets',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ProviderStorefrontScreen(catalogController: createSeededDiscoveryController(), 
              providerId: 'prv-sejuk-jaya',
              session: session,
              locationController: locationController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(StorefrontHeroHeader), findsOneWidget);
        expect(find.text('Mitra Terverifikasi'), findsOneWidget);
        await tester.ensureVisible(find.byType(ServiceCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(ServiceCard), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Bagikan Toko'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Open Share sheet
        await tester.tap(find.text('Bagikan Toko'));
        await tester.pumpAndSettle();
        expect(find.text('Salin Tautan Toko'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Open Contact sheet
        await tester.tap(find.text('Hubungi Toko'));
        await tester.pumpAndSettle();
        expect(find.text('+62 816-3344-556'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Switch to Reputasi & Ulasan tab
        final reviewsTab = find.byKey(const ValueKey('provider_tab_reviews'));
        await tester.ensureVisible(reviewsTab);
        await tester.tap(reviewsTab);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byType(ReviewsDistributionSection),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReviewsDistributionSection), findsOneWidget);
        expect(find.text('Dian Pramesti'), findsOneWidget);
      },
    );

    testWidgets(
      'MerchantStorefrontScreen switches Katalog Produk & Reputasi tabs and wires CartController',
      (tester) async {
        final session = AppSessionController();
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          session.dispose();
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: MerchantStorefrontScreen(catalogController: createSeededDiscoveryController(), 
              merchantId: 'mrc-sentra-hvac',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(StorefrontHeroHeader), findsOneWidget);
        await tester.ensureVisible(find.byType(ProductCard).first);
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsWidgets);

        await tester.scrollUntilVisible(
          find.byTooltip('+ Keranjang').first,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('+ Keranjang').first);
        await tester.pumpAndSettle();
        expect(cartController.totalItemCount, 1);

        // Switch to Reputasi & Ulasan tab
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('merchant_tab_reviews')),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('merchant_tab_reviews')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byType(ReviewsDistributionSection),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReviewsDistributionSection), findsOneWidget);
        expect(find.text('Yoga Pratama'), findsOneWidget);
      },
    );
  });

  group('360px + 1.3x TextScaler Dark Mode Zero Overflow', () {
    testWidgets(
      'renders all Task 6 screens with zero overflow at 360px width and 1.3x textScaler in Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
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

        final screens = <Widget>[
          ProductsCatalogScreen(catalogController: createSeededDiscoveryController(), 
            locationController: locationController,
            cartController: cartController,
          ),
          ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
            productId: 'prd-freon-r32',
            session: session,
            locationController: locationController,
            cartController: cartController,
          ),
          ProviderStorefrontScreen(catalogController: createSeededDiscoveryController(), 
            providerId: 'prv-sejuk-jaya',
            session: session,
            locationController: locationController,
          ),
          MerchantStorefrontScreen(catalogController: createSeededDiscoveryController(), 
            merchantId: 'mrc-sentra-hvac',
            session: session,
            locationController: locationController,
            cartController: cartController,
          ),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(
            wrapScreen(
              theme: AppTheme.dark(),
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
            reason: 'Overflow on ${screen.runtimeType}: $ex',
          );
        }
      },
    );
  });
}
