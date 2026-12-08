import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/router/route_guards.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import '../../fixtures/mock_categories_domains.dart';
import '../../fixtures/mock_products.dart';
import '../../fixtures/mock_providers_merchants.dart';
import 'package:servio_mobile/features/ai_diagnosis/models/ai_diagnosis_models.dart';
import 'package:servio_mobile/features/ai_diagnosis/screens/ai_discovery_tab.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';
import 'package:servio_mobile/features/auth/screens/reset_password_screen.dart';
import 'package:servio_mobile/features/auth/screens/worker_invitation_screen.dart';
import 'package:servio_mobile/features/cart/screens/cart_screen.dart';
import 'package:servio_mobile/features/customer_home/screens/customer_home_tab.dart';
import 'package:servio_mobile/features/discovery/screens/merchant_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/screens/product_detail_screen.dart';
import 'package:servio_mobile/features/discovery/screens/provider_storefront_screen.dart';
import 'package:servio_mobile/features/discovery/screens/services_catalog_screen.dart';
import 'package:servio_mobile/features/discovery/widgets/discovery_domain_filter_strip.dart';
import 'package:servio_mobile/features/discovery/widgets/product_filter_sheet.dart';
import 'package:servio_mobile/features/discovery/widgets/service_filter_sheet.dart';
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

  Widget wrapHost(
    WidgetTester tester, {
    required Widget child,
    List<String>? pushedRoutes,
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MediaQuery(
      data: MediaQueryData(
        size: const Size(390, 844),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        key: UniqueKey(),
        theme: theme ?? AppTheme.light(),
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

  group('Phase 7 Task 6: Auth, Home, Discovery, Storefront, AI & Cart Parity', () {
    test(
      'RouteGuards allows public auth aliases & storefront routes cleanly',
      () {
        expect(
          RouteGuards.canAccess(RouteNames.resetPassword, ServioRole.guest),
          isTrue,
        );
        expect(
          RouteGuards.canAccess(RouteNames.loginAlias, ServioRole.guest),
          isTrue,
        );
        expect(
          RouteGuards.canAccess(RouteNames.registerAlias, ServioRole.guest),
          isTrue,
        );
        expect(
          RouteGuards.canAccess('/providers/prv-ac-utama/storefront', ServioRole.guest),
          isTrue,
        );
        expect(
          RouteGuards.canAccess('/merchants/merch-ac-sentral/storefront', ServioRole.guest),
          isTrue,
        );
      },
    );

    testWidgets(
      'Auth parity: Login Google SSO + active-session banner, ResetPasswordScreen, Register KYC/OTP 1h, & WorkerInvitation token toggle',
      (tester) async {
        final session = AppSessionController();
        final pushed = <String>[];
        addTearDown(session.dispose);

        // 1. LoginScreen Google SSO + Active Session banner (Customer & Worker Invitation only, no Daftar Mitra)
        await tester.pumpWidget(
          wrapHost(tester, pushedRoutes: pushed, child: LoginScreen(session: session)),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Daftar sebagai Pelanggan'), findsOneWidget);
        expect(find.textContaining('Aktivasi di sini'), findsOneWidget);
        expect(find.textContaining('Daftar Mitra SERVIO'), findsNothing);
        expect(find.textContaining('bergabung sebagai bengkel'), findsNothing);
        final googleLabel = find.text('Masuk dengan Google (Simulasi)');
        await tester.scrollUntilVisible(
          googleLabel,
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(googleLabel);
        await tester.pumpAndSettle();
        await tester.tap(googleLabel);
        await tester.pumpAndSettle();
        expect(session.isCustomer, isTrue);
        expect(session.currentUser?.googleLinked, isTrue);

        // Active-session banner visible when opening Login while authenticated
        await tester.pumpWidget(
          wrapHost(tester, pushedRoutes: pushed, child: LoginScreen(session: session)),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('login_active_session_banner')),
          findsOneWidget,
        );

        // 2. ResetPasswordScreen
        await tester.pumpWidget(
          wrapHost(
            tester,
            pushedRoutes: pushed,
            child: ResetPasswordScreen(session: session, token: 'RST-9999'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('reset_token_field')), findsOneWidget);
        expect(find.byKey(const ValueKey('reset_email_field')), findsOneWidget);

        // 3. RegisterCustomerScreen restores 1h OTP step & exposes optional KYC fields
        await session.logout();
        await session.startCustomerRegistration(
          fullName: 'Budi Uji',
          email: 'budi.uji@servio.id',
          phone: '081234567891',
          password: 'Password123!',
        );
        await tester.pumpWidget(
          wrapHost(tester, child: RegisterCustomerScreen(session: session)),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('register_otp_ttl_notice')), findsOneWidget);
        expect(find.byKey(const ValueKey('register_kyc_nik_field')), findsOneWidget);
        expect(find.byKey(const ValueKey('register_kyc_address_field')), findsOneWidget);
        final uploadKycBtn = find.byKey(const ValueKey('register_kyc_upload_btn'));
        await tester.ensureVisible(uploadKycBtn);
        await tester.pumpAndSettle();
        await tester.tap(uploadKycBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('e-ktp_customer_verified.jpg'), findsOneWidget);

        // 5. WorkerInvitationScreen token visibility toggle
        await tester.pumpWidget(
          wrapHost(tester, child: WorkerInvitationScreen(session: session)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Tampilkan Token'), findsOneWidget);
        await tester.tap(
          find.byKey(const ValueKey('worker_invite_token_visibility_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sembunyikan Token'), findsOneWidget);
      },
    );

    testWidgets(
      'Home Tab renders Guest popular search pills + GPS activation, Authenticated Active Warranty & Aset Rumah Saya tiles, & banner-free Home without AI Sandbox',
      (tester) async {
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        final pushed = <String>[];
        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
        });

        await tester.pumpWidget(
          wrapHost(
            tester,
            pushedRoutes: pushed,
            child: Scaffold(
              body: CustomerHomeTab(catalogController: createSeededDiscoveryController(), spayWalletController: createSeededSPayWalletController(), serviceOrderController: createSeededServiceOrderController(), afterSalesController: createSeededAfterSalesController(), accountHubController: createSeededAccountHubController(), 
                session: session,
                locationController: location,
                cartController: cart,
                onOpenAiTab: () {},
                onOpenOrdersTab: () {},
                onOpenLocationPicker: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('guest_activate_gps_btn')), findsOneWidget);
        expect(find.byKey(const ValueKey('guest_popular_pill_Servis AC')), findsOneWidget);

        // Sign in and verify Active Warranty + Aset Rumah Saya + banner-free Home
        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('home_active_warranty_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('home_my_assets_tile')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('ai_sandbox_matching_services_btn')),
          findsNothing,
        );
        expect(find.text('Repair & Teknis'), findsOneWidget);
      },
    );

    testWidgets(
      'Discovery, Storefront, AI & Cart parity: Quick sort, Subcategory filter, Chat Toko & Qty stepper, Toko Ini vs Merchant Lain, Etalase filters, AI persistence, & Cart clickable items',
      (tester) async {
        final session = AppSessionController();
        final location = createSeededLocationController();
        final cart = CartController();
        final aiCtrl = createSeededAiController(thinkingDelay: Duration.zero);
        final pushed = <String>[];
        await session.loginDemoRole(ServioRole.customer);

        final firstProd = MockProducts.all.first;
        final v = firstProd.variants.first;
        cart.addItem(
          productId: firstProd.id,
          variantId: v.id,
          title: firstProd.title,
          variantName: v.name,
          merchantId: firstProd.merchantId,
          merchantName: firstProd.merchantName,
          unitPrice: v.price,
          stock: v.stock,
        );

        addTearDown(() {
          session.dispose();
          location.dispose();
          cart.dispose();
          aiCtrl.dispose();
        });

        // 1. ServicesCatalogScreen keeps sort & domain strips inside popup ServiceFilterSheet
        await tester.pumpWidget(
          wrapHost(
            tester,
            child: ServicesCatalogScreen(catalogController: createSeededDiscoveryController(), 
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(DiscoveryDomainFilterStrip), findsNothing);
        expect(find.byKey(const ValueKey('services_sort_priceAsc')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('services_filter_button')));
        await tester.pumpAndSettle();
        expect(find.byType(ServiceFilterSheet), findsOneWidget);
        final cheapSort = find.byKey(const ValueKey('services_sort_priceAsc'));
        await tester.ensureVisible(cheapSort);
        await tester.tap(cheapSort);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();
        expect(find.text('Harga Terendah ×'), findsOneWidget);

        // 2. ProductFilterSheet subcategory filter
        await tester.pumpWidget(
          wrapHost(
            tester,
            child: Scaffold(
              body: SingleChildScrollView(
                child: ProductFilterSheet(
                  initialCriteria: ProductFilterCriteria.empty,
                  categories: MockCategoriesDomains.productCategories,
                  onCriteriaChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('product_filter_sub_sub-prod-freon')),
          findsOneWidget,
        );

        // 3. ProductDetailScreen: sticky Chat Toko + inline Qty stepper + Toko Ini vs Merchant Lain
        await tester.pumpWidget(
          wrapHost(
            tester,
            pushedRoutes: pushed,
            textScale: 1.3,
            child: ProductDetailScreen(catalogController: createSeededDiscoveryController(), 
              productId: firstProd.id,
              session: session,
              locationController: location,
              cartController: cart,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('product_detail_chat_btn')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('product_detail_qty_inc')));
        await tester.pumpAndSettle();
        expect(find.text('2'), findsWidgets);

        await tester.scrollUntilVisible(
          find.text('Produk Serupa'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Produk Serupa'));
        await tester.tap(find.text('Produk Serupa'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('related_scope_same_merchant')), findsOneWidget);
        expect(find.byKey(const ValueKey('related_scope_other_merchants')), findsOneWidget);

        // 4. Storefronts: Provider Hanya Layanan Aktif + Merchant Kategori Etalase
        await tester.pumpWidget(
          wrapHost(
            tester,
            child: ProviderStorefrontScreen(catalogController: createSeededDiscoveryController(), 
              providerId: MockProvidersMerchants.providers.first.id,
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('provider_active_only_toggle')), findsOneWidget);

        await tester.pumpWidget(
          wrapHost(
            tester,
            child: MerchantStorefrontScreen(catalogController: createSeededDiscoveryController(), 
              merchantId: firstProd.merchantId,
              session: session,
              locationController: location,
              cartController: cart,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Kategori Etalase'), findsOneWidget);

        // 5. AiDiscoveryTab: Model AI Siap badge, thumbnail preview, direct booking CTA, & persistence
        aiCtrl.addSimulatedAttachment(AiAttachmentType.photo);
        await aiCtrl.sendMessage('AC saya bunyi berisik dan netes air');
        await tester.pumpWidget(
          wrapHost(
            tester,
            pushedRoutes: pushed,
            child: Scaffold(
              body: AiDiscoveryTab(catalogController: createSeededDiscoveryController(), session: session, controller: aiCtrl),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Model AI Siap'), findsOneWidget);
        final aiScrollable = find.descendant(
          of: find.byKey(const ValueKey('ai_chat_list')),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.byType(ServioPhotoPreviewArt),
          -150,
          scrollable: aiScrollable,
        );
        expect(find.byType(ServioPhotoPreviewArt), findsWidgets);
        final aiBookBtn = find.byKey(const ValueKey('ai_direct_book_btn'));
        await tester.scrollUntilVisible(
          aiBookBtn,
          200,
          scrollable: aiScrollable,
        );
        expect(aiBookBtn, findsOneWidget);

        final restoredCtrl = createSeededAiController(thinkingDelay: Duration.zero);
        addTearDown(restoredCtrl.dispose);
        await restoredCtrl.restoreSession();
        expect(restoredCtrl.messages.length, greaterThan(1));

        // 6. CartScreen clickable product & merchant + visual thumbnail
        await tester.pumpWidget(
          wrapHost(
            tester,
            pushedRoutes: pushed,
            child: CartScreen(cartController: cart, session: session),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ServioPhotoPreviewArt), findsWidgets);
        await tester.tap(
          find.byKey(ValueKey('cart_open_merchant_${firstProd.merchantId}')),
        );
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.merchantStorefront(firstProd.merchantId)));
      },
    );
  });
}
