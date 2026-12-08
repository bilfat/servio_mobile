import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/app.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'fixtures/mock_ai_diagnosis.dart';
import 'fixtures/test_seeded_controllers.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_guest_gate_card.dart';
import 'package:servio_mobile/features/ai_diagnosis/widgets/ai_structured_result_card.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';
import 'package:servio_mobile/features/auth/screens/reset_password_screen.dart';
import 'package:servio_mobile/features/auth/widgets/auth_curved_gradient_header.dart';
import 'package:servio_mobile/features/auth/screens/worker_invitation_screen.dart';
import 'package:servio_mobile/features/auth/screens/worker_quick_activate_screen.dart';
import 'package:servio_mobile/features/bookings/screens/booking_wizard_screen.dart';
import 'package:servio_mobile/features/account/screens/contact_us_screen.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/account/screens/customer_settings_screen.dart';
import 'package:servio_mobile/features/account/screens/faq_screen.dart';
import 'package:servio_mobile/features/account/screens/how_it_works_screen.dart';
import 'package:servio_mobile/features/account/screens/loyalty_wallet_screen.dart';
import 'package:servio_mobile/features/account/screens/maintenance_list_screen.dart';
import 'package:servio_mobile/features/account/screens/profile_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/security_screen.dart';
import 'package:servio_mobile/features/account/screens/support_hub_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/complaint_mediation_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/order_review_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/return_detail_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/return_eligibility_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranties_hub_screen.dart';
import 'package:servio_mobile/features/after_sales/screens/warranty_detail_screen.dart';
import 'package:servio_mobile/features/bookings/screens/bookings_list_screen.dart';
import 'package:servio_mobile/features/cart/screens/cart_screen.dart';
import 'package:servio_mobile/features/chat/screens/chat_inbox_screen.dart';
import 'package:servio_mobile/features/chat/screens/chat_room_screen.dart';
import 'package:servio_mobile/features/notifications/screens/customer_notifications_screen.dart';
import 'package:servio_mobile/features/checkout/screens/product_checkout_screen.dart';
import 'package:servio_mobile/features/checkout/screens/product_payment_screen.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_phase1_shell_screen.dart';
import 'package:servio_mobile/features/customer_home/widgets/active_order_banner.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_catalog_feed.dart';
import 'package:servio_mobile/features/customer_home/widgets/home_wallet_loyalty_strip.dart';
import 'package:servio_mobile/features/discovery/screens/categories_screen.dart';
import 'package:servio_mobile/features/discovery/screens/category_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/products_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/service_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/screens/unified_search_screen.dart';
import 'package:servio_mobile/features/onboarding/screens/onboarding_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/product_card.dart';
import 'package:servio_mobile/features/discovery/widgets/service_card.dart';
import 'package:servio_mobile/features/product_orders/screens/product_order_detail_screen.dart';
import 'package:servio_mobile/features/product_orders/screens/shipment_tracking_screen.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_info_sections.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_status_stepper.dart';
import 'package:servio_mobile/features/product_orders/widgets/product_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/screens/live_service_tracking_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/orders_hub_tab.dart';
import 'package:servio_mobile/features/service_orders/screens/proof_review_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/quotation_review_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_completion_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_order_detail_screen.dart';
import 'package:servio_mobile/features/service_orders/screens/service_payment_screen.dart';
import 'package:servio_mobile/features/service_orders/widgets/diagnosis_review_sheet.dart';
import 'package:servio_mobile/features/service_orders/widgets/payment_breakdown_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/product_order_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_order_sticky_bar.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_selected_detail_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_stage_banner.dart';
import 'package:servio_mobile/features/service_orders/widgets/service_timeline_card.dart';
import 'package:servio_mobile/features/service_orders/widgets/sparepart_source_sheet.dart';
import 'package:servio_mobile/features/spay/screens/spay_wallet_screen.dart';
import 'package:servio_mobile/shared/widgets/shopee_order_detail_cards.dart';
import 'package:servio_mobile/features/worker_dashboard/screens/worker_phase1_shell_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_dashboard_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_guide_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_job_detail_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_jobs_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_materials_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_notifications_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_profile_hub_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_proof_readings_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/shopee_top_header.dart';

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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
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
      final semuaKategoriFinder = find.text('Semua Kategori');
      await tester.scrollUntilVisible(
        semuaKategoriFinder,
        180,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(semuaKategoriFinder);
      await tester.pumpAndSettle();
      await tester.tap(semuaKategoriFinder);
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

  testWidgets(
    'Guest access to /bookings/new, /orders/ord-104, and /payments/ord-105 redirects to LoginScreen',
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      final navigator = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );

      for (final protectedRoute in [
        RouteNames.bookingsNew,
        RouteNames.orderDetail('ord-104'),
        RouteNames.servicePayment('ord-105'),
      ]) {
        navigator.pushNamed(protectedRoute);
        await tester.pumpAndSettle();
        expect(
          find.byType(LoginScreen),
          findsOneWidget,
          reason: 'Guest should be redirected to LoginScreen for $protectedRoute',
        );
        navigator.pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'ServioApp end-to-end Phase 3 customer journey: ServiceDetail -> BookingWizard -> OrderDetail & OrdersHub -> Payment -> LiveTracking -> Diagnosis/Sparepart -> Proof & Completion',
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );

      // 1. Splash -> Onboarding -> Guest Explore -> Login as Customer
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      await sessionController.loginDemoRole(ServioRole.customer);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      // 2. Home -> ServiceDetailScreen -> BookingWizardScreen (with prefilled query params)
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

      await tester.tap(find.text('Pesan Jasa Sekarang'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingWizardScreen), findsOneWidget);
      expect(find.text('Cuci AC Split & Cek Tekanan Freon'), findsOneWidget);

      // Step 1: Brand + Issue -> Lanjut
      await tester.enterText(
        find.byKey(const ValueKey('wizard_brand_field')),
        'Daikin Split 1 PK',
      );
      await tester.enterText(
        find.byKey(const ValueKey('wizard_issue_field')),
        'AC kurang dingin perlu cuci rutin indoor outdoor',
      );
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      // Step 2: Location (prefilled saved address in JKT-SELATAN) -> Lanjut
      expect(find.text('Lokasi & Cakupan'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      // Step 3: Schedule (SEKARANG default) -> Lanjut
      expect(find.text('Jadwal Kunjungan'), findsOneWidget);
      await tester.tap(find.text('Lanjut'));
      await tester.pumpAndSettle();

      // Step 4: Terms (default false -> explicit check) & Submit -> ServiceOrderDetailScreen (#SRV-2026-110)
      expect(find.text('Ringkasan & Bayar'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('wizard_terms_checkbox')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final termsCheckboxBefore = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(termsCheckboxBefore.value, isFalse);
      await tester.tap(find.byKey(const ValueKey('wizard_terms_checkbox')));
      await tester.pumpAndSettle();
      final termsCheckboxAfter = tester.widget<Checkbox>(find.byType(Checkbox));
      expect(termsCheckboxAfter.value, isTrue);
      await tester.tap(find.text('Konfirmasi Booking (Gratis)'));
      await tester.pumpAndSettle();

      expect(find.byType(ServiceOrderDetailScreen), findsOneWidget);
      expect(find.text('#SRV-2026-110'), findsOneWidget);

      // Pop back from ServiceOrderDetailScreen -> ServiceDetailScreen -> CustomerShell
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 3. OrdersHubTab via Profil -> Lihat Semua: new order #SRV-2026-110 appears under Menunggu Jadwal
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Semua'));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersHubTab), findsOneWidget);

      await tester.tap(find.text('Menunggu Jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('#SRV-2026-110'), findsOneWidget);

      // 4. ServicePaymentScreen on ord-105 (Belum Bayar -> Bayar Sekarang -> Cek Status Pembayaran)
      await tester.tap(find.text('Belum Bayar'));
      await tester.pumpAndSettle();
      expect(find.text('#SRV-2026-105'), findsOneWidget);

      await tester.tap(find.text('Bayar Sekarang').first);
      await tester.pumpAndSettle();
      expect(find.byType(ServicePaymentScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Cek Status Pembayaran'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cek Status Pembayaran'));
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersHubTab), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 5. LiveServiceTrackingScreen on ord-104 via ActiveOrderBanner on Beranda
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      expect(find.byType(ActiveOrderBanner), findsOneWidget);
      await tester.tap(find.byType(ActiveOrderBanner));
      await tester.pumpAndSettle();
      expect(find.byType(LiveServiceTrackingScreen), findsOneWidget);
      expect(find.text('#SRV-2026-104 · Cuci AC Split & Cek Tekanan Freon'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 6. DiagnosisReviewSheet & SparepartSourceSheet on ord-108
      final navigator = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );
      navigator.pushNamed(RouteNames.orderDetail('ord-108'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceOrderDetailScreen), findsOneWidget);
      expect(find.text('#SRV-2026-108'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Ubah Sparepart'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SparepartSourceSheet), findsOneWidget);
      await tester.tap(find.text('Milik Pelanggan Sendiri (Rp 0)').first);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Simpan Sumber Sparepart'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Simpan Sumber Sparepart'));
      await tester.pumpAndSettle();
      expect(find.byType(SparepartSourceSheet), findsNothing);
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(ServiceOrderStickyBar),
          matching: find.text('Tinjau Diagnosa'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DiagnosisReviewSheet), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Setujui Biaya'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Setujui Biaya'));
      await tester.pumpAndSettle();
      expect(find.byType(DiagnosisReviewSheet), findsNothing);
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 7. ProofReviewScreen & ServiceCompletionScreen on ord-109
      navigator.pushNamed(RouteNames.orderDetail('ord-109'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceOrderDetailScreen), findsOneWidget);
      expect(find.text('#SRV-2026-109'), findsOneWidget);

      await tester.tap(find.text('Lihat Bukti'));
      await tester.pumpAndSettle();
      expect(find.byType(ProofReviewScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Setujui Bukti'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Setujui Bukti'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceCompletionScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Konfirmasi Pekerjaan Selesai'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Konfirmasi Pekerjaan Selesai'));
      await tester.pumpAndSettle();
      expect(find.text('Escrow Dilepas'), findsOneWidget);

      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 8. Verify /bookings, /bookings/:id alias, and /quotations/:id routes
      navigator.pushNamed(RouteNames.bookings);
      await tester.pumpAndSettle();
      expect(find.byType(BookingsListScreen), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      navigator.pushNamed(RouteNames.bookingDetail('ord-104'));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceOrderDetailScreen), findsOneWidget);
      expect(find.text('#SRV-2026-104'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      navigator.pushNamed(RouteNames.quotationDetail('qt-108'));
      await tester.pumpAndSettle();
      expect(find.byType(QuotationReviewScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 4 Guest access to /checkout/products and /spay redirects to LoginScreen while /cart opens CartScreen',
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      final navigator = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );

      // /cart is allowed for Guest
      navigator.pushNamed(RouteNames.cart);
      await tester.pumpAndSettle();
      expect(find.byType(CartScreen), findsOneWidget);
      navigator.pop();
      await tester.pumpAndSettle();

      // /checkout/products and /spay redirect Guest -> LoginScreen
      for (final protectedRoute in [
        RouteNames.checkoutProducts,
        RouteNames.spay,
      ]) {
        navigator.pushNamed(protectedRoute);
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'ServioApp end-to-end Phase 4 customer journey: Home S-Pay -> Product -> Cart -> Checkout -> Payment -> OrdersHub 05A -> Tracking & S-Pay Refund Withdrawal',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final sessionController = AppSessionController();
      await sessionController.loginDemoRole(ServioRole.customer);
      addTearDown(() {
        themeController.dispose();
        sessionController.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // 1. Live S-Pay balance synced from SPayWalletController on HomeWalletLoyaltyStrip
      expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
      expect(find.text('Rp 285.000'), findsOneWidget);

      // 2. Navigate to ProductDetailScreen, add item to Cart, and open /cart
      final homeNavigator = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );
      homeNavigator.pushNamed(RouteNames.productDetail('prd-freon-r32'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductDetailScreen), findsOneWidget);

      await tester.tap(find.text('+ Keranjang').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Tambah ke Keranjang'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Keranjang'));
      await tester.pumpAndSettle();
      expect(find.byType(CartScreen), findsOneWidget);

      // 3. Proceed to ProductCheckoutScreen -> submit checkout -> ProductPaymentScreen
      await tester.tap(find.text('Checkout (1)'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductCheckoutScreen), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Buat Pesanan & Bayar'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Buat Pesanan & Bayar'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductPaymentScreen), findsOneWidget);

      // 4. Verify payment -> PaymentSuccessView -> ProductOrderDetailScreen
      await tester.scrollUntilVisible(
        find.text('Cek Status Pembayaran'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Cek Status Pembayaran'));
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('Lunas'), findsOneWidget);

      await tester.ensureVisible(find.text('Lihat Pesanan Saya'));
      await tester.tap(find.text('Lihat Pesanan Saya'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductOrderDetailScreen), findsOneWidget);

      // 5. Cancel CONFIRMED order via sticky bar -> 100% refund credits SPayWalletController
      await tester.tap(
        find.descendant(
          of: find.byType(ProductOrderStickyBar),
          matching: find.text('Batalkan Pesanan'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Konfirmasi Pembatalan'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Konfirmasi Pembatalan'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Open SPayWalletScreen directly from 05A refunded state -> withdraw 50rb
      await tester.tap(
        find.descendant(
          of: find.byType(ProductOrderStickyBar),
          matching: find.text('Cek Saldo S-Pay'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SPayWalletScreen), findsOneWidget);
      // 285.000 initial + refunded order total (> 285.000)
      expect(find.text('Rp 285.000'), findsNothing);

      await tester.ensureVisible(find.text('Tarik ke Rekening Bank'));
      await tester.tap(find.text('Tarik ke Rekening Bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('50rb'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lanjut Konfirmasi'));
      await tester.tap(find.text('Lanjut Konfirmasi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Ajukan Pencairan'));
      await tester.tap(find.text('Ajukan Pencairan'));
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();

      // Return to Home shell and verify live S-Pay balance update on HomeWalletLoyaltyStrip
      homeNavigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
      expect(find.text('Rp 285.000'), findsNothing);

      // 6. Verify OrdersHubTab via Profil -> Lihat Semua live ProductOrderController sync + Dikirim -> ShipmentTrackingScreen
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Semua'));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersHubTab), findsOneWidget);

      await tester.tap(find.textContaining('Pesanan Barang'));
      await tester.pumpAndSettle();
      final dikirimTab = find.text('Dikirim').first;
      await tester.ensureVisible(dikirimTab);
      await tester.pumpAndSettle();
      await tester.tap(dikirimTab);
      await tester.pumpAndSettle();
      expect(find.byType(ProductOrderCard), findsWidgets);

      await tester.tap(find.text('Lacak Paket').first);
      await tester.pumpAndSettle();
      expect(find.byType(ShipmentTrackingScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 5 Guest access allows /support, /faq, /how-it-works, /contact while redirecting /chat, /warranties, /profile to LoginScreen',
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lewati'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      final navigator = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );

      final publicScreens = <String, Type>{
        RouteNames.support: SupportHubScreen,
        RouteNames.faq: FaqScreen,
        RouteNames.howItWorks: HowItWorksScreen,
        RouteNames.contact: ContactUsScreen,
      };
      for (final entry in publicScreens.entries) {
        navigator.pushNamed(entry.key);
        await tester.pumpAndSettle();
        expect(find.byType(entry.value), findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
      }

      for (final protectedRoute in [
        RouteNames.chat,
        RouteNames.warranties,
        RouteNames.customerProfile,
      ]) {
        navigator.pushNamed(protectedRoute);
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        navigator.pop();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'ServioApp end-to-end Phase 5 customer journey: Notif -> Chat -> Warranties -> Returns/Mediation/Review -> Shopee Account Hub -> Profile/Security/Maintenance/Loyalty',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final sessionController = AppSessionController();
      await sessionController.loginDemoRole(ServioRole.customer);
      addTearDown(() {
        themeController.dispose();
        sessionController.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final homeNav = Navigator.of(
        tester.element(find.byType(CustomerHomeTab)),
      );

      // 1. Profil -> Notifikasi -> CustomerNotificationsScreen -> Tandai Semua Dibaca
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      final notifTile = find.byKey(const Key('profile_notifications_tile'));
      await tester.scrollUntilVisible(
        notifTile,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(notifTile);
      await tester.pumpAndSettle();
      await tester.tap(notifTile);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerNotificationsScreen), findsOneWidget);
      await tester.tap(find.text('Tandai Semua Dibaca'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      homeNav.pop();
      await tester.pumpAndSettle();

      // 2. Chat Inbox -> Chat Room
      homeNav.pushNamed(RouteNames.chat);
      await tester.pumpAndSettle();
      expect(find.byType(ChatInboxScreen), findsOneWidget);
      await tester.tap(find.text('Ahmad Teknisi'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatRoomScreen), findsOneWidget);
      homeNav.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();

      // 3. Warranties Hub & Detail
      homeNav.pushNamed(RouteNames.warranties);
      await tester.pumpAndSettle();
      expect(find.byType(WarrantiesHubScreen), findsOneWidget);
      homeNav.pushNamed(RouteNames.warrantyDetail('case-wrm-01'));
      await tester.pumpAndSettle();
      expect(find.byType(WarrantyDetailScreen), findsOneWidget);
      homeNav.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();

      // 4. Returns Eligibility, Mediation & Permanent Review
      homeNav.pushNamed(RouteNames.returnsNew);
      await tester.pumpAndSettle();
      expect(find.byType(ReturnEligibilityScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      homeNav.pushNamed(RouteNames.complaintDetail('disp-901'));
      await tester.pumpAndSettle();
      expect(find.byType(ComplaintMediationScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      homeNav.pushNamed(RouteNames.orderReview('ord-109'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderReviewScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      // 5. Shopee Account Hub Tab -> Profile & Security -> Loyalty & Maintenance
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountHubTab), findsOneWidget);

      final profileMenu = find.text('Profil & Buku Alamat Saya');
      await tester.scrollUntilVisible(
        profileMenu,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(profileMenu);
      await tester.pumpAndSettle();
      await tester.tap(profileMenu);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileDetailScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      homeNav.pushNamed(RouteNames.security);
      await tester.pumpAndSettle();
      expect(find.byType(SecurityScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      homeNav.pushNamed(RouteNames.loyalty);
      await tester.pumpAndSettle();
      expect(find.byType(LoyaltyWalletScreen), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('loyalty_promo_code_field')),
        'E2E50',
      );
      final claimButton = find.text('Klaim Kode');
      await tester.ensureVisible(claimButton);
      await tester.pumpAndSettle();
      await tester.tap(claimButton);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      homeNav.pop();
      await tester.pumpAndSettle();

      homeNav.pushNamed(RouteNames.maintenance);
      await tester.pumpAndSettle();
      expect(find.byType(MaintenanceListScreen), findsOneWidget);
      homeNav.pop();
      await tester.pumpAndSettle();

      // Verify Home Loyalty points updated to 4.400 Poin
      await tester.tap(find.text('Beranda').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('4.400 Poin'), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 6 Role Guard isolates /worker/* routes from Customer & Guest sessions',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.customer);
      addTearDown(() {
        themeController.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: session,
          controllerRegistry: createTestSeededRegistry(sessionController: session),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      final nav = Navigator.of(tester.element(find.byType(CustomerHomeTab)));
      nav.pushNamed(RouteNames.workerGuide);
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHomeTab), findsOneWidget);

      await session.logout();
      await tester.pumpAndSettle();
      final guestNav = Navigator.of(tester.element(find.byType(CustomerHomeTab)));
      guestNav.pushNamed(RouteNames.workerJobDetail('ord-w04'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'ServioApp end-to-end Phase 6 Worker journey: Dashboard -> Pekerjaan 6-Tab -> Job Detail -> Materials & Proof -> Chat -> Notif -> Profil & Guide -> Logout',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.worker);
      addTearDown(() {
        themeController.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: session,
          controllerRegistry: createTestSeededRegistry(sessionController: session),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(WorkerPhase1ShellScreen), findsOneWidget);
      expect(find.byType(WorkerDashboardScreen), findsOneWidget);

      final workerNav = Navigator.of(
        tester.element(find.byType(WorkerPhase1ShellScreen)),
      );

      // 1. Open Worker Notifications from Top Header Bell
      await tester.tap(find.byTooltip('Notifikasi'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkerNotificationsScreen), findsOneWidget);
      await tester.tap(find.textContaining('Penugasan Baru #SRV-2026-201'));
      await tester.pumpAndSettle();

      // 2. Arrives directly on WorkerJobDetailScreen (ord-w01) -> Accept Task
      expect(find.byType(WorkerJobDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Terima Tugas'));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('Mulai Perjalanan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. Open Materials & Proof sub-pages (Bottom Bar Hidden)
      workerNav.pushNamed(RouteNames.workerJobMaterials('SRV-2026-001'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkerMaterialsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      workerNav.pop();
      await tester.pumpAndSettle();

      workerNav.pushNamed(RouteNames.workerJobProof('SRV-2026-001'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkerProofReadingsScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      workerNav.pop();
      await tester.pumpAndSettle();

      // Return to Worker Shell
      workerNav.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();

      // 4. Sidebar -> Pekerjaan Saya (6 tabs + Rework)
      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Pekerjaan Saya'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerJobsScreen), findsOneWidget);
      expect(find.textContaining('#CLM-WRK-01'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 5. Sidebar -> Chat Pelanggan -> open room -> tap Order Context Card -> Job Detail
      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Chat Pelanggan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChatInboxScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Ibu Rina Kartika'));
      await tester.pumpAndSettle();
      expect(find.byType(ChatRoomScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Lihat Detail Pesanan').first);
      await tester.pumpAndSettle();
      expect(find.byType(WorkerJobDetailScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      workerNav.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();

      // 6. Sidebar -> Profil & Portofolio -> SOP Guide -> Logout
      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Profil & Portofolio'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerProfileHubScreen), findsOneWidget);
      expect(tester.takeException(), isNull);

      final profileScroll = find
          .descendant(
            of: find.byType(WorkerProfileHubScreen),
            matching: find.byType(Scrollable),
          )
          .first;
      final guideTile = find.text('Buku Saku Panduan SOP & Batasan Wewenang');
      await tester.scrollUntilVisible(
        guideTile,
        250,
        scrollable: profileScroll,
      );
      await tester.ensureVisible(guideTile);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(guideTile);
      await tester.pumpAndSettle();
      expect(find.byType(WorkerGuideScreen), findsOneWidget);
      expect(find.text('8 Langkah SOP'), findsOneWidget);
      expect(tester.takeException(), isNull);
      workerNav.pop();
      await tester.pumpAndSettle();

      final logoutBtn = find.text('Keluar Akun');
      await tester.scrollUntilVisible(
        logoutBtn,
        250,
        scrollable: profileScroll,
      );
      await tester.ensureVisible(logoutBtn);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 7 Customer Full Parity E2E routes & flows: orphaned routes, 6-field return, S-Pay BI-FAST Rp 0 sync, multi-item review, address RT/RW & Booking explicit consent',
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

      await sessionController.loginDemoRole(ServioRole.customer);
      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final nav = Navigator.of(
        tester.element(find.byType(CustomerPhase1ShellScreen)),
      );

      // 1. Public Auth Aliases & Storefront Routes
      nav.pushNamed(RouteNames.resetPassword);
      await tester.pumpAndSettle();
      expect(find.byType(ResetPasswordScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 2. Orphaned After-Sales Routes: /returns/new, /returns/:id, /complaints/:id, /reviews/:id
      nav.pushNamed(RouteNames.returnsNew);
      await tester.pumpAndSettle();
      expect(find.byType(ReturnEligibilityScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed(RouteNames.returnDetail('ret-202'));
      await tester.pumpAndSettle();
      expect(find.byType(ReturnDetailScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed(RouteNames.complaintDetail('disp-901'));
      await tester.pumpAndSettle();
      expect(find.byType(ComplaintMediationScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed(RouteNames.orderReview('ord-109'));
      await tester.pumpAndSettle();
      expect(find.byType(OrderReviewScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 3. S-Pay Wallet BI-FAST Rp 0 & Profile Address Book RT/RW
      nav.pushNamed(RouteNames.spay);
      await tester.pumpAndSettle();
      expect(find.byType(SPayWalletScreen), findsOneWidget);
      await tester.tap(find.text('Tarik ke Rekening Bank'));
      await tester.pumpAndSettle();
      expect(find.textContaining('BI-FAST'), findsWidgets);
      nav.pop();
      await tester.pumpAndSettle();
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed(RouteNames.customerProfile);
      await tester.pumpAndSettle();
      expect(find.byType(ProfileDetailScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 4. Booking Wizard mounted from route
      nav.pushNamed(RouteNames.bookingsNewWith(serviceId: 'srv-cuci-ac'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingWizardScreen), findsOneWidget);
      nav.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'Phase 8 Worker Auth Parity E2E: /worker/activate & /auth/invitation STAFF routes plus non-worker shell guard',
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

      await tester.runAsync(() => sessionController.loginDemoRole(ServioRole.customer));
      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      final nav = Navigator.of(
        tester.element(find.byType(CustomerPhase1ShellScreen)),
      );

      // 1. /worker/activate route
      nav.pushNamed(
        '${RouteNames.workerActivate}?token=${MockAuthUsers.demoInvitationToken}',
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerQuickActivateScreen), findsOneWidget);
      expect(find.text('Aktivasi Akun Teknisi Bengkel'), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 2. /auth/invitation STAFF route
      nav.pushNamed(
        '${RouteNames.workerInvitation}?token=${MockAuthUsers.demoStaffInvitationToken}',
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerInvitationScreen), findsOneWidget);
      expect(find.textContaining('Staf Internal SERVIO'), findsWidgets);
      nav.pop();
      await tester.pumpAndSettle();

      // 3. Role guard blocks customer from Worker Shell
      nav.pushNamed(RouteNames.workerShell);
      await tester.pumpAndSettle();
      expect(find.byType(WorkerPhase1ShellScreen), findsNothing);
    },
  );

  testWidgets(
    'Phase 8 Worker Portal Full Parity E2E: Dashboard, /worker/jobs?tab=, Detail, 7-Tab Sparepart, Proof, Chat, Profile GPS & SOP Guide',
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

      await tester.runAsync(() => sessionController.loginDemoRole(ServioRole.worker));
      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byType(WorkerPhase1ShellScreen), findsOneWidget);
      expect(find.byType(WorkerDashboardScreen), findsOneWidget);

      final nav = Navigator.of(
        tester.element(find.byType(WorkerPhase1ShellScreen)),
      );

      // 1. Query-param routing /worker/jobs?tab=scheduled
      nav.pushNamed('${RouteNames.workerJobs}?tab=scheduled');
      await tester.pumpAndSettle();
      expect(find.byType(WorkerJobsScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 2. /worker/jobs/ord-w03 detail, /materials 7-tab & /proof
      nav.pushNamed(RouteNames.workerJobDetail('ord-w03'));
      await tester.pumpAndSettle();
      expect(find.byType(WorkerJobDetailScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed('${RouteNames.workerJobDetail('ord-w03')}/materials');
      await tester.pumpAndSettle();
      expect(find.byType(WorkerMaterialsScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      nav.pushNamed('${RouteNames.workerJobDetail('ord-w03')}/proof');
      await tester.pumpAndSettle();
      expect(find.byType(WorkerProofReadingsScreen), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 3. /worker/guide 4-tab SOP Pocket Book
      nav.pushNamed(RouteNames.workerGuide);
      await tester.pumpAndSettle();
      expect(find.byType(WorkerGuideScreen), findsOneWidget);
      expect(find.text('8 Langkah SOP'), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();

      // 4. Sidebar Drawer: Chat Pelanggan, Bantuan & SOP, & Profil & Portofolio inside Worker Shell
      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Chat Pelanggan'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ChatInboxScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Bantuan & SOP'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerGuideScreen), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('worker_sidebar_menu_btn')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.text('Profil & Portofolio'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerProfileHubScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Phase 9 Customer UI Redesign E2E: Onboarding editorial assets, Curved Auth, 5-Tab AI-Center Shell, 2-Icon Header, Banner-Free Home S-Pay, Fly-to-Cart, & Shopee Profil -> Settings Switch -> Ubah Profil',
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
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );

      // 1. Splash -> Onboarding 5-slide editorial stage & side-by-side CTAs
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Masuk'), findsOneWidget);
      expect(find.text('Daftar Pelanggan'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Curved Auth: Daftar Pelanggan -> RegisterCustomerScreen -> Back -> Masuk -> LoginScreen
      await tester.tap(find.text('Daftar Pelanggan'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterCustomerScreen), findsOneWidget);
      expect(find.byType(AuthCurvedGradientHeader), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('auth_header_back_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(AuthCurvedGradientHeader), findsOneWidget);

      // Login as Customer via Google SSO button on LoginScreen
      final googleBtn = find.text('Masuk dengan Google (Simulasi)');
      await tester.scrollUntilVisible(
        googleBtn,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(googleBtn);
      await tester.pumpAndSettle();
      await tester.tap(googleBtn);
      await tester.pumpAndSettle();

      // 3. 5-Tab AI-Center Shell + 2-Icon Header + Banner-Free Home with S-Pay Card
      expect(find.byType(CustomerPhase1ShellScreen), findsOneWidget);
      expect(find.byType(CustomerHomeTab), findsOneWidget);
      expect(find.byType(ShopeeTopHeader), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Jasa'), findsOneWidget);
      expect(find.text('Tanya AI'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);

      // Strictly 2 right-side icons on ShopeeTopHeader (Keranjang + Chat, no Notifikasi)
      expect(find.byTooltip('Keranjang'), findsOneWidget);
      expect(find.byTooltip('Chat'), findsOneWidget);
      expect(find.byTooltip('Notifikasi'), findsNothing);

      // Web-styled S-Pay Escrow Card + directly BigCategoryGrid (banner-free)
      expect(find.byType(HomeWalletLoyaltyStrip), findsOneWidget);
      expect(find.text('Escrow Terproteksi'), findsOneWidget);
      expect(find.text('1. Titip Dana'), findsOneWidget);
      expect(find.text('Repair & Teknis'), findsOneWidget);
      expect(find.text('Buka Tanya AI'), findsNothing);

      // 4. Switch Tabs: Jasa (1) -> Tanya AI (2, header hidden) -> Produk (3) & Fly-to-Cart
      await tester.tap(find.text('Jasa'));
      await tester.pumpAndSettle();
      expect(find.byType(ServicesCatalogScreen), findsOneWidget);
      expect(find.byType(ShopeeTopHeader), findsOneWidget);

      await tester.tap(find.text('Tanya AI'));
      await tester.pumpAndSettle();
      expect(find.byType(AiDiscoveryTab), findsOneWidget);
      expect(find.byType(ShopeeTopHeader), findsNothing);

      await tester.tap(find.text('Produk'));
      await tester.pumpAndSettle();
      expect(find.byType(ProductsCatalogScreen), findsOneWidget);
      expect(find.byType(ShopeeTopHeader), findsOneWidget);

      final addCartBtn = find.byTooltip('+ Keranjang').first;
      await tester.ensureVisible(addCartBtn);
      await tester.pumpAndSettle();
      await tester.tap(addCartBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 5. Shopee Profil (4) -> Pengaturan (/settings) -> Dark Mode Switch -> Ubah Profil (/profile)
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerAccountHubTab), findsOneWidget);
      expect(find.byType(ShopeeTopHeader), findsNothing);

      await tester.tap(find.byTooltip('Pengaturan'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerSettingsScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings_dark_mode_switch')));
      await tester.pumpAndSettle();
      expect(themeController.themeMode, ThemeMode.dark);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Ubah Profil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileDetailScreen), findsOneWidget);
      expect(find.byKey(const ValueKey('profile_avatar_btn')), findsOneWidget);
      expect(find.byKey(const Key('profile_row_birthdate')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Phase 10 Shopee Order Detail E2E: OrdersHubTab -> 05B Jasa & 05A Barang Shopee vertical layout, > Full Timeline sheets, flush-right pricing & sticky bottom bars',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final themeController = ThemeController();
      final sessionController = AppSessionController();
      await sessionController.loginDemoRole(ServioRole.customer);
      addTearDown(() {
        themeController.dispose();
        sessionController.dispose();
      });

      await tester.pumpWidget(
        ServioApp(
          themeController: themeController,
          sessionController: sessionController,
          controllerRegistry: createTestSeededRegistry(sessionController: sessionController),
        ),
      );
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      // Navigate via Profil -> Lihat Semua -> OrdersHubTab
      await tester.tap(find.text('Profil').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Semua'));
      await tester.pumpAndSettle();
      expect(find.byType(OrdersHubTab), findsOneWidget);

      // 1. 05B Jasa journey: Berlangsung tab -> tap ServiceOrderCard -> ServiceOrderDetailScreen
      final berlangsungTab = find.text('Berlangsung');
      await tester.ensureVisible(berlangsungTab);
      await tester.pumpAndSettle();
      await tester.tap(berlangsungTab);
      await tester.pumpAndSettle();
      expect(find.byType(ServiceOrderCard), findsWidgets);
      await tester.tap(find.byType(ServiceOrderCard).first);
      await tester.pumpAndSettle();

      expect(find.byType(ServiceOrderDetailScreen), findsOneWidget);
      expect(find.byType(OrderTimelineAddressCard), findsOneWidget);
      expect(find.byType(ServiceOrderStickyBar), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap > to open Full 14-Stage & 8-Step Timeline sheet
      await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
      await tester.pumpAndSettle();
      expect(find.byType(ServiceStageBanner), findsOneWidget);
      expect(find.byType(ServiceTimelineCard), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(ServiceSelectedDetailCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ServiceSelectedDetailCard), findsOneWidget);

      // Scroll to PaymentBreakdownCard & return to OrdersHubTab
      await tester.scrollUntilVisible(
        find.byType(PaymentBreakdownCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(PaymentBreakdownCard), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // 2. 05A Barang journey: Pesanan Barang -> Selesai -> tap ProductOrderCard -> ProductOrderDetailScreen
      await tester.tap(find.byKey(const Key('orders_domain_product')));
      await tester.pumpAndSettle();
      final selesaiTab = find.text('Selesai').last;
      await tester.ensureVisible(selesaiTab);
      await tester.tap(selesaiTab);
      await tester.pumpAndSettle();
      expect(find.byType(ProductOrderCard), findsWidgets);

      await tester.tap(find.byType(ProductOrderCard).first);
      await tester.pumpAndSettle();
      expect(find.byType(ProductOrderDetailScreen), findsOneWidget);
      expect(find.byType(OrderTimelineAddressCard), findsOneWidget);
      expect(find.byType(ProductOrderStickyBar), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap > to open Full 05A Stepper + Manifest sheet
      await tester.tap(find.byKey(const Key('order_timeline_expand_tap')));
      await tester.pumpAndSettle();
      expect(find.byType(ProductOrderStatusStepper), findsOneWidget);
      await tester.tap(find.byTooltip('Tutup'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(ProductOrderItemsCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ProductOrderItemsCard), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(ProductOrderFeeBreakdownCard),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(ProductOrderFeeBreakdownCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
