import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/data/mock/mock_ai_diagnosis.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_guest_gate_card.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_structured_result_card.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_catalog_feed.dart';
import 'package:servio_mobile/features/discovery/screens/categories_screen.dart';
import 'package:servio_mobile/features/discovery/screens/category_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/service_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/unified_search_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FloatingToast.dismiss();
  });

  testWidgets(
    'ServioApp launches SplashScreen, transitions to Onboarding, and supports ThemeController switching',
    (tester) async {
      final themeController = ThemeController();
      final sessionController = AppSessionController();
      addTearDown(() {
        themeController.dispose();
        sessionController.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
        ),
      );

      expect(find.text('Servio'), findsOneWidget);
      expect(find.text('More Than Service, A Better Everyday.'), findsOneWidget);

      await themeController.setThemeMode(ThemeMode.dark);
      await tester.pump();
      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.dark);

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(
        find.text('Urusan Rumah & Kendaraan Beres Tanpa Ribet'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'ServioApp end-to-end Phase 2 navigation: Splash -> Onboarding -> Guest Home -> Categories/Detail/Search -> Customer Tanya AI',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final sessionController = AppSessionController();
      addTearDown(() {
        themeController.dispose();
        sessionController.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
        ),
      );

      // 1. Splash -> Onboarding
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // 2. Onboarding -> Guest Explore (Lewati)
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      // 3. Home -> Semua Kategori -> CategoryDetailScreen -> Back
      await tester.drag(find.byType(ListView).first, const Offset(0, -180));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua Kategori'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoriesScreen), findsOneWidget);

      final openCategoryBtn = find.text('Buka Kategori').first;
      await tester.scrollUntilVisible(
        openCategoryBtn,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(openCategoryBtn);
      await tester.pumpAndSettle();
      expect(find.byType(CategoryDetailScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 4. Home -> ServiceDetailScreen -> Back
      await tester.scrollUntilVisible(
        find.byType(HomeCatalogFeed),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(ServiceCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ServiceCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(ServiceDetailScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 5. Home -> ProductDetailScreen -> Back
      final productTab = find.text('Produk & Sparepart');
      await tester.scrollUntilVisible(
        productTab,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(productTab);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ProductCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailScreen), findsOneWidget);

      // Verify Guest sees Guest quick-city selector rather than saved addresses.
      await tester.scrollUntilVisible(
        find.text('Ubah Lokasi Pengiriman'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah Lokasi Pengiriman'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Kota Cakupan Cepat'), findsOneWidget);
      Navigator.of(tester.element(find.text('Pilih Kota Cakupan Cepat'))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 6. Home -> UnifiedSearchScreen -> Back
      await tester.tap(find.text('Cari servis AC, sparepart...'));
      await tester.pumpAndSettle();
      expect(find.byType(UnifiedSearchScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 7. Guest opens Tab Tanya AI -> sees Guest Gate, then logs in -> sees interactive Tanya AI
      await tester.tap(find.text('Tanya AI'));
      await tester.pumpAndSettle();
      expect(find.byType(AiDiscoveryTab), findsOneWidget);
      expect(find.byType(AiGuestGateCard), findsOneWidget);

      await sessionController.loginDemoRole(ServioRole.customer);
      await tester.pumpAndSettle();

      expect(find.byType(AiGuestGateCard), findsNothing);
      await tester.tap(find.text(MockAiDiagnosis.quickSymptomChips.first));
      await tester.pumpAndSettle();

      expect(find.byType(AiStructuredResultCard), findsOneWidget);
      expect(
        find.text('Pendingin Ruangan (AC Split / Inverter)'),
        findsWidgets,
      );

      // 8. Push /smart-discovery from CategoriesScreen -> shares AI state & pops cleanly to Beranda
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Semua Kategori'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua Kategori'));
      await tester.pumpAndSettle();
      expect(find.byType(CategoriesScreen), findsOneWidget);

      await tester.tap(find.text('Tanya Diagnosa AI'));
      await tester.pumpAndSettle();
      expect(find.byType(AiDiscoveryTab), findsOneWidget);
      expect(
        find.text('Pendingin Ruangan (AC Split / Inverter)'),
        findsWidgets,
      );

      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);
      expect(find.byType(CategoriesScreen), findsNothing);
    },
  );
}
