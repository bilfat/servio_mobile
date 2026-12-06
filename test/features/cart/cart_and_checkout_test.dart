import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/utils/currency_formatter.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/cart/screens/cart_screen.dart';
import 'package:servio_mobile/features/checkout/screens/product_checkout_screen.dart';
import 'package:servio_mobile/features/checkout/widgets/payment_channel_selector_sheet.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_checkout_builder.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Future<Widget> wrapScreen(
    WidgetTester tester, {
    required Widget child,
    ThemeData? theme,
    double width = 390,
    double textScale = 1.0,
    List<String>? pushedRoutes,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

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

  void seedMultiMerchantCart(CartController cart) {
    cart.addItem(
      productId: 'prd-freon-r32',
      variantId: 'var-freon-3kg',
      title: 'Freon R32 Eco Refrigerant Murni 99.9%',
      variantName: 'Tabung 3 Kg',
      merchantId: 'mrc-sentra-hvac',
      merchantName: 'Sentra Sparepart HVAC',
      unitPrice: 120000,
      stock: 3,
      quantity: 2,
      relatedServiceId: 'srv-cuci-ac',
      relatedServiceTitle: 'Cuci AC Split 0.5-2 PK',
    );
    cart.addItem(
      productId: 'prd-filter-hepa',
      variantId: 'var-filter-std',
      title: 'Filter AC HEPA Anti Debu & Bakteri',
      variantName: 'Pack Isi 2',
      merchantId: 'mrc-sentra-hvac',
      merchantName: 'Sentra Sparepart HVAC',
      unitPrice: 45000,
      stock: 5,
      quantity: 1,
    );
    cart.addItem(
      productId: 'prd-mcb-16a',
      variantId: 'var-mcb-1p',
      title: 'MCB Schneider Electric 16A 1 Phase',
      variantName: '16A C-Curve',
      merchantId: 'mrc-elektro-part',
      merchantName: 'ElektroPart Nusantara',
      unitPrice: 85000,
      stock: 4,
      quantity: 1,
    );
  }

  group('CartScreen (CUST-16)', () {
    testWidgets('shows empty state with Belanja Sparepart CTA routing to /products', (
      tester,
    ) async {
      final cart = CartController();
      final session = AppSessionController();
      final routes = <String>[];
      addTearDown(() {
        cart.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        await wrapScreen(
          tester,
          pushedRoutes: routes,
          child: CartScreen(cartController: cart, session: session),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.text('Belanja Sparepart'), findsOneWidget);

      await tester.tap(find.text('Belanja Sparepart'));
      await tester.pumpAndSettle();

      expect(routes, contains(RouteNames.products));
    });

    testWidgets(
      'groups items by merchant, supports Pilih Semua / store / item selection, stock clamping, and delete',
      (tester) async {
        final cart = CartController();
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        seedMultiMerchantCart(cart);
        addTearDown(() {
          cart.dispose();
          session.dispose();
        });

        await tester.pumpWidget(
          await wrapScreen(
            tester,
            child: CartScreen(cartController: cart, session: session),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sentra Sparepart HVAC'), findsOneWidget);
        expect(find.text('Freon R32 Eco Refrigerant Murni 99.9%'), findsOneWidget);
        expect(find.text('Tabung 3 Kg'), findsOneWidget);
        expect(find.text('Stok: 3'), findsOneWidget);
        expect(find.text('Cuci AC Split 0.5-2 PK'), findsOneWidget);

        // Initial total: 2*120000 + 1*45000 + 1*85000 = 370000 (4 items).
        expect(find.text('Checkout (4)'), findsOneWidget);
        expect(find.text(CurrencyFormatter.formatIdr(370000)), findsWidgets);

        // Stepper increment on Freon (qty 2 -> 3 == stock 3), then '+' disabled.
        final incFreonFinder = find.byKey(
          const ValueKey('cart_inc_prd-freon-r32_var-freon-3kg'),
        );
        await tester.tap(incFreonFinder);
        await tester.pumpAndSettle();
        expect(cart.items.first.quantity, 3);
        expect(find.text('Checkout (5)'), findsOneWidget);

        // Tapping '+' again at stock max does nothing.
        await tester.tap(incFreonFinder);
        await tester.pumpAndSettle();
        expect(cart.items.first.quantity, 3);

        // '-' on Filter (qty 1) is disabled so qty stays 1.
        final decFilterFinder = find.byKey(
          const ValueKey('cart_dec_prd-filter-hepa_var-filter-std'),
        );
        await tester.scrollUntilVisible(decFilterFinder, 200);
        await tester.pumpAndSettle();
        await tester.tap(decFilterFinder);
        await tester.pumpAndSettle();
        expect(cart.items[1].quantity, 1);

        // Scroll to second merchant group (ElektroPart Nusantara) and toggle store checkbox.
        final storeElektroCheckbox = find.byKey(
          const ValueKey('cart_store_checkbox_mrc-elektro-part'),
        );
        await tester.scrollUntilVisible(storeElektroCheckbox, 200);
        await tester.pumpAndSettle();
        expect(find.text('ElektroPart Nusantara'), findsOneWidget);
        await tester.tap(storeElektroCheckbox);
        await tester.pumpAndSettle();
        expect(cart.isMerchantSelected('mrc-elektro-part'), isFalse);
        expect(cart.isAllSelected, isFalse);
        expect(find.text('Checkout (4)'), findsOneWidget);

        // Toggle Pilih Semua -> unselects everything when partially selected or selects all.
        final selectAllCheckbox = find.byKey(
          const ValueKey('cart_select_all_checkbox'),
        );
        await tester.tap(selectAllCheckbox);
        await tester.pumpAndSettle();
        expect(cart.isAllSelected, isTrue);
        expect(find.text('Checkout (5)'), findsOneWidget);

        // Tap Pilih Semua again -> unselects all, CTA becomes Checkout (0).
        await tester.tap(selectAllCheckbox);
        await tester.pumpAndSettle();
        expect(cart.selectedItemCount, 0);
        expect(find.text('Checkout (0)'), findsOneWidget);

        // Re-select single item (MCB) -> partial selection works.
        final itemMcbCheckbox = find.byKey(
          const ValueKey('cart_item_checkbox_prd-mcb-16a_var-mcb-1p'),
        );
        await tester.scrollUntilVisible(itemMcbCheckbox, 200);
        await tester.pumpAndSettle();
        await tester.tap(itemMcbCheckbox);
        await tester.pumpAndSettle();
        expect(cart.selectedItemCount, 1);
        expect(find.text('Checkout (1)'), findsOneWidget);

        // Delete Filter item.
        final deleteFilterFinder = find.byKey(
          const ValueKey('cart_delete_prd-filter-hepa_var-filter-std'),
        );
        await tester.scrollUntilVisible(deleteFilterFinder, -200);
        await tester.pumpAndSettle();
        await tester.tap(deleteFilterFinder);
        await tester.pumpAndSettle();
        expect(
          cart.items.any((i) => i.productId == 'prd-filter-hepa'),
          isFalse,
        );
      },
    );

    testWidgets(
      'opens guest gate sheet when Guest taps Checkout, and routes to /checkout/products when Customer',
      (tester) async {
        final cart = CartController();
        final session = AppSessionController();
        final routes = <String>[];
        seedMultiMerchantCart(cart);
        addTearDown(() {
          cart.dispose();
          session.dispose();
        });

        await tester.pumpWidget(
          await wrapScreen(
            tester,
            pushedRoutes: routes,
            child: CartScreen(cartController: cart, session: session),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Checkout (4)'));
        await tester.pumpAndSettle();

        expect(find.text('Masuk untuk Checkout Produk'), findsOneWidget);
        expect(routes, isEmpty);

        // Close gate sheet, log in as Customer, tap Checkout again.
        Navigator.of(tester.element(find.text('Masuk Sekarang'))).pop();
        await tester.pumpAndSettle();

        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Checkout (4)'));
        await tester.pumpAndSettle();

        expect(
          routes.any((r) => r.startsWith(RouteNames.checkoutProducts)),
          isTrue,
        );
      },
    );
  });

  group('ProductCheckoutScreen & PaymentChannelSelectorSheet (CUST-17)', () {
    testWidgets('shows empty state when no cart items are selected', (
      tester,
    ) async {
      final cart = CartController();
      final location = LocationController();
      final session = AppSessionController();
      final orderController = ProductOrderController();
      addTearDown(() {
        cart.dispose();
        location.dispose();
        session.dispose();
        orderController.dispose();
      });

      await tester.pumpWidget(
        await wrapScreen(
          tester,
          child: ProductCheckoutScreen(
            cartController: cart,
            locationController: location,
            session: session,
            productOrderController: orderController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.text('Belum Ada Item Dipilih'), findsOneWidget);
    });

    testWidgets(
      'switches courier, captures merchant notes, switches payment channel (no S-Pay), and submits checkout preserving unselected items',
      (tester) async {
        final cart = CartController();
        final location = LocationController();
        final session = AppSessionController();
        final orderController = ProductOrderController();
        final routes = <String>[];
        await session.loginDemoRole(ServioRole.customer);
        seedMultiMerchantCart(cart);
        // Unselect MCB so it MUST remain in CartController after checkout.
        cart.toggleSelected('prd-mcb-16a', 'var-mcb-1p');

        addTearDown(() {
          cart.dispose();
          location.dispose();
          session.dispose();
          orderController.dispose();
        });

        await tester.pumpWidget(
          await wrapScreen(
            tester,
            pushedRoutes: routes,
            child: ProductCheckoutScreen(
              cartController: cart,
              locationController: location,
              session: session,
              productOrderController: orderController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Address card shows default seeded address recipient and Ubah opens LocationPickerSheet.
        expect(find.text('Nadia Putri'), findsOneWidget);
        expect(find.text('Ubah'), findsOneWidget);

        await tester.tap(find.text('Ubah'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Lokasi Layanan'), findsOneWidget);
        Navigator.of(tester.element(find.text('Pilih Lokasi Layanan'))).pop();
        await tester.pumpAndSettle();

        // Selected items subtotal = 2*120000 + 45000 = 285000.
        final activeLoc = location.activeLocation;
        final merchantDeliveryQuote =
            ProductCheckoutBuilder.computeMerchantShippingQuote(
              merchantId: 'mrc-sentra-hvac',
              courier: DeliveryCourierOption.merchantDelivery,
              customerLatitude: activeLoc.latitude,
              customerLongitude: activeLoc.longitude,
            );
        final gosendQuote =
            ProductCheckoutBuilder.computeMerchantShippingQuote(
              merchantId: 'mrc-sentra-hvac',
              courier: DeliveryCourierOption.gosend,
              customerLatitude: activeLoc.latitude,
              customerLongitude: activeLoc.longitude,
            );

        final initialGrandTotal =
            285000 +
            merchantDeliveryQuote.shippingFee +
            ProductCheckoutBuilder.customerServiceFee +
            ProductPaymentChannel.qris.gatewayFee +
            ProductCheckoutBuilder.taxForServiceFee(
              ProductCheckoutBuilder.customerServiceFee,
            );
        expect(
          find.text(CurrencyFormatter.formatIdr(initialGrandTotal)),
          findsWidgets,
        );

        // Switch courier to GOSEND.
        final gosendFinder = find.byKey(
          const ValueKey('checkout_courier_mrc-sentra-hvac_GOSEND'),
        );
        await tester.scrollUntilVisible(
          gosendFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(gosendFinder);
        await tester.pumpAndSettle();

        final afterGosendTotal =
            initialGrandTotal -
            merchantDeliveryQuote.shippingFee +
            gosendQuote.shippingFee;
        expect(
          find.text(CurrencyFormatter.formatIdr(afterGosendTotal)),
          findsWidgets,
        );

        // Enter merchant note.
        final noteFinder = find.byKey(
          const ValueKey('checkout_note_mrc-sentra-hvac'),
        );
        await tester.scrollUntilVisible(
          noteFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(noteFinder, 'Titip ke satpam depan');
        await tester.pumpAndSettle();

        // Open PaymentChannelSelectorSheet -> verify all 6 channels and NO S-Pay.
        final channelTileFinder = find.byKey(
          const ValueKey('checkout_payment_channel_selector'),
        );
        await tester.scrollUntilVisible(
          channelTileFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(channelTileFinder);
        await tester.pumpAndSettle();

        expect(find.byType(PaymentChannelSelectorSheet), findsOneWidget);
        expect(find.text('BCA Virtual Account'), findsOneWidget);
        expect(find.text('Mandiri Bill / VA'), findsOneWidget);
        expect(find.text('BRI Virtual Account'), findsOneWidget);
        expect(find.text('BNI Virtual Account'), findsOneWidget);
        expect(find.text('Permata Virtual Account'), findsOneWidget);
        expect(find.textContaining('S-Pay'), findsNothing);

        await tester.tap(find.text('BCA Virtual Account'));
        await tester.pumpAndSettle();

        // Gateway fee updated from 1500 -> 4000 (+2500).
        final afterBcaTotal = afterGosendTotal + 2500;
        expect(
          find.text(CurrencyFormatter.formatIdr(afterBcaTotal)),
          findsWidgets,
        );

        // Submit checkout -> Buat Pesanan & Bayar.
        await tester.tap(find.text('Buat Pesanan & Bayar'));
        await tester.pumpAndSettle();

        // Route pushed to /payments/products/:checkoutId.
        expect(
          routes.any((r) => r.startsWith('/payments/products/chk-')),
          isTrue,
        );

        // Checkout created with GOSEND, VA_BCA, and merchant note.
        final createdCheckout = orderController.checkouts.first;
        expect(createdCheckout.paymentChannel, ProductPaymentChannel.vaBca);
        expect(createdCheckout.totalAmount, afterBcaTotal);

        final createdOrder = orderController.findOrderById(
          createdCheckout.orderIds.first,
        )!;
        expect(createdOrder.courier, DeliveryCourierOption.gosend);
        expect(createdOrder.merchantNote, 'Titip ke satpam depan');

        // Unselected MCB remains in CartController; selected items cleared.
        expect(cart.items.length, 1);
        expect(cart.items.first.productId, 'prd-mcb-16a');
      },
    );

    testWidgets(
      'supports recipient editor sheet and safely disposes merchant controllers when merchant is removed',
      (tester) async {
        final cart = CartController();
        final location = LocationController();
        final session = AppSessionController();
        final orderController = ProductOrderController();
        await session.loginDemoRole(ServioRole.customer);
        seedMultiMerchantCart(cart);

        addTearDown(() {
          cart.dispose();
          location.dispose();
          session.dispose();
          orderController.dispose();
        });

        await tester.pumpWidget(
          await wrapScreen(
            tester,
            child: ProductCheckoutScreen(
              cartController: cart,
              locationController: location,
              session: session,
              productOrderController: orderController,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Edit Penerima sheet and update recipient details.
        await tester.tap(find.text('Edit Penerima'));
        await tester.pumpAndSettle();
        expect(find.text('Detail Penerima'), findsOneWidget);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Nadia Putri'),
          'Budi Hartono',
        );
        await tester.tap(find.text('Simpan Detail Penerima'));
        await tester.pumpAndSettle();
        expect(find.text('Budi Hartono'), findsOneWidget);

        // Remove second merchant while mounted -> triggers safe retired controller disposal.
        cart.removeItem('prd-mcb-16a', 'var-mcb-1p');
        await tester.pumpAndSettle();
        expect(find.text('ElektroPart Nusantara'), findsNothing);
      },
    );
  });

  group('Dark Mode 360px + 1.3x textScaler Overflow Safety', () {
    testWidgets(
      'CartScreen, ProductCheckoutScreen, and PaymentChannelSelectorSheet render with zero overflow',
      (tester) async {
        final cart = CartController();
        final location = LocationController();
        final session = AppSessionController();
        final orderController = ProductOrderController();
        await session.loginDemoRole(ServioRole.customer);
        seedMultiMerchantCart(cart);

        addTearDown(() {
          cart.dispose();
          location.dispose();
          session.dispose();
          orderController.dispose();
        });

        // 1. CartScreen at 360px, 1.3x, Dark Mode.
        await tester.pumpWidget(
          await wrapScreen(
            tester,
            theme: AppTheme.dark(),
            width: 360,
            textScale: 1.3,
            child: CartScreen(cartController: cart, session: session),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. ProductCheckoutScreen at 360px, 1.3x, Dark Mode.
        await tester.pumpWidget(
          await wrapScreen(
            tester,
            theme: AppTheme.dark(),
            width: 360,
            textScale: 1.3,
            child: ProductCheckoutScreen(
              cartController: cart,
              locationController: location,
              session: session,
              productOrderController: orderController,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 3. PaymentChannelSelectorSheet at 360px, 1.3x, Dark Mode.
        final channelTileFinder = find.byKey(
          const ValueKey('checkout_payment_channel_selector'),
        );
        await tester.scrollUntilVisible(
          channelTileFinder,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(channelTileFinder);
        await tester.pumpAndSettle();
        expect(find.byType(PaymentChannelSelectorSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
