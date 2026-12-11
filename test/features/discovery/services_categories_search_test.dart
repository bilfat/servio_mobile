import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_categories_domains.dart';
import '../../fixtures/mock_services.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/discovery/models/discovery_filter_models.dart';
import 'package:servio_mobile/features/discovery/models/review_model.dart';
import 'package:servio_mobile/features/discovery/screens/categories_screen.dart';
import 'package:servio_mobile/features/discovery/screens/category_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/service_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/unified_search_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_domain_filter_strip.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_two_column_grid.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/provider_card.dart';
import 'package:servio_mobile/features/discovery/widgets/reviews_distribution_section.dart';
import 'package:servio_mobile/features/discovery/widgets/search_filter_sheet.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_city_coverage_box.dart';
import 'package:servio_mobile/features/discovery/widgets/service_filter_sheet.dart';
import 'package:servio_mobile/features/discovery/widgets/service_media_carousel.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';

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
    RouteFactory? onGenerateRoute,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        onGenerateRoute:
            onGenerateRoute ??
            (settings) {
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
        home: child,
      ),
    );
  }

  group('CategoriesScreen & CategoryDetailScreen', () {
    testWidgets(
      'displays 6 big domains, switches Jasa/Produk categories, and navigates to CategoryDetailScreen',
      (tester) async {
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            onGenerateRoute: (settings) {
              final path = RouteNames.extractPath(settings.name);
              if (path.startsWith('/categories/')) {
                final id = path.replaceFirst('/categories/', '');
                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => CategoryDetailScreen(catalogController: createSeededDiscoveryController(), 
                    categoryId: id,
                    locationController: locationController,
                    cartController: cartController,
                  ),
                );
              }
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => Scaffold(body: Text('Route: ${settings.name}')),
              );
            },
            child: CategoriesScreen(catalogController: createSeededDiscoveryController()),
          ),
        );
        await tester.pumpAndSettle();

        for (final domain in MockCategoriesDomains.bigDomains) {
          expect(find.text(domain.shortLabel), findsWidgets);
        }

        expect(find.text('Servis & Instalasi AC'), findsOneWidget);

        // Toggle to Produk categories
        await tester.tap(find.text('Suku Cadang & Produk'));
        await tester.pumpAndSettle();
        expect(find.text('Suku Cadang AC & Pendingin'), findsOneWidget);

        // Toggle back to Jasa and open Servis & Instalasi AC
        await tester.tap(find.text('Layanan Jasa'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Servis & Instalasi AC'));
        await tester.pumpAndSettle();

        expect(find.byType(CategoryDetailScreen), findsOneWidget);
        expect(find.text('Semua'), findsWidgets);
        expect(find.text('Cuci AC Split & Inverter'), findsOneWidget);
        expect(find.byType(ServiceCard), findsWidgets);

        // Filter by subcategory
        await tester.tap(find.text('Isi Freon & Perbaikan Bocor'));
        await tester.pumpAndSettle();
        expect(
          find.text('Perbaikan AC Tidak Dingin, Bocor & Isi Freon R32'),
          findsOneWidget,
        );

        // Switch to Produk tab inside CategoryDetailScreen (empty for cat-rep-ac -> EmptyStateView)
        await tester.tap(find.text('Produk').first);
        await tester.pumpAndSettle();
        expect(find.byType(EmptyStateView), findsOneWidget);
      },
    );
  });

  group('ServicesCatalogScreen & ServiceFilterSheet', () {
    testWidgets(
      'filters services using ServiceFilterSheet and shows EmptyStateView with reset when 0 matches',
      (tester) async {
        final locationController = createSeededLocationController();
        addTearDown(locationController.dispose);

        await tester.pumpWidget(
          wrapScreen(
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceCard), findsWidgets);

        // Open ServiceFilterSheet
        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ServiceFilterSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ServiceFilterSheet),
            matching: find.text('Panggil ke Rumah'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ServiceFilterSheet),
            matching: find.text('Datang ke Bengkel'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(ServiceFilterSheet),
            matching: find.text('Gratis Survei'),
          ),
          findsOneWidget,
        );

        // Select Datang ke Bengkel + Gratis Survei
        final workshopPill = find.descendant(
          of: find.byType(ServiceFilterSheet),
          matching: find.text('Datang ke Bengkel'),
        );
        await tester.ensureVisible(workshopPill);
        await tester.tap(workshopPill);
        await tester.pumpAndSettle();
        final gratisPill = find.descendant(
          of: find.byType(ServiceFilterSheet),
          matching: find.text('Gratis Survei'),
        );
        await tester.ensureVisible(gratisPill);
        await tester.tap(gratisPill);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.byType(ServiceFilterSheet), findsNothing);
        expect(find.byType(ServiceCard), findsWidgets);

        // Search a query that matches nothing -> EmptyStateView + Reset
        await tester.enterText(
          find.byType(TextFormField).first,
          'tidak-ada-layanan-xyz',
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyStateView), findsOneWidget);
        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.byType(ServiceCard), findsWidgets);
      },
    );

    testWidgets(
      'emits sort and subcategory badges and prunes child subcategory when removing parent category badge',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final locationController = createSeededLocationController();
        addTearDown(locationController.dispose);

        await tester.pumpWidget(
          wrapScreen(
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();

        // Select non-default sort + category + child subcategory
        final priceAscPill = find.descendant(
          of: find.byType(ServiceFilterSheet),
          matching: find.text('Harga Terendah'),
        );
        await tester.ensureVisible(priceAscPill);
        await tester.tap(priceAscPill);
        await tester.pumpAndSettle();

        final acCategoryPill = find.descendant(
          of: find.byType(ServiceFilterSheet),
          matching: find.text('Servis & Instalasi AC'),
        );
        await tester.ensureVisible(acCategoryPill);
        await tester.tap(acCategoryPill);
        await tester.pumpAndSettle();

        final subPill = find.descendant(
          of: find.byType(ServiceFilterSheet),
          matching: find.text('Cuci AC Split & Inverter'),
        );
        await tester.ensureVisible(subPill);
        await tester.tap(subPill);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        // Both sort, parent category, and child subcategory badges should appear
        expect(find.text('Harga Terendah ×'), findsOneWidget);
        expect(find.text('Servis & Instalasi AC ×'), findsOneWidget);
        expect(find.text('Cuci AC Split & Inverter ×'), findsOneWidget);

        // Removing parent category badge must prune child subcategory badge & filter
        final parentBadge = find.text('Servis & Instalasi AC ×');
        await tester.ensureVisible(parentBadge);
        await tester.tap(parentBadge);
        await tester.pumpAndSettle();

        expect(find.text('Servis & Instalasi AC ×'), findsNothing);
        expect(find.text('Cuci AC Split & Inverter ×'), findsNothing);
        // All services across categories are restored (not trapped by orphaned subcategory)
        expect(
          find.text(
            'Menampilkan ${MockServices.all.length} layanan terdekat',
          ),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Layanan Cek & Perbaikan Ban Kempes Darurat'),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        expect(
          find.text('Layanan Cek & Perbaikan Ban Kempes Darurat'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders 1|1 DiscoveryTwoColumnGrid without inline domain/sort strips and applies location draft only on Terapkan',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final locationController = createSeededLocationController();
        addTearDown(locationController.dispose);
        final initialCityCode = locationController.activeLocation.cityCode;

        await tester.pumpWidget(
          wrapScreen(
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byWidgetPredicate((w) => w is DiscoveryTwoColumnGrid),
          findsOneWidget,
        );
        expect(find.byType(DiscoveryDomainFilterStrip), findsNothing);
        expect(find.byKey(const ValueKey('services_sort_priceAsc')), findsNothing);

        // Open popup filter -> select Bandung draft -> cancel via back/close -> location unchanged
        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();
        final bandungChip = find.byKey(const ValueKey('filter_loc_city_BANDUNG'));
        await tester.ensureVisible(bandungChip);
        await tester.tap(bandungChip);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();
        expect(locationController.activeLocation.cityCode, initialCityCode);

        // Reopen -> select Bandung -> Terapkan -> active location updates
        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const ValueKey('filter_loc_city_BANDUNG')));
        await tester.tap(find.byKey(const ValueKey('filter_loc_city_BANDUNG')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();
        expect(locationController.activeLocation.cityCode, 'BANDUNG');
      },
    );

    testWidgets(
      'scopes subcategory filter per parent category and preserves selected category subcategories when previewing back',
      (tester) async {
        // 1) Engine check: cat-rep-ac (sub-ac-cuci only) + cat-rep-elektronik (no subs picked -> all items in cat-rep-elektronik included)
        const scopedCriteria = ServiceFilterCriteria(
          categoryIds: {'cat-rep-ac', 'cat-rep-elektronik'},
          subcategoryIds: {'sub-ac-cuci'},
        );
        final results = ServicesCatalogEngine.filterServices(
          query: '',
          criteria: scopedCriteria,
          sourceServices: MockServices.all,
          categories: MockCategoriesDomains.serviceCategories,
          distanceTo: (_) => 5.0,
        );
        expect(results.any((s) => s.subcategoryId == 'sub-ac-cuci'), isTrue);
        expect(results.any((s) => s.categoryId == 'cat-rep-elektronik'), isTrue);
        expect(results.any((s) => s.subcategoryId == 'sub-ac-isi-freon'), isFalse);

        // 2) Two-pane UI check: select cat-rep-ac + sub-ac-cuci -> tap cat-rep-elektronik -> tap cat-rep-ac back -> cat-rep-ac stays selected with sub-ac-cuci!
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final locationController = createSeededLocationController();
        addTearDown(locationController.dispose);
        await tester.pumpWidget(
          wrapScreen(
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();

        final catAc = find.byKey(const ValueKey('filter_cat_cat-rep-ac'));
        await tester.ensureVisible(catAc);
        await tester.tap(catAc);
        await tester.pumpAndSettle();

        final subCuci =
            find.byKey(const ValueKey('service_filter_sub_sub-ac-cuci'));
        await tester.ensureVisible(subCuci);
        await tester.tap(subCuci);
        await tester.pumpAndSettle();

        final catElek =
            find.byKey(const ValueKey('filter_cat_cat-rep-elektronik'));
        await tester.ensureVisible(catElek);
        await tester.tap(catElek);
        await tester.pumpAndSettle();

        // Tap already-selected non-previewed cat-rep-ac -> switches preview back without wiping sub-ac-cuci!
        await tester.ensureVisible(catAc);
        await tester.tap(catAc);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.text('Servis & Instalasi AC ×'), findsOneWidget);
        expect(find.text('Cuci AC Split & Inverter ×'), findsOneWidget);
        expect(find.text('Elektronik Rumah Tangga ×'), findsOneWidget);
      },
    );
  });

  group('ServiceDetailScreen (Coverage, SOP, Reviews, Guest Gate)', () {
    testWidgets(
      'shows out-of-coverage warning for srv-bandung-ac when JKT-SELATAN active, switches to Bandung, and gates Guest booking',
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

        final pushedRoutes = <String>[];

        await tester.pumpWidget(
          wrapScreen(
            pushedRoutes: pushedRoutes,
            child: ServiceDetailScreen(catalogController: createSeededDiscoveryController(), 
              serviceId: 'srv-bandung-ac',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ServiceMediaCarousel), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(ServiceCityCoverageBox),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ServiceCityCoverageBox), findsOneWidget);
        expect(find.text('Belum tersedia di kota ini'), findsOneWidget);

        // Sticky CTA should be disabled while out of coverage
        await tester.tap(find.text('Pesan Jasa Sekarang'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, isEmpty);

        // Switch coverage selector city to Bandung
        final dropdown = find.byKey(const ValueKey('city_coverage_dropdown'));
        await tester.ensureVisible(dropdown);
        await tester.tap(dropdown);
        await tester.pumpAndSettle();
        final bandungItem = find.text('Bandung').last;
        await tester.tap(bandungItem);
        await tester.pumpAndSettle();

        expect(find.text('Tersedia di Bandung'), findsOneWidget);

        // Now tap Pesan Jasa Sekarang as Guest -> opens Guest Login/Register Gate
        await tester.tap(find.text('Pesan Jasa Sekarang'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk untuk Memesan Jasa'), findsOneWidget);
        await tester.tap(find.text('Masuk Sekarang'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.login));
      },
    );

    testWidgets(
      'displays SOP, Garansi, related products, and filters ReviewsDistributionSection',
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

        await tester.pumpWidget(
          wrapScreen(
            pushedRoutes: pushedRoutes,
            child: ServiceDetailScreen(catalogController: createSeededDiscoveryController(), 
              serviceId: 'srv-cuci-ac',
              session: session,
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byType(ServiceCityCoverageBox),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Tersedia di Jakarta Selatan'), findsOneWidget);

        // Verify ReviewsDistributionSection sits strictly above bottom 1|1 Jasa Serupa & Sparepart Terkait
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
        final similarHeaderIdx = bodyColumn.children.indexWhere(
          (w) => w is Text && w.data == 'Jasa Serupa Lainnya',
        );
        final sparepartHeaderIdx = bodyColumn.children.indexWhere(
          (w) => w is Text && w.data == 'Sparepart Terkait',
        );
        expect(reviewsIdx, greaterThan(-1));
        expect(similarHeaderIdx, greaterThan(reviewsIdx));
        expect(sparepartHeaderIdx, greaterThan(similarHeaderIdx));

        // Scroll to SOP & Garansi
        await tester.scrollUntilVisible(
          find.text('SOP Pengerjaan'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('SOP Pengerjaan'), findsOneWidget);
        expect(find.text('Garansi Dingin & Bebas Bocor 30 Hari'), findsOneWidget);

        // Tap warranty row to inspect warranty sheet
        final warrantyRow = find.byKey(const ValueKey('service_detail_warranty_row'));
        await tester.ensureVisible(warrantyRow);
        await tester.tap(warrantyRow);
        await tester.pumpAndSettle();
        expect(find.text('Detail Garansi Layanan'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Scroll to ReviewsDistributionSection
        await tester.scrollUntilVisible(
          find.byType(ReviewsDistributionSection),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ReviewsDistributionSection), findsOneWidget);
        expect(find.text('Dian Pramesti'), findsOneWidget);

        // Related Jasa Serupa Lainnya & Sparepart Terkait sit BELOW ReviewsDistributionSection in 1|1 grids
        await tester.scrollUntilVisible(
          find.text('Jasa Serupa Lainnya'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Jasa Serupa Lainnya'), findsOneWidget);
        expect(find.byType(ServiceCard), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Sparepart Terkait'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text('Sparepart Terkait'), findsOneWidget);
        expect(find.byType(ProductCard), findsWidgets);
        expect(
          find.byWidgetPredicate((w) => w is DiscoveryTwoColumnGrid),
          findsWidgets,
        );

        // Scroll back up to filter ReviewsDistributionSection -> proves Reviews are strictly above related grids
        await tester.scrollUntilVisible(
          find.byType(ReviewsDistributionSection),
          -300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        // Filter to 1★ -> empty reviews for 1 star
        final oneStarPill = find.text('1★').last;
        await tester.ensureVisible(oneStarPill);
        await tester.tap(oneStarPill);
        await tester.pumpAndSettle();
        expect(find.text('Dian Pramesti'), findsNothing);

        // Back to Semua
        final allReviewsPill = find.text('Semua').last;
        await tester.ensureVisible(allReviewsPill);
        await tester.tap(allReviewsPill);
        await tester.pumpAndSettle();
        expect(find.text('Dian Pramesti'), findsOneWidget);

        // Sticky bar shows Toko + Chat + Pesan Jasa Sekarang
        expect(find.byKey(const ValueKey('service_detail_store_btn')), findsOneWidget);
        expect(find.byKey(const ValueKey('service_detail_chat_btn')), findsOneWidget);

        // Authenticated Customer taps Pesan Jasa Sekarang -> navigates to /bookings/new with query params
        await tester.tap(find.text('Pesan Jasa Sekarang'));
        await tester.pumpAndSettle();
        expect(
          pushedRoutes,
          contains(
            RouteNames.bookingsNewWith(
              serviceId: 'srv-cuci-ac',
              providerId: 'prv-sejuk-jaya',
              cityCode: 'JKT-SELATAN',
            ),
          ),
        );
      },
    );

    testWidgets(
      'ReviewsDistributionSection renders standalone 5->1 bars and official reply',
      (tester) async {
        const reviews = [
          ReviewItemModel(
            id: 'r1',
            authorName: 'Budi',
            rating: 5,
            comment: 'Mantap sekali',
            orderDateLabel: '01 Des 2026',
            reviewDateLabel: '02 Des 2026',
            replyText: 'Terima kasih Pak Budi',
            replyAuthor: 'Toko Resmi',
          ),
          ReviewItemModel(
            id: 'r2',
            authorName: 'Ani',
            rating: 4,
            comment: 'Bagus dan rapi',
            orderDateLabel: '03 Des 2026',
            reviewDateLabel: '03 Des 2026',
          ),
        ];

        int? selectedStar;
        await tester.pumpWidget(
          wrapScreen(
            child: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return ReviewsDistributionSection(
                      summary: RatingDistributionSummary.fromReviews(reviews),
                      reviews: reviews,
                      selectedRatingFilter: selectedStar,
                      onRatingFilterChanged: (star) =>
                          setState(() => selectedStar = star),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('4.5'), findsOneWidget);
        expect(find.text('Terima kasih Pak Budi'), findsOneWidget);

        await tester.tap(find.text('4★').last);
        await tester.pumpAndSettle();
        expect(find.text('Ani'), findsOneWidget);
        expect(find.text('Budi'), findsNothing);
      },
    );
  });

  group('UnifiedSearchScreen & SearchFilterSheet', () {
    testWidgets(
      'switches segmented tabs Semua|Jasa|Produk|Mitra and applies SearchFilterSheet price slider 50rb-3jt',
      (tester) async {
        final locationController = createSeededLocationController();
        final cartController = CartController();
        addTearDown(() {
          locationController.dispose();
          cartController.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: UnifiedSearchScreen(catalogController: createSeededDiscoveryController(), 
              locationController: locationController,
              cartController: cartController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Quick keyword suggestion tap
        await tester.tap(find.text('Freon R32'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byType(ProductCard),
          250,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsWidgets);

        // Clear search and test tabs
        await tester.tap(find.byKey(const ValueKey('unified_search_clear')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('search_tab_services')));
        await tester.pumpAndSettle();
        expect(find.byType(ServiceCard), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('search_tab_products')));
        await tester.pumpAndSettle();
        expect(find.byType(ProductCard), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('search_tab_providers')));
        await tester.pumpAndSettle();
        expect(find.byType(ProviderCard), findsWidgets);

        // Tapping Pesan Jasa on ProviderCard as Guest opens Guest booking gate
        await tester.tap(find.text('Pesan Jasa').first);
        await tester.pumpAndSettle();
        expect(find.text('Masuk untuk Memesan Jasa'), findsOneWidget);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Open SearchFilterSheet and verify RangeSlider 50rb - 3jt
        await tester.tap(find.byKey(const ValueKey('unified_search_filter')));
        await tester.pumpAndSettle();

        expect(find.byType(SearchFilterSheet), findsOneWidget);
        expect(find.byType(RangeSlider), findsOneWidget);
        expect(find.textContaining('Rp 50.000'), findsOneWidget);
        expect(find.textContaining('Rp 3.000.000'), findsOneWidget);

        // Filter by Automotive domain & apply
        await tester.tap(find.text('Otomotif'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.byType(SearchFilterSheet), findsNothing);

        // Search nonsense -> EmptyStateView
        await tester.enterText(
          find.byType(TextFormField).first,
          'zzz-tidak-ketemu-999',
        );
        await tester.pumpAndSettle();
        expect(find.byType(EmptyStateView), findsOneWidget);
      },
    );
  });

  group('360px + 1.3x TextScaler Dark Mode Zero Overflow', () {
    testWidgets(
      'renders all Task 5 screens with zero overflow at 360px width and 1.3x textScaler in Dark Mode',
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
          CategoriesScreen(catalogController: createSeededDiscoveryController()),
          CategoryDetailScreen(catalogController: createSeededDiscoveryController(), 
            categoryId: 'cat-rep-ac',
            locationController: locationController,
            cartController: cartController,
          ),
          ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
            locationController: locationController,
          ),
          ServiceDetailScreen(catalogController: createSeededDiscoveryController(), 
            serviceId: 'srv-cuci-ac',
            session: session,
            locationController: locationController,
            cartController: cartController,
          ),
          UnifiedSearchScreen(catalogController: createSeededDiscoveryController(), 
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

    testWidgets(
      'ServiceMediaCarousel image fallback & ServiceDetailScreen remote cold-start avoid overflow and premature not-found flash',
      (tester) async {
        final base = MockServices.all.first;
        await tester.pumpWidget(
          wrapScreen(
            theme: AppTheme.dark(),
            width: 360,
            textScale: 1.3,
            child: Scaffold(
              body: ServiceMediaCarousel(
                service: base,
                galleryUrls: const [
                  'http://127.0.0.1:8004/api/v1/service-media/sample-1',
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final detailGate = Completer<http.Response>();
        final client = MockClient((req) async {
          if (req.url.path.endsWith('/services/cold-srv-1')) {
            return detailGate.future;
          }
          return http.Response('{"success":true,"data":[]}', 200);
        });
        final catalog = DiscoveryCatalogController(
          apiService: DiscoveryApiService(httpClient: client),
          useRemoteApi: true,
        );
        addTearDown(() {
          catalog.dispose();
          client.close();
        });

        await tester.pumpWidget(
          wrapScreen(
            child: ServiceDetailScreen(
              serviceId: 'cold-srv-1',
              catalogController: catalog,
            ),
          ),
        );
        // Frame 1 before postFrameCallback completes: must show spinner, not EmptyStateView.
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Layanan Tidak Ditemukan'), findsNothing);

        detailGate.complete(
          http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'cold-srv-1',
                'display_name': 'Servis Dingin Live',
                'description': 'Deskripsi layanan',
                'pricing': {
                  'model': 'RANGE',
                  'min_price_idr': 100000,
                  'max_price_idr': 150000,
                },
                'survey': {
                  'requirement': 'OPTIONAL',
                  'fee_model': 'PAID',
                  'fee_idr': 25000,
                },
                'duration': {'min': 1, 'max': 2, 'unit': 'HOUR'},
                'gallery': [
                  {'url': '/api/v1/service-media/sample-1', 'is_primary': true},
                ],
                'provider': {
                  'organization_id': 'org-1',
                  'store_name': 'Mitra Test',
                  'office_city': 'Jakarta',
                  'latitude': -6.2,
                  'longitude': 106.8,
                },
              },
            }),
            200,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Servis Dingin Live'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
