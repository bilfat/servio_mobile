import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/mock_providers_merchants.dart';
import '../../fixtures/mock_services.dart';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/bookings/models/booking_wizard_prefill.dart';
import 'package:servio_mobile/features/bookings/models/booking_wizard_state.dart';
import 'package:servio_mobile/features/bookings/screens/booking_wizard_screen.dart';
import 'package:servio_mobile/features/bookings/screens/bookings_list_screen.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FloatingToast.dismiss();
  });

  Widget wrapScreen({
    required WidgetTester tester,
    required Widget child,
    ThemeData? theme,
    double width = 390,
    double height = 844,
    double textScale = 1.0,
    List<String>? pushedRoutes,
    RouteFactory? onGenerateRoute,
  }) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    return MediaQuery(
      data: MediaQueryData(
        size: Size(width, height),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        key: UniqueKey(),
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
                  body: Text('Route: ${settings.name ?? ''}'),
                ),
              );
            },
        home: child,
      ),
    );
  }

  group('BookingWizardState validation & coverage logic', () {
    test('enforces step validations, 5-attachment cap, and >10MB rejection', () {
      var state = BookingWizardState.initial(
        serviceId: 'srv-perbaikan-ac',
        catalogServices: MockServices.all,
        catalogProviders: MockProvidersMerchants.providers,
      );
      expect(state.isStep1Valid, isFalse);

      state = state.copyWith(brand: 'D', issueDetails: 'AC');
      expect(state.isStep1Valid, isFalse);

      state = state.copyWith(
        brand: 'Daikin',
        issueDetails: 'AC tidak dingin sejak kemarin',
      );
      expect(state.isStep1Valid, isTrue);

      // Reject > 10 MB file
      final oversizeRes = state.tryAddAttachment(
        const BookingAttachment(
          id: 'att-big',
          fileName: 'video_4k.mp4',
          mimeType: 'video/mp4',
          sizeBytes: 11 * 1024 * 1024,
        ),
      );
      expect(oversizeRes.error, isNotNull);
      expect(oversizeRes.state.attachments, isEmpty);

      // Add 5 valid attachments and block 6th
      for (var i = 1; i <= 5; i++) {
        final res = state.tryAddAttachment(
          BookingAttachment(
            id: 'att-$i',
            fileName: 'foto_$i.jpg',
            mimeType: 'image/jpeg',
            sizeBytes: 2 * 1024 * 1024,
          ),
        );
        expect(res.error, isNull);
        state = res.state;
      }
      expect(state.attachments.length, 5);

      final sixthRes = state.tryAddAttachment(
        const BookingAttachment(
          id: 'att-6',
          fileName: 'foto_6.jpg',
          mimeType: 'image/jpeg',
          sizeBytes: 1024 * 1024,
        ),
      );
      expect(sixthRes.error, isNotNull);
      expect(sixthRes.state.attachments.length, 5);

      // Step 2 street < 5 invalid, >= 5 valid
      state = state.copyWith(street: 'Jl. ');
      expect(state.isStep2Valid, isFalse);
      state = state.copyWith(street: 'Jl. Dharmawangsa Raya No. 18');
      expect(state.isStep2Valid, isTrue);

      // Step 4 diagnosisFee > 0 requires BOTH paymentMethod & explicit termsAccepted = true
      expect(state.diagnosisFee, 50000);
      expect(state.termsAccepted, isFalse);
      expect(state.isStep4Valid, isFalse);
      state = state.copyWith(paymentMethod: ServicePaymentMethod.qris);
      expect(state.isStep4Valid, isFalse);
      state = state.copyWith(termsAccepted: true);
      expect(state.isStep4Valid, isTrue);
      state = state.copyWith(termsAccepted: false);
      expect(state.isStep4Valid, isFalse);
    });

    test('evaluates TERJANGKAU vs DI LUAR AREA accurately', () {
      final coveredState = BookingWizardState.initial(
        serviceId: 'srv-cuci-ac',
        catalogServices: MockServices.all,
        catalogProviders: MockProvidersMerchants.providers,
        cityCode: 'JKT-SELATAN',
        cityLabel: 'Jakarta Selatan',
        latitude: -6.2442,
        longitude: 106.7988,
      );
      final coveredEval = coveredState.evaluateCoverage();
      expect(coveredEval.isCovered, isTrue);
      expect(coveredEval.badgeLabel, 'TERJANGKAU');
      expect(coveredEval.code, 'COVERED');

      final outOfAreaState = BookingWizardState.initial(
        serviceId: 'srv-bandung-ac',
        catalogServices: MockServices.all,
        catalogProviders: MockProvidersMerchants.providers,
        cityCode: 'JKT-SELATAN',
        cityLabel: 'Jakarta Selatan',
        latitude: -6.2442,
        longitude: 106.7988,
      );
      final outEval = outOfAreaState.evaluateCoverage();
      expect(outEval.isCovered, isFalse);
      expect(outEval.badgeLabel, 'DI LUAR AREA');
      expect(outEval.code, 'NOT_COVERED');

      // Step 2 must block progression when DI LUAR AREA even with valid street >= 5
      final blockedState = outOfAreaState.copyWith(
        street: 'Jl. Dharmawangsa Raya No. 18',
      );
      expect(blockedState.isStep2Valid, isFalse);
      expect(blockedState.validateStep2(), contains('luar cakupan'));
    });

    test(
      'BookingWizardPrefill clears addressId and syncs coordinates when rebookOrderId or cityCode overrides activeLocation',
      () {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        expect(locationCtrl.activeLocation.cityCode, 'JKT-SELATAN');
        expect(locationCtrl.activeLocation.selectedAddressId, isNotNull);

        // 1. Rebook order in TANGSEL (ord-107) while activeLocation is JKT-SELATAN
        final tangselCity = IndonesiaRegionsMock.findCityByCode('TANGSEL')!;
        final rebookState = BookingWizardPrefill.build(catalogController: createSeededDiscoveryController(), 
          orderController: orderCtrl,
          locationController: locationCtrl,
          rebookOrderId: 'ord-107',
        );
        expect(rebookState.cityCode, 'TANGSEL');
        expect(rebookState.selectedAddressId, isNull);
        expect(rebookState.latitude, tangselCity.latitude);
        expect(rebookState.longitude, tangselCity.longitude);
        expect(rebookState.evaluateCoverage().isCovered, isTrue);

        // 2. Explicit cityCode BANDUNG overrides JKT-SELATAN activeLocation
        final bandungCity = IndonesiaRegionsMock.findCityByCode('BANDUNG')!;
        final bandungState = BookingWizardPrefill.build(catalogController: createSeededDiscoveryController(), 
          orderController: orderCtrl,
          locationController: locationCtrl,
          serviceId: 'srv-bandung-ac',
          cityCode: 'BANDUNG',
        );
        expect(bandungState.cityCode, 'BANDUNG');
        expect(bandungState.cityLabel, 'Bandung');
        expect(bandungState.selectedAddressId, isNull);
        expect(bandungState.latitude, bandungCity.latitude);
        expect(bandungState.longitude, bandungCity.longitude);
        expect(bandungState.evaluateCoverage().isCovered, isTrue);
      },
    );
  });

  group('BookingWizardScreen widget flows', () {
    testWidgets(
      'validates Step 1 fields, enforces 5-attachment cap & >10MB rejection',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-perbaikan-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Langkah 1 dari 4'), findsOneWidget);

        // Attempt to proceed with empty brand & issueDetails
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 1 dari 4'), findsOneWidget);
        expect(find.textContaining('minimal 2 karakter'), findsOneWidget);

        // Enter short brand (<2) and short issue (<5)
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'A',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'AC',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 1 dari 4'), findsOneWidget);

        // Fill valid brand & issueDetails
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_brand_field')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Daikin Inverter',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_issue_field')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'AC bocor air dan tidak dingin',
        );
        await tester.pumpAndSettle();

        // Trigger simulated >10 MB file via picker sheet
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('wizard_open_media_picker_btn')),
          150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('wizard_open_media_picker_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('wizard_sample_oversize_item')),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('10 MB'), findsWidgets);
        expect(find.text('0 / 5'), findsOneWidget);

        // Add 5 valid attachments and verify 6th is blocked
        for (var i = 0; i < 6; i++) {
          await tester.tap(
            find.byKey(const ValueKey('wizard_add_photo_btn')),
          );
          await tester.pumpAndSettle();
        }
        expect(find.text('5 / 5'), findsOneWidget);
        expect(find.textContaining('Maksimal 5'), findsWidgets);

        // Advance to Step 2
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 2 validates street >= 5, selects from Buku Alamat, and displays TERJANGKAU vs DI LUAR AREA',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        // 1. Out of area service (Bandung) while user is in Jakarta Selatan
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-bandung-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Sharp 1 PK',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Perlu cuci rutin unit kamar',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
        expect(find.text('DI LUAR AREA'), findsOneWidget);

        // 2. Covered service + Buku Alamat selection + street < 5 validation
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-cuci-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Daikin Split',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Unit kurang dingin dan kotor',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('TERJANGKAU'), findsOneWidget);

        // Validate street < 5 blocks Step 2
        await tester.enterText(
          find.byKey(const ValueKey('wizard_street_field')),
          'Jl.',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        final step4Texts = tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .whereType<String>()
            .toList();
        expect(
          find.text('Langkah 2 dari 4'),
          findsOneWidget,
          reason: 'Test4 visible texts: $step4Texts',
        );
        expect(find.textContaining('minimal 5 karakter'), findsOneWidget);

        // Open Buku Alamat sheet and pick Kantor (Jakarta Barat)
        await tester.ensureVisible(find.text('Pilih dari Buku Alamat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Pilih dari Buku Alamat'));
        await tester.pumpAndSettle();
        expect(find.text('Buku Alamat'), findsOneWidget);
        await tester.tap(find.text('Kantor'));
        await tester.pumpAndSettle();

        expect(find.text('Jakarta Barat'), findsWidgets);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
      },
    );

    testWidgets(
      'completes 4-step paid booking flow (NANTI + 12 chips + payment + terms) and routes to /orders/:id',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        final pushedRoutes = <String>[];
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        final initialCount = orderCtrl.orders.length;

        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            pushedRoutes: pushedRoutes,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-perbaikan-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Panasonic 1.5 PK',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Indoor meneteskan air terus menerus',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 2 (default address already >= 5 chars)
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 3: Switch to NANTI and verify 12 quick time chips
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('wizard_mode_nanti')));
        await tester.pumpAndSettle();

        for (final slot in BookingWizardState.popularTimes) {
          expect(find.text(slot), findsOneWidget);
        }
        await tester.ensureVisible(find.text('14:00'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('14:00'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 4: Paid survey fee Rp 50.000 requires payment method & terms
        expect(find.text('Langkah 4 dari 4'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsWidgets);
        expect(find.text('QRIS (Semua E-Wallet & Bank)'), findsOneWidget);

        // Try submitting without selecting payment method
        await tester.tap(find.text('Booking & Bayar'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 4 dari 4'), findsOneWidget);

        // Select QRIS with termsAccepted still false -> submit must remain blocked
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_pay_QRIS')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_pay_QRIS')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Booking & Bayar'));
        await tester.pumpAndSettle();
        expect(orderCtrl.orders.length, initialCount);

        // Explicitly check termsAccepted and confirm -> navigates to ServicePaymentScreen
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_terms_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_terms_checkbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Booking & Bayar'));
        await tester.pumpAndSettle();

        expect(orderCtrl.orders.length, initialCount + 1);
        final created = orderCtrl.orders.first;
        expect(created.brand, 'Panasonic 1.5 PK');
        expect(created.surveyFee, 50000);
        expect(created.paymentMethod, ServicePaymentMethod.qris);
        expect(created.scheduledTimeLabel, '14:00 WIB');
        expect(pushedRoutes, contains(RouteNames.servicePayment(created.id)));
      },
    );

    testWidgets(
      'Step 4 hides payment selector when diagnosisFee is Rp 0 and supports rebookOrderId prefill',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        final pushedRoutes = <String>[];
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        // ord-104 is srv-cuci-ac with Daikin Split 1 PK (Kamar Utama) and surveyFee 0
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            pushedRoutes: pushedRoutes,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              rebookOrderId: 'ord-104',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cuci AC Split & Cek Tekanan Freon'), findsOneWidget);
        expect(
          find.text('Daikin Split 1 PK (Kamar Utama)'),
          findsOneWidget,
        );

        // Step 1 -> Step 2 -> Step 3 -> Step 4
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('Langkah 4 dari 4'), findsOneWidget);
        expect(find.text('Rp 0'), findsWidgets);
        expect(find.byKey(const ValueKey('wizard_pay_QRIS')), findsNothing);

        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_terms_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_terms_checkbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Konfirmasi Booking (Gratis)'));
        await tester.pumpAndSettle();

        final created = orderCtrl.orders.first;
        expect(created.surveyFee, 0);
        expect(created.mainStatus, ServiceOrderMainStatus.scheduled);
        expect(pushedRoutes, contains(RouteNames.orderDetail(created.id)));
      },
    );

    testWidgets(
      'supports fallback service picker without serviceId, attachment removal, and providerId prefill',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        // 1. Opened without serviceId -> fallback selector + attachment removal
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Belum Ada Layanan Terpilih'), findsOneWidget);
        await tester.tap(find.text('Pilih Layanan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cuci AC Split & Cek Tekanan Freon'));
        await tester.pumpAndSettle();

        expect(find.text('Cuci AC Split & Cek Tekanan Freon'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_add_video_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_add_video_btn')));
        await tester.pumpAndSettle();
        expect(find.text('1 / 5'), findsOneWidget);

        await tester.tap(find.byTooltip('Hapus lampiran'));
        await tester.pumpAndSettle();
        expect(find.text('0 / 5'), findsOneWidget);

        // 2. Opened with providerId prefill
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              providerId: 'prv-kilat-listrik',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Servis Kulkas 2 Pintu & Penggantian Modul PCB'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Step 2 blocks Lanjut when DI LUAR AREA and unblocks after switching city to Bandung via Ubah Kota / GPS',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-bandung-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Daikin Split 1 PK',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Cuci berkala dan cek freon',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
        expect(find.text('DI LUAR AREA'), findsOneWidget);

        // Attempt to proceed while DI LUAR AREA -> blocked with error banner
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('wizard_step_error_banner')),
          findsOneWidget,
        );
        expect(find.textContaining('luar cakupan'), findsOneWidget);

        // Open Ubah Kota / GPS (LocationPickerSheet) and add Bandung address
        await tester.ensureVisible(find.text('Ubah Kota / GPS'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ubah Kota / GPS'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Tambah Alamat Baru'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Tambah Alamat Baru'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('address_province_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('address_province_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jawa Barat').last);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('address_city_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('address_city_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bandung').last);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('address_district_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('address_district_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Coblong').last);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('address_street_field')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('address_street_field')),
          'Jl. Dago Pakar Raya No. 10',
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan & Gunakan Alamat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan & Gunakan Alamat'));
        await tester.pumpAndSettle();

        // Wizard Step 2 synced to Bandung -> now TERJANGKAU and can advance
        expect(find.text('TERJANGKAU'), findsOneWidget);
        expect(find.text('Bandung'), findsWidgets);

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
      },
    );

    testWidgets(
      'Step 3 wizard_hour_dropdown & wizard_minute_dropdown update scheduled time',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-cuci-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Step 1
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'LG Dual Cool',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'Cuci unit AC kamar tidur',
        );
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 2
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        // Step 3: NANTI + select 19 and 45 from dropdowns
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('wizard_mode_nanti')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_hour_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_hour_dropdown')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('19'),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('19').last);
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_minute_dropdown')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_minute_dropdown')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('45'),
          100,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('45').last);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();

        expect(find.text('Langkah 4 dari 4'), findsOneWidget);
        expect(find.textContaining('19:45 WIB'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_terms_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('wizard_terms_checkbox')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Konfirmasi Booking (Gratis)'));
        await tester.pumpAndSettle();
        expect(orderCtrl.orders.first.scheduledTimeLabel, '19:45 WIB');
      },
    );
  });

  group('BookingsListScreen', () {
    testWidgets(
      'filters across 4 tabs, navigates to Booking Baru & Order Detail, and shows EmptyStateView',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final pushedRoutes = <String>[];
        addTearDown(orderCtrl.dispose);

        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            pushedRoutes: pushedRoutes,
            child: BookingsListScreen(serviceOrderController: orderCtrl),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Booking Baru'), findsOneWidget);
        expect(find.text('Semua'), findsOneWidget);
        expect(find.text('Menunggu Konfirmasi'), findsOneWidget);
        expect(find.text('Dikonfirmasi'), findsOneWidget);
        expect(find.text('Selesai'), findsOneWidget);
        expect(find.text('#SRV-2026-104'), findsOneWidget);

        // Filter Menunggu Konfirmasi (pendingPayment)
        await tester.tap(find.text('Menunggu Konfirmasi'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-104'), findsNothing);

        // Filter Dikonfirmasi (scheduled + inProgress)
        await tester.ensureVisible(find.text('Dikonfirmasi'));
        await tester.tap(find.text('Dikonfirmasi'));
        await tester.pumpAndSettle();
        expect(find.text('#SRV-2026-104'), findsOneWidget);

        // Tap card -> /orders/ord-104
        await tester.tap(find.text('#SRV-2026-104'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.orderDetail('ord-104')));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.orderDetail('ord-104')}')),
        ).pop();
        await tester.pumpAndSettle();

        // Tap Booking Baru -> /bookings/new
        await tester.tap(find.text('Booking Baru'));
        await tester.pumpAndSettle();
        expect(pushedRoutes, contains(RouteNames.bookingsNew));
        Navigator.of(
          tester.element(find.text('Route: ${RouteNames.bookingsNew}')),
        ).pop();
        await tester.pumpAndSettle();

        // Filter Selesai
        await tester.ensureVisible(find.text('Selesai'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Selesai'));
        await tester.pumpAndSettle();
        final hasCompleted = orderCtrl.orders.any(
          (o) => o.mainStatus == ServiceOrderMainStatus.completed,
        );
        if (!hasCompleted) {
          expect(find.byType(EmptyStateView), findsOneWidget);
        }
      },
    );
  });

  group('360px Dark Mode 1.3x textScaler overflow safety', () {
    testWidgets(
      'renders BookingsListScreen and all 4 BookingWizardScreen steps without overflow',
      (tester) async {
        final orderCtrl = createSeededServiceOrderController();
        final locationCtrl = createSeededLocationController();
        addTearDown(() {
          orderCtrl.dispose();
          locationCtrl.dispose();
        });

        // 1. BookingsListScreen
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            width: 360,
            textScale: 1.3,
            theme: AppTheme.dark(),
            child: BookingsListScreen(serviceOrderController: orderCtrl),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // 2. BookingWizardScreen all 4 steps in 360px Dark Mode 1.3x
        await tester.pumpWidget(
          wrapScreen(
            tester: tester,
            width: 360,
            textScale: 1.3,
            theme: AppTheme.dark(),
            child: BookingWizardScreen(catalogController: createSeededDiscoveryController(), 
              serviceOrderController: orderCtrl,
              locationController: locationCtrl,
              serviceId: 'srv-perbaikan-ac',
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Fill Step 1 & advance
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_brand_field')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('wizard_brand_field')),
          'Daikin Split',
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('wizard_issue_field')),
        );
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('wizard_issue_field')),
          'AC berisik dan tidak dingin',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 2 dari 4'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Advance Step 2 -> Step 3
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 3 dari 4'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('wizard_mode_nanti')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Verify quick time chips are >= 48dp tall
        final chipSize = tester.getSize(
          find.byKey(const ValueKey('wizard_slot_08:00')),
        );
        expect(chipSize.height, greaterThanOrEqualTo(48));

        // Advance Step 3 -> Step 4
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Langkah 4 dari 4'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
