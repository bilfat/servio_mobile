import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/cart_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_products.dart';
import 'package:servio_mobile/features/account/widgets/address_book_section.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/bookings/screens/booking_wizard_screen.dart';
import 'package:servio_mobile/features/checkout/screens/product_checkout_screen.dart';
import 'package:servio_mobile/features/checkout/screens/product_payment_screen.dart';
import 'package:servio_mobile/features/checkout/widgets/payment_success_view.dart';
import 'package:servio_mobile/features/product_orders/controllers/product_order_controller.dart';
import 'package:servio_mobile/features/product_orders/models/product_order_enums.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_controller.dart';
import 'package:servio_mobile/features/service_orders/screens/service_payment_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/qr_matrix_preview.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';

void main() {
  final copiedClipboard = <String>[];

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    copiedClipboard.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>?;
            final text = args?['text']?.toString();
            if (text != null) copiedClipboard.add(text);
          }
          return null;
        });
  });

  tearDown(() {
    FloatingToast.dismiss();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Widget wrapHost({
    required WidgetTester tester,
    required Widget child,
    List<String>? pushedRoutes,
    ThemeData? theme,
  }) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MaterialApp(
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
    );
  }

  group('Phase 7 Task 5: Address, Checkout, Booking & Payment Parity', () {
    testWidgets(
      'AddressBookSection pre-fills initialAddress on Ubah, enforces recipient & phone, saves RT/RW, Kode Pos, & Lainnya label',
      (tester) async {
        final location = LocationController();
        addTearDown(location.dispose);

        await tester.pumpWidget(
          wrapHost(
            tester: tester,
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AddressBookSection(locationController: location),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Ubah').first);
        await tester.pumpAndSettle();

        // Pre-filled recipient and street from saved address
        expect(find.textContaining('Ubah Alamat'), findsOneWidget);
        expect(
          find.widgetWithText(TextFormField, location.savedAddresses.first.recipientName),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('address_gps_autofill_btn')), findsOneWidget);
        expect(find.byKey(const ValueKey('address_map_pin_canvas')), findsOneWidget);

        // Select 'Lainnya' label and fill custom label + RT/RW + Kode Pos
        await tester.tap(find.text('Lainnya'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('address_custom_label_field')),
          'Studio Kerja',
        );

        final rtRwField = find.byKey(const ValueKey('address_rtrw_field'));
        await tester.ensureVisible(rtRwField);
        await tester.enterText(rtRwField, '007/003');

        final postalField = find.byKey(const ValueKey('address_postal_field'));
        await tester.ensureVisible(postalField);
        await tester.enterText(postalField, '12168');

        // Clear recipient to prove validation blocks submit
        final recField = find.byKey(const ValueKey('address_recipient_field'));
        await tester.ensureVisible(recField);
        await tester.pumpAndSettle();
        await tester.enterText(recField, '');

        final sheetScroll = find.byType(Scrollable).last;
        await tester.drag(sheetScroll, const Offset(0, -600));
        await tester.pumpAndSettle();
        final submitBtn = find.text('Simpan & Gunakan Alamat');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        await tester.drag(sheetScroll, const Offset(0, 300));
        await tester.pumpAndSettle();
        expect(find.textContaining('Nama penerima'), findsWidgets);

        await tester.ensureVisible(recField);
        await tester.pumpAndSettle();
        await tester.enterText(recField, 'Nadia Kustom');
        await tester.drag(sheetScroll, const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        final updated = location.savedAddresses.first;
        expect(updated.label, 'Studio Kerja');
        expect(updated.recipientName, 'Nadia Kustom');
        expect(updated.rtRw, '007/003');
        expect(updated.postalCode, '12168');
      },
    );

    testWidgets(
      'ProductCheckoutScreen supports 9-field recipient sync to LocationController, Buku Alamat link, and quote error recovery',
      (tester) async {
        final cart = CartController();
        final location = LocationController();
        final session = AppSessionController();
        final orders = ProductOrderController();
        final pushed = <String>[];
        await session.loginDemoRole(ServioRole.customer);
        final prod = MockProducts.all.first;
        final v = prod.variants.first;
        cart.addItem(
          productId: prod.id,
          variantId: v.id,
          title: prod.title,
          variantName: v.name,
          merchantId: prod.merchantId,
          merchantName: prod.merchantName,
          unitPrice: v.price,
          stock: v.stock,
        );

        addTearDown(() {
          cart.dispose();
          location.dispose();
          session.dispose();
          orders.dispose();
        });

        await tester.pumpWidget(
          wrapHost(
            tester: tester,
            pushedRoutes: pushed,
            child: ProductCheckoutScreen(
              cartController: cart,
              locationController: location,
              session: session,
              productOrderController: orders,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // /profile/addresses shortcut button exists
        await tester.tap(
          find.byKey(const ValueKey('checkout_manage_addresses_btn')),
        );
        await tester.pumpAndSettle();
        expect(pushed, contains(RouteNames.profileAddresses));
        await tester.pageBack();
        await tester.pumpAndSettle();

        // Open 9-field Edit Penerima modal and verify RT/RW & Postal sync
        await tester.tap(find.text('Edit Penerima'));
        await tester.pumpAndSettle();
        final modalScroll = find.byType(Scrollable).last;
        await tester.drag(modalScroll, const Offset(0, -350));
        await tester.pumpAndSettle();
        final rtField = find.byKey(const ValueKey('checkout_rtrw_field'));
        await tester.ensureVisible(rtField);
        await tester.enterText(rtField, '011/005');
        await tester.tap(find.text('Simpan Detail Penerima'));
        await tester.pumpAndSettle();

        expect(
          location.savedAddresses.any((a) => a.rtRw == '011/005'),
          isTrue,
        );

        // Simulate quote error -> blocks submit -> retry clears it
        await tester.tap(
          find.byKey(const ValueKey('checkout_quote_diagnostic_btn')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('checkout_quote_error_banner')),
          findsOneWidget,
        );
        await tester.tap(find.text('Coba Hitung Ulang Ongkir'));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('checkout_quote_error_banner')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'BookingWizard renders media thumbnails, per-address coverage badge, serviceMode, 7 quick dates, 4 policy SLA cards, and routes paid survey to /payments/:id',
      (tester) async {
        final orderCtrl = ServiceOrderController();
        final locationCtrl = LocationController();
        final pushed = <String>[];
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        await tester.pumpWidget(
          wrapHost(
            tester: tester,
            pushedRoutes: pushed,
            child: BookingWizardScreen(
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-perbaikan-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1: Add photo and verify visual ServioPhotoPreviewArt thumbnail
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'LG Inverter',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Unit mati total setelah listrik padam',
        );
        final addPhotoBtn = find.byKey(const ValueKey('wizard_add_photo_btn'));
        await tester.ensureVisible(addPhotoBtn);
        await tester.pumpAndSettle();
        await tester.tap(addPhotoBtn);
        await tester.pumpAndSettle();
        expect(find.byType(ServioPhotoPreviewArt), findsOneWidget);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 2: serviceMode selector + per-address Dalam Jangkauan badge in Buku Alamat
        await tester.tap(
          find.byKey(const ValueKey('wizard_service_mode_workshop')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('wizard_address_book_btn')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Dalam Jangkauan'), findsWidgets);
        await tester.tap(find.text('Rumah').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 3: NANTI + 7 quick-date pills
        await tester.tap(find.byKey(const ValueKey('wizard_mode_nanti')));
        await tester.pumpAndSettle();
        for (var i = 0; i < 7; i++) {
          expect(find.byKey(ValueKey('wizard_quick_date_$i')), findsOneWidget);
        }
        await tester.tap(find.byKey(const ValueKey('wizard_quick_date_2')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 4: 4 SLA Policy cards + Booking & Bayar -> /payments/:id
        expect(find.text('Dana Aman di Escrow'), findsOneWidget);
        expect(find.text('Garansi Pengerjaan Resmi'), findsOneWidget);
        expect(find.text('Transparansi Kuotasi & Survei'), findsOneWidget);
        expect(find.text('Teknisi Terverifikasi'), findsOneWidget);
        expect(find.text('Booking & Bayar'), findsOneWidget);

        final qrisBtn = find.byKey(const ValueKey('wizard_pay_QRIS'));
        await tester.ensureVisible(qrisBtn);
        await tester.pumpAndSettle();
        await tester.tap(qrisBtn);
        await tester.pumpAndSettle();

        final termsBox = find.byKey(const ValueKey('wizard_terms_checkbox'));
        await tester.ensureVisible(termsBox);
        await tester.pumpAndSettle();
        await tester.tap(termsBox);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Booking & Bayar'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('wizard_step_error_banner')), findsNothing);
        final created = orderCtrl.orders.first;
        expect(created.surveyFee, 50000);
        expect(pushed, contains(RouteNames.servicePayment(created.id)));
      },
    );

    testWidgets(
      'Payment screens render QrMatrixPreview, 6s auto-check toggle, Email Receipt resend, Mandiri Bill Biller Code 70012, & Fee Breakdown',
      (tester) async {
        final productOrders = ProductOrderController();
        final cart = CartController();
        final prod = MockProducts.all.first;
        final v = prod.variants.first;
        cart.addItem(
          productId: prod.id,
          variantId: v.id,
          title: prod.title,
          variantName: v.name,
          merchantId: prod.merchantId,
          merchantName: prod.merchantName,
          unitPrice: v.price,
          stock: v.stock,
        );
        final checkout = productOrders.createCheckoutFromCart(
          cartController: cart,
          recipientName: 'Nadia Putri',
          recipientPhone: '081234567890',
          addressStreet: 'Jl. Senopati No. 10',
          cityLabel: 'Jakarta Selatan',
          paymentChannel: ProductPaymentChannel.qris,
        )!;
        final serviceOrders = ServiceOrderController();
        addTearDown(() {
          productOrders.dispose();
          cart.dispose();
          serviceOrders.dispose();
        });

        // 1. ProductPaymentScreen: QrMatrixPreview + 6s auto-check toggle + Email Receipt on PAID
        await tester.pumpWidget(
          wrapHost(
            tester: tester,
            child: ProductPaymentScreen(
              paymentId: checkout.id,
              productOrderController: productOrders,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('product_qris_matrix_preview')),
          findsOneWidget,
        );
        expect(find.byType(QrMatrixPreview), findsOneWidget);

        final toggle = find.byKey(
          const ValueKey('product_payment_autocheck_toggle'),
        );
        await tester.scrollUntilVisible(
          toggle,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect(find.textContaining('Pemeriksaan berjalan'), findsOneWidget);

        // Toggle off before verifying payment cleanly
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cek Status Pembayaran'));
        await tester.pump(const Duration(milliseconds: 1300));
        await tester.pumpAndSettle();
        expect(find.byType(PaymentSuccessView), findsOneWidget);

        final resendBtn = find.byKey(const ValueKey('resend_email_receipt_btn'));
        await tester.scrollUntilVisible(
          resendBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(resendBtn);
        await tester.pumpAndSettle();
        await tester.tap(resendBtn);
        await tester.pumpAndSettle();
        expect(find.text('Dikirim Ulang (1x)'), findsOneWidget);

        // 2. ServicePaymentScreen (ord-105): QrMatrixPreview + Mandiri Bill 70012 + Admin Gratis
        await tester.pumpWidget(
          wrapHost(
            tester: tester,
            child: ServicePaymentScreen(
              paymentId: 'ord-105',
              serviceOrderController: serviceOrders,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('service_qris_matrix_preview')),
          findsOneWidget,
        );
        await tester.scrollUntilVisible(
          find.text('Biaya Admin Kanal Pembayaran'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Biaya Admin Kanal Pembayaran'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Mandiri Virtual Account'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Mandiri Virtual Account'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mandiri Virtual Account'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('70012'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('70012'), findsOneWidget);
        final copyBillerBtn = find.byKey(
          const ValueKey('service_copy_biller_code_btn'),
        );
        await tester.ensureVisible(copyBillerBtn);
        await tester.pumpAndSettle();
        await tester.tap(copyBillerBtn);
        await tester.pumpAndSettle();
        expect(copiedClipboard, contains('70012'));
      },
    );
  });
}
