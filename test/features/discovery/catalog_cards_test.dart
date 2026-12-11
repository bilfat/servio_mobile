import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/constants/app_constants.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_products.dart';
import '../../fixtures/mock_providers_merchants.dart';
import '../../fixtures/mock_services.dart';
import 'package:servio_mobile/features/discovery/models/product_model.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';
import 'package:servio_mobile/features/discovery/models/storefront_model.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_two_column_grid.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/provider_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrapWithViewport({
    required Widget child,
    ThemeData? theme,
    double width = 360,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 800),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: SizedBox(width: width - 32, child: child),
          ),
        ),
      ),
    );
  }

  group('ServiceCard', () {
    testWidgets(
      'renders service details, survey badge, distance, tabular price, and handles tap',
      (tester) async {
        final service = MockServices.all.firstWhere(
          (s) => s.id == 'srv-perbaikan-ac',
        );
        var tapped = false;

        await tester.pumpWidget(
          wrapWithViewport(
            child: ServiceCard(
              service: service,
              distanceKm: 2.35,
              onTap: () => tapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(service.title), findsOneWidget);
        expect(find.textContaining(service.providerName), findsOneWidget);
        expect(find.textContaining(service.providerCity), findsOneWidget);
        expect(find.text(SurveyRequirement.required.badgeLabel), findsOneWidget);
        expect(find.text('2.4 km'), findsOneWidget);
        expect(find.textContaining('Rp 180.000'), findsOneWidget);

        final priceWidget = tester.widget<Text>(
          find.textContaining('Rp 180.000').first,
        );
        expect(
          priceWidget.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        await tester.tap(find.text(service.title));
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'renders zero overflow at 360px width with 1.3x textScaler in 2-column layout and dark theme',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final service1 = MockServices.all[0];
        final service2 = MockServices.all[1];

        await tester.pumpWidget(
          wrapWithViewport(
            theme: AppTheme.dark(),
            width: 360,
            textScale: 1.3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ServiceCard(
                    service: service1,
                    distanceKm: 0.45,
                    onTap: () {},
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ServiceCard(
                    service: service2,
                    distanceKm: 12.8,
                    onTap: () {},
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('450 m'), findsOneWidget);
        expect(find.text('13 km'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Verify badges and hero icon box do not overlap in 2-col 360px + 1.3x scale
        final firstCard = find.byType(ServiceCard).first;
        final warrantyRect = tester.getRect(
          find.descendant(
            of: firstCard,
            matching: find.ancestor(
              of: find.text('Garansi 30 Hr'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final distanceRect = tester.getRect(
          find.descendant(
            of: firstCard,
            matching: find.ancestor(
              of: find.text('450 m'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final domainRect = tester.getRect(
          find.descendant(
            of: firstCard,
            matching: find.ancestor(
              of: find.text('Repair'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final iconBoxRect = tester.getRect(
          find.descendant(
            of: firstCard,
            matching: find.byKey(const ValueKey('catalog_hero_icon_box')),
          ),
        );

        expect(warrantyRect.overlaps(distanceRect), isFalse);
        expect(warrantyRect.overlaps(iconBoxRect), isFalse);
        expect(distanceRect.overlaps(iconBoxRect), isFalse);
        expect(domainRect.overlaps(iconBoxRect), isFalse);
      },
    );

    testWidgets(
      'DiscoveryTwoColumnGrid aligns paired card heights and keeps odd trailing slot half-width',
      (tester) async {
        final threeServices = MockServices.all.take(3).toList();
        await tester.pumpWidget(
          wrapWithViewport(
            width: 360,
            child: DiscoveryTwoColumnGrid<ServiceItemModel>(
              entries: threeServices,
              itemBuilder: (s) => ServiceCard(
                service: s,
                distanceKm: 1.8,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceCard), findsNWidgets(3));
        final cards = find.byType(ServiceCard);
        final rect0 = tester.getRect(cards.at(0));
        final rect1 = tester.getRect(cards.at(1));
        final rect2 = tester.getRect(cards.at(2));

        expect(rect0.height, rect1.height);
        expect(rect2.width, closeTo(rect0.width, 1.0));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'renders remote image URL error fallback cleanly without RenderFlex overflow at 360px + 1.3x textScaler',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final base = MockServices.all.first;
        final withRemoteImg = ServiceItemModel(
          id: base.id,
          categoryId: base.categoryId,
          subcategoryId: base.subcategoryId,
          domainId: base.domainId,
          title: base.title,
          description: base.description,
          providerId: base.providerId,
          providerName: base.providerName,
          providerCity: base.providerCity,
          minPrice: base.minPrice,
          maxPrice: base.maxPrice,
          surveyFee: base.surveyFee,
          surveyRequirement: base.surveyRequirement,
          durationLabel: base.durationLabel,
          rating: base.rating,
          completedJobs: base.completedJobs,
          warrantyDays: 20,
          warrantyName: base.warrantyName,
          warrantyCoverage: base.warrantyCoverage,
          warrantyExclusions: base.warrantyExclusions,
          warrantyTerms: base.warrantyTerms,
          sopSteps: base.sopSteps,
          includedItems: base.includedItems,
          excludedItems: base.excludedItems,
          customerRequirements: base.customerRequirements,
          supportedCities: base.supportedCities,
          serviceModes: base.serviceModes,
          latitude: base.latitude,
          longitude: base.longitude,
          imageIconKey: 'http://127.0.0.1:8004/api/v1/service-media/sample',
        );

        await tester.pumpWidget(
          wrapWithViewport(
            width: 360,
            textScale: 1.3,
            child: DiscoveryTwoColumnGrid<ServiceItemModel>(
              entries: [withRemoteImg, withRemoteImg],
              itemBuilder: (s) => ServiceCard(
                service: s,
                distanceKm: 3.1,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('catalog_hero_icon_box')), findsNWidgets(2));
      },
    );
  });

  group('ProductCard', () {
    testWidgets(
      'renders price range, stock, merchant tap, distance, and triggers add to cart',
      (tester) async {
        final product = MockProducts.all.first;
        var tapped = false;
        var addedToCart = false;
        var merchantTapped = false;

        await tester.pumpWidget(
          wrapWithViewport(
            child: ProductCard(
              product: product,
              distanceKm: 3.2,
              onTap: () => tapped = true,
              onAddToCart: () => addedToCart = true,
              onMerchantTap: () => merchantTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(product.title), findsOneWidget);
        expect(find.text(product.merchantName), findsOneWidget);
        expect(find.text('3.2 km'), findsOneWidget);
        expect(find.textContaining('Rp 135.000'), findsOneWidget);
        expect(find.textContaining('Rp 420.000'), findsOneWidget);

        final priceWidget = tester.widget<Text>(
          find.textContaining('Rp 135.000').first,
        );
        expect(
          priceWidget.style?.fontFeatures,
          contains(const FontFeature.tabularFigures()),
        );

        await tester.tap(find.text(product.merchantName));
        expect(merchantTapped, isTrue);

        await tester.tap(find.byTooltip('+ Keranjang'));
        expect(addedToCart, isTrue);

        await tester.tap(find.text(product.title));
        expect(tapped, isTrue);
      },
    );

    testWidgets(
      'disables add-to-cart when out of stock or out of range',
      (tester) async {
        final base = MockProducts.all.first;
        final outOfStock = ProductItemModel(
          id: 'prd-empty',
          title: 'Produk Habis Test',
          brandName: base.brandName,
          categoryId: base.categoryId,
          subcategoryId: base.subcategoryId,
          merchantId: base.merchantId,
          merchantName: base.merchantName,
          merchantCity: base.merchantCity,
          description: base.description,
          specs: base.specs,
          variants: [
            ProductVariantModel(
              id: 'var-empty',
              name: 'Standar',
              price: 90000,
              stock: 0,
              sku: 'SKU-0',
              imageIndex: 0,
              compatibilities: const ['Universal'],
            ),
          ],
          media: base.media,
          warrantyDays: base.warrantyDays,
          warrantySummary: base.warrantySummary,
          rating: base.rating,
          reviewCount: base.reviewCount,
          soldCount: base.soldCount,
          maxDeliveryRadiusKm: base.maxDeliveryRadiusKm,
          latitude: base.latitude,
          longitude: base.longitude,
        );

        var outOfStockCartCalls = 0;
        var outOfRangeCartCalls = 0;

        await tester.pumpWidget(
          wrapWithViewport(
            child: Column(
              children: [
                ProductCard(
                  product: outOfStock,
                  distanceKm: 2.0,
                  onTap: () {},
                  onAddToCart: () => outOfStockCartCalls++,
                ),
                const SizedBox(height: 12),
                ProductCard(
                  product: base,
                  distanceKm: AppConstants.maxCoverageRadiusKm + 5,
                  onTap: () {},
                  onAddToCart: () => outOfRangeCartCalls++,
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Stok Habis'), findsOneWidget);
        expect(find.text('Di Luar Jangkauan'), findsOneWidget);

        final firstCartBtn = find.byTooltip('+ Keranjang').at(0);
        await tester.ensureVisible(firstCartBtn);
        await tester.tap(firstCartBtn);

        final secondCartBtn = find.byTooltip('+ Keranjang').at(1);
        await tester.ensureVisible(secondCartBtn);
        await tester.tap(secondCartBtn);
        await tester.pumpAndSettle();

        expect(outOfStockCartCalls, 0);
        expect(outOfRangeCartCalls, 0);
      },
    );

    testWidgets(
      'renders zero overflow at 360px width with 1.3x textScaler in 2-column grid',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final p1 = MockProducts.all[0];
        final p2 = MockProducts.all[1];

        await tester.pumpWidget(
          wrapWithViewport(
            width: 360,
            textScale: 1.3,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ProductCard(
                    product: p1,
                    distanceKm: 1.5,
                    onTap: () {},
                    onAddToCart: () {},
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ProductCard(
                    product: p2,
                    distanceKm: 95.0,
                    onTap: () {},
                    onAddToCart: () {},
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        final firstProductCard = find.byType(ProductCard).first;
        final stockRect = tester.getRect(
          find.descendant(
            of: firstProductCard,
            matching: find.ancestor(
              of: find.text('Stok Siap'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final distRect = tester.getRect(
          find.descendant(
            of: firstProductCard,
            matching: find.ancestor(
              of: find.text('1.5 km'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final domainRect = tester.getRect(
          find.descendant(
            of: firstProductCard,
            matching: find.ancestor(
              of: find.text('Repair'),
              matching: find.byType(StatusBadge),
            ),
          ),
        );
        final iconBoxRect = tester.getRect(
          find.descendant(
            of: firstProductCard,
            matching: find.byKey(const ValueKey('catalog_hero_icon_box')),
          ),
        );

        expect(stockRect.overlaps(distRect), isFalse);
        expect(stockRect.overlaps(iconBoxRect), isFalse);
        expect(distRect.overlaps(iconBoxRect), isFalse);
        expect(domainRect.overlaps(iconBoxRect), isFalse);
      },
    );
  });

  group('ProviderCard', () {
    testWidgets(
      'renders avatar, verified badge, specialty, stats, dual buttons, and handles 360px + 1.3x scale',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final provider = MockProvidersMerchants.providers.first;
        var viewedProfile = false;
        var booked = false;

        await tester.pumpWidget(
          wrapWithViewport(
            width: 360,
            textScale: 1.3,
            child: ProviderCard(
              provider: provider,
              distanceKm: 4.6,
              onViewProfile: () => viewedProfile = true,
              onBook: () => booked = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(provider.avatarInitials), findsOneWidget);
        expect(find.text(provider.name), findsOneWidget);
        expect(find.text('Mitra Terverifikasi'), findsOneWidget);
        expect(find.text(provider.specialties.first), findsOneWidget);
        expect(find.text('4.6 km'), findsOneWidget);
        expect(find.textContaining('${provider.completedJobs}'), findsOneWidget);

        await tester.tap(find.text('Lihat Profil'));
        await tester.tap(find.text('Pesan Jasa'));
        await tester.pumpAndSettle();

        expect(viewedProfile, isTrue);
        expect(booked, isTrue);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays Belum ada penilaian when rating is 0 or reviewCount is 0',
      (tester) async {
        const unratedProvider = ProviderStorefrontModel(
          id: 'prv-new',
          name: 'Mitra Baru Teknik',
          avatarInitials: 'MB',
          cityCode: 'JKT-SELATAN',
          city: 'Jakarta Selatan',
          address: 'Jl. Kemang No. 1',
          operatingHours: '08:00 - 17:00 WIB',
          rating: 0.0,
          reviewCount: 0,
          completedJobs: 0,
          workRadiusKm: 20.0,
          latitude: -6.26,
          longitude: 106.81,
          specialties: ['Cuci AC'],
          phoneDisplay: '+62 812-0000-1111',
          description: 'Mitra baru bergabung',
          domainIds: ['repair'],
        );

        await tester.pumpWidget(
          wrapWithViewport(
            child: ProviderCard(
              provider: unratedProvider,
              onViewProfile: () {},
              onBook: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum ada penilaian'), findsOneWidget);
      },
    );
  });
}
