import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/location/widgets/location_picker_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  Widget buildSheetHost({
    required LocationController controller,
    required bool isCustomer,
    ThemeData? theme,
    double textScale = 1.0,
  }) {
    return MediaQuery(
      data: MediaQueryData(
        size: const Size(360, 740),
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => LocationPickerSheet.show(
                  context,
                  locationController: controller,
                  isCustomer: isCustomer,
                ),
                child: const Text('Buka Lokasi'),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('LocationPickerSheet', () {
    testWidgets(
      'displays 80 km coverage banner, simulates GPS detect, and selects saved address for customer',
      (tester) async {
        final controller = createSeededLocationController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetHost(controller: controller, isCustomer: true),
        );

        await tester.tap(find.text('Buka Lokasi'));
        await tester.pumpAndSettle();

        expect(find.textContaining('80 km'), findsOneWidget);
        expect(find.text('Rumah'), findsOneWidget);
        expect(find.text('Kantor'), findsOneWidget);
        expect(find.text('Utama'), findsOneWidget);

        await tester.tap(find.text('Gunakan GPS Saat Ini'));
        await tester.pumpAndSettle();

        expect(controller.isGpsActive, isTrue);
        expect(controller.activeLocation.cityCode, 'JKT-SELATAN');

        await tester.tap(find.text('Kantor'));
        await tester.pumpAndSettle();

        expect(controller.isGpsActive, isFalse);
        expect(controller.activeLocation.cityCode, 'JKT-BARAT');
        expect(find.text('Gunakan GPS Saat Ini'), findsNothing);
      },
    );

    testWidgets(
      'guest mode shows guest hint and allows quick-picking an official city',
      (tester) async {
        final controller = createSeededLocationController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetHost(controller: controller, isCustomer: false),
        );

        await tester.tap(find.text('Buka Lokasi'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Mode Tamu'), findsOneWidget);
        expect(find.text('Utama'), findsNothing);

        final bandungChip = find.text('Bandung');
        await tester.ensureVisible(bandungChip);
        await tester.tap(bandungChip);
        await tester.pumpAndSettle();

        expect(controller.activeLocation.cityCode, 'BANDUNG');
        expect(controller.activeLocation.label, 'Bandung');
      },
    );

    testWidgets(
      'validates cascading address form, cascades Provinsi -> Kota -> Kecamatan, and saves new address',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = createSeededLocationController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          buildSheetHost(
            controller: controller,
            isCustomer: true,
            theme: AppTheme.dark(),
            textScale: 1.3,
          ),
        );

        await tester.tap(find.text('Buka Lokasi'));
        await tester.pumpAndSettle();

        final expandBtn = find.text('Tambah Alamat Baru');
        await tester.ensureVisible(expandBtn);
        await tester.tap(expandBtn);
        await tester.pumpAndSettle();

        // Trigger validation before filling required street & region dropdowns
        final submitBtn = find.text('Simpan & Gunakan Alamat');
        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.textContaining('wajib'), findsWidgets);

        // First pick DKI Jakarta -> Jakarta Selatan, then switch Provinsi to verify child reset
        final provinceDropdown = find.byKey(
          const ValueKey('address_province_dropdown'),
        );
        await tester.ensureVisible(provinceDropdown);
        await tester.tap(provinceDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('DKI Jakarta').last);
        await tester.pumpAndSettle();

        final cityDropdown = find.byKey(
          const ValueKey('address_city_dropdown'),
        );
        await tester.ensureVisible(cityDropdown);
        await tester.tap(cityDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jakarta Selatan').last);
        await tester.pumpAndSettle();
        expect(find.text('Jakarta Selatan'), findsOneWidget);

        // Switch Provinsi: Jawa Barat -> Jakarta Selatan must reset
        await tester.ensureVisible(provinceDropdown);
        await tester.tap(provinceDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Jawa Barat').last);
        await tester.pumpAndSettle();
        expect(find.text('Jakarta Selatan'), findsNothing);

        // Select Kota/Kabupaten: Bandung
        await tester.ensureVisible(cityDropdown);
        await tester.tap(cityDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bandung').last);
        await tester.pumpAndSettle();

        // Select Kecamatan: Coblong
        final districtDropdown = find.byKey(
          const ValueKey('address_district_dropdown'),
        );
        await tester.ensureVisible(districtDropdown);
        await tester.tap(districtDropdown);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Coblong').last);
        await tester.pumpAndSettle();

        // Enter street address
        final streetField = find.byKey(
          const ValueKey('address_street_field'),
        );
        await tester.ensureVisible(streetField);
        await tester.enterText(streetField, 'Jl. Ir. H. Juanda No. 120');
        await tester.pumpAndSettle();

        // Non-empty invalid optional phone should trigger FormValidators.validatePhone
        final phoneField = find.byKey(
          const ValueKey('address_phone_field'),
        );
        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '12345');
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(find.text('Format nomor telepon tidak valid'), findsOneWidget);

        await tester.ensureVisible(phoneField);
        await tester.enterText(phoneField, '081234567890');
        await tester.pumpAndSettle();

        await tester.ensureVisible(submitBtn);
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(controller.activeLocation.cityCode, 'BANDUNG');
        expect(
          controller.savedAddresses.any(
            (a) => a.streetAddress == 'Jl. Ir. H. Juanda No. 120',
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
