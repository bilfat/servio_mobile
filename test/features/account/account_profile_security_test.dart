import 'dart:async';
import 'dart:convert';
import '../../fixtures/test_seeded_controllers.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/account/screens/customer_account_hub_tab.dart';
import 'package:servio_mobile/features/account/screens/profile_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/security_screen.dart';
import 'package:servio_mobile/features/account/widgets/edit_profile_sheet.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/location/services/address_api_service.dart';
import 'package:servio_mobile/features/location/services/emsifa_region_service.dart';
import 'package:servio_mobile/features/location/widgets/address_cascading_form.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('CustomerAccountHubTab (CUST-27 Shopee Style)', () {
    testWidgets(
      'displays Guest prompt + Support/FAQ links when Guest, and full Shopee Account Hub for Customer',
      (tester) async {
        final session = AppSessionController();
        final theme = ThemeController();
        final account = createSeededAccountHubController();
        addTearDown(() {
          session.dispose();
          theme.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: CustomerAccountHubTab(
                session: session,
                themeController: theme,
                accountController: account,
                onLogin: () {},
                onRegister: () {},
                onLogout: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Tamu Servio'), findsOneWidget);
        expect(find.text('Pusat Bantuan 24/7'), findsOneWidget);
        expect(find.text('Cara Kerja & SOP'), findsOneWidget);
        expect(find.text('FAQ & Perlindungan'), findsOneWidget);

        await session.loginDemoRole(ServioRole.customer);
        await tester.pumpAndSettle();

        expect(find.text('Rina Pelanggan'), findsOneWidget);
        expect(find.text('Lengkapi NIK'), findsOneWidget);
        expect(find.text('Pesanan Saya'), findsOneWidget);
        expect(find.text('Dompet & Perlindungan'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Aktivitas & Pengaturan Akun'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Aktivitas & Pengaturan Akun'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Keluar Akun'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Keluar Akun'), findsOneWidget);
      },
    );
  });

  group('ProfileDetailScreen & AddressBookSection (CUST-27)', () {
    testWidgets(
      'displays 6 identity boxes, supports EditProfileSheet, write-once NIK completion, and Address Book CRUD',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final location = createSeededLocationController();
        addTearDown(() {
          session.dispose();
          location.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Ubah Profil'), findsOneWidget);
        expect(find.text('customer@servio.id'), findsOneWidget);
        expect(find.text('Lengkapi NIK (16 Digit)'), findsOneWidget);

        // Complete permanent 16-digit NIK
        await tester.tap(find.text('Lengkapi NIK (16 Digit)'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complete_nik_field')),
          '3174012345678901',
        );
        await tester.tap(find.text('Simpan NIK Permanen'));
        await tester.pumpAndSettle();
        expect(session.currentUser?.nik, '3174012345678901');
        expect(find.text('Lengkapi NIK (16 Digit)'), findsNothing);
        FloatingToast.dismiss();

        // Edit Profile
        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();
        expect(find.byType(EditProfileSheet), findsOneWidget);
        await tester.enterText(
          find.byKey(const Key('edit_profile_name_field')),
          'Rina Suryani',
        );
        await tester.ensureVisible(find.text('Simpan Perubahan'));
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pumpAndSettle();
        expect(session.currentUser?.name, 'Rina Suryani');
        FloatingToast.dismiss();

        // Promote second address to default and delete first address with confirmation
        final makeDefaultBtn = find.text('Jadikan Utama').first;
        await tester.scrollUntilVisible(
          makeDefaultBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(makeDefaultBtn);
        await tester.pumpAndSettle();
        await tester.tap(makeDefaultBtn);
        await tester.pumpAndSettle();
        expect(
          location.savedAddresses.firstWhere((a) => a.id == 'addr-jakbar-2').isDefault,
          isTrue,
        );
        FloatingToast.dismiss();

        final deleteBtn = find.byTooltip('Hapus alamat').first;
        await tester.scrollUntilVisible(
          deleteBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(deleteBtn);
        await tester.pumpAndSettle();
        await tester.tap(deleteBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(location.savedAddresses.length, 1);
      },
    );
  });

  group('SecurityScreen (CUST-27)', () {
    testWidgets(
      'changes password (min 8) + revokes active sessions and excludes 2FA/PIN UI',
      (tester) async {
        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final account = createSeededAccountHubController();
        addTearDown(() {
          session.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: SecurityScreen(
              session: session,
              accountController: account,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Keamanan & Sesi Perangkat'), findsOneWidget);
        expect(find.textContaining('2FA'), findsNothing);
        expect(find.textContaining('PIN Transaksi'), findsNothing);
        expect(find.text('Perangkat Ini'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('security_old_password_field')),
          MockAuthUsers.demoPassword,
        );
        await tester.enterText(
          find.byKey(const Key('security_new_password_field')),
          'newpass999',
        );
        await tester.enterText(
          find.byKey(const Key('security_confirm_password_field')),
          'newpass999',
        );
        await tester.scrollUntilVisible(
          find.text('Simpan Kata Sandi'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Simpan Kata Sandi'));
        await tester.pumpAndSettle();
        // Changing password revokes other sessions automatically
        expect(account.deviceSessions.length, 1);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across Account Hub, Profile & Security',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final session = AppSessionController();
        await session.loginDemoRole(ServioRole.customer);
        final theme = ThemeController();
        final location = createSeededLocationController();
        final account = createSeededAccountHubController();
        addTearDown(() {
          session.dispose();
          theme.dispose();
          location.dispose();
          account.dispose();
        });

        for (final screen in [
          Scaffold(
            body: CustomerAccountHubTab(
              session: session,
              themeController: theme,
              accountController: account,
              onLogin: () {},
              onRegister: () {},
              onLogout: () {},
            ),
          ),
          ProfileDetailScreen(session: session, locationController: location),
          SecurityScreen(session: session, accountController: account),
        ]) {
          await tester.pumpWidget(
            _wrapTest(themeMode: ThemeMode.dark, textScale: 1.3, child: screen),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Task 5 Live Identity & Emsifa Widget Wiring', () {
    testWidgets(
      'AddressCascadingForm loads Emsifa cascade, recovers via Retry on HTTP error, and submits village + postal code',
      (tester) async {
        var shouldFailProvinces = true;
        final regionClient = MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/provinces.json')) {
            if (shouldFailProvinces) {
              return http.Response('Upstream error', 502);
            }
            return http.Response(
              jsonEncode([
                {'id': '32', 'name': 'JAWA BARAT'},
              ]),
              200,
            );
          }
          if (path.endsWith('/regencies/32.json')) {
            return http.Response(
              jsonEncode([
                {'id': '3273', 'province_id': '32', 'name': 'KOTA BANDUNG'},
              ]),
              200,
            );
          }
          if (path.endsWith('/districts/3273.json')) {
            return http.Response(
              jsonEncode([
                {'id': '327301', 'regency_id': '3273', 'name': 'COBLONG'},
              ]),
              200,
            );
          }
          if (path.endsWith('/villages/327301.json')) {
            return http.Response(
              jsonEncode([
                {'id': '3273011001', 'district_id': '327301', 'name': 'DAGO'},
              ]),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        final regionService = EmsifaRegionService(httpClient: regionClient);
        addTearDown(regionService.close);

        SavedAddress? submitted;
        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AddressCascadingForm(
                  isCustomer: true,
                  regionService: regionService,
                  enableOfflineFallback: false,
                  onSubmit: (addr) => submitted = addr,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('emsifa_error_banner')), findsOneWidget);
        shouldFailProvinces = false;
        await tester.tap(find.byKey(const ValueKey('emsifa_retry_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('emsifa_error_banner')), findsNothing);

        await tester.tap(find.byKey(const ValueKey('address_province_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('JAWA BARAT').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('address_city_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('KOTA BANDUNG').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('address_district_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('COBLONG').last);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('address_village_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('DAGO').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const ValueKey('address_street_field')),
          'Jl. Ir. H. Juanda No. 88',
        );
        final submitBtn = find.byKey(const ValueKey('address_submit_btn'));
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: submitBtn,
            matching: find.text('Simpan & Gunakan Alamat'),
          ),
        );
        await tester.pumpAndSettle();

        expect(submitted, isNotNull);
        expect(submitted!.province, 'JAWA BARAT');
        expect(submitted!.city, 'KOTA BANDUNG');
        expect(submitted!.district, 'COBLONG');
        expect(submitted!.village, 'DAGO');
        expect(submitted!.postalCode, '40135');
        expect(submitted!.resolvedCityCode, 'BANDUNG');
      },
    );

    testWidgets(
      'AddressCascadingForm normalizes mixed-case edit address with Emsifa without DropdownButton assertion',
      (tester) async {
        final regionClient = MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/provinces.json')) {
            return http.Response(
              jsonEncode([
                {'id': '31', 'name': 'DKI JAKARTA'},
              ]),
              200,
            );
          }
          if (path.endsWith('/regencies/31.json')) {
            return http.Response(
              jsonEncode([
                {
                  'id': '3174',
                  'province_id': '31',
                  'name': 'KOTA JAKARTA SELATAN',
                },
              ]),
              200,
            );
          }
          if (path.endsWith('/districts/3174.json')) {
            return http.Response(
              jsonEncode([
                {'id': '317407', 'regency_id': '3174', 'name': 'KEBAYORAN BARU'},
              ]),
              200,
            );
          }
          if (path.endsWith('/villages/317407.json')) {
            return http.Response(
              jsonEncode([
                {'id': '3174071001', 'district_id': '317407', 'name': 'SENAYAN'},
              ]),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        final regionService = EmsifaRegionService(httpClient: regionClient);
        addTearDown(regionService.close);

        SavedAddress? submitted;
        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AddressCascadingForm(
                  isCustomer: true,
                  regionService: regionService,
                  enableOfflineFallback: false,
                  initialAddress: const SavedAddress(
                    id: 'addr-edit-1',
                    label: 'Rumah',
                    recipientName: 'Rina',
                    phone: '081234567890',
                    province: 'DKI Jakarta',
                    city: 'Jakarta Selatan',
                    district: 'Kebayoran Baru',
                    village: 'Senayan',
                    postalCode: '12190',
                    streetAddress: 'Jl. Senopati No. 12',
                    latitude: -6.2442,
                    longitude: 106.7988,
                  ),
                  onSubmit: (addr) => submitted = addr,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('address_province_dropdown')),
            matching: find.text('DKI JAKARTA'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('address_city_dropdown')),
            matching: find.text('KOTA JAKARTA SELATAN'),
          ),
          findsOneWidget,
        );

        final submitBtn = find.byKey(const ValueKey('address_submit_btn'));
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: submitBtn,
            matching: find.text('Simpan & Gunakan Alamat'),
          ),
        );
        await tester.pumpAndSettle();

        expect(submitted, isNotNull);
        expect(submitted!.province, 'DKI JAKARTA');
        expect(submitted!.city, 'KOTA JAKARTA SELATAN');
        expect(submitted!.district, 'KEBAYORAN BARU');
        expect(submitted!.village, 'SENAYAN');
      },
    );

    testWidgets(
      'AddressCascadingForm GPS autofill updates Province dropdown value and submits cleanly',
      (tester) async {
        final regionClient = MockClient((request) async {
          if (request.url.path.endsWith('/provinces.json')) {
            return http.Response(
              jsonEncode([
                {'id': '32', 'name': 'JAWA BARAT'},
              ]),
              200,
            );
          }
          return http.Response('[]', 200);
        });

        final regionService = EmsifaRegionService(httpClient: regionClient);
        addTearDown(regionService.close);

        SavedAddress? submitted;
        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AddressCascadingForm(
                  isCustomer: true,
                  regionService: regionService,
                  enableOfflineFallback: false,
                  onSubmit: (addr) => submitted = addr,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final gpsBtn = find.byKey(const ValueKey('address_gps_autofill_btn'));
        await tester.ensureVisible(gpsBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: gpsBtn,
            matching: find.text('Gunakan GPS Saat Ini (Isi Wilayah Otomatis)'),
          ),
        );
        await tester.pumpAndSettle();
        FloatingToast.dismiss();

        expect(
          find.descendant(
            of: find.byKey(const ValueKey('address_province_dropdown')),
            matching: find.text('DKI Jakarta'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('address_city_dropdown')),
            matching: find.text('Jakarta Selatan'),
          ),
          findsOneWidget,
        );

        final submitBtn = find.byKey(const ValueKey('address_submit_btn'));
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: submitBtn,
            matching: find.text('Simpan & Gunakan Alamat'),
          ),
        );
        await tester.pumpAndSettle();

        expect(submitted, isNotNull);
        expect(submitted!.province, 'DKI Jakarta');
        expect(submitted!.city, 'Jakarta Selatan');
        expect(submitted!.district, 'Kebayoran Baru');
        expect(submitted!.village, 'Senayan');
        expect(submitted!.postalCode, '12190');
      },
    );

    testWidgets(
      'AddressCascadingForm ignores stale out-of-order Emsifa response after switching Province',
      (tester) async {
        final slowProvinceARegencies = Completer<http.Response>();
        final regionClient = MockClient((request) async {
          final path = request.url.path;
          if (path.endsWith('/provinces.json')) {
            return http.Response(
              jsonEncode([
                {'id': '31', 'name': 'DKI JAKARTA'},
                {'id': '32', 'name': 'JAWA BARAT'},
              ]),
              200,
            );
          }
          if (path.endsWith('/regencies/31.json')) {
            return slowProvinceARegencies.future;
          }
          if (path.endsWith('/regencies/32.json')) {
            return http.Response(
              jsonEncode([
                {'id': '3273', 'province_id': '32', 'name': 'KOTA BANDUNG'},
              ]),
              200,
            );
          }
          return http.Response('[]', 200);
        });

        final regionService = EmsifaRegionService(httpClient: regionClient);
        addTearDown(regionService.close);

        await tester.pumpWidget(
          _wrapTest(
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: AddressCascadingForm(
                  isCustomer: true,
                  regionService: regionService,
                  enableOfflineFallback: false,
                  onSubmit: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Select Province A (regencies request stays in-flight).
        await tester.tap(find.byKey(const ValueKey('address_province_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('DKI JAKARTA').last);
        await tester.pump();

        // Quickly switch to Province B before Province A regencies resolves.
        await tester.tap(find.byKey(const ValueKey('address_province_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('JAWA BARAT').last);
        await tester.pumpAndSettle();

        // Now resolve stale Province A regencies response out of order.
        slowProvinceARegencies.complete(
          http.Response(
            jsonEncode([
              {
                'id': '3174',
                'province_id': '31',
                'name': 'KOTA JAKARTA SELATAN',
              },
            ]),
            200,
          ),
        );
        await tester.pumpAndSettle();

        // City dropdown must still hold Province B's child list, not Province A's.
        await tester.tap(find.byKey(const ValueKey('address_city_dropdown')));
        await tester.pumpAndSettle();
        expect(find.text('KOTA BANDUNG'), findsWidgets);
        expect(find.text('KOTA JAKARTA SELATAN'), findsNothing);
      },
    );

    testWidgets(
      'ProfileDetailScreen, AddressBookSection & SecurityScreen execute live Identity Service calls',
      (tester) async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('live_test_token');

        final addresses = <Map<String, dynamic>>[
          {
            'id': 'addr-1',
            'label': 'Rumah',
            'recipientName': 'Rina Live',
            'phone': '081234567890',
            'addressLine': 'Jl. Melawai No. 1',
            'province': 'DKI JAKARTA',
            'city': 'KOTA JAKARTA SELATAN',
            'district': 'KEBAYORAN BARU',
            'village': 'MELAWAI',
            'postalCode': '12160',
            'latitude': -6.2442,
            'longitude': 106.7988,
            'isDefault': true,
          },
          {
            'id': 'addr-2',
            'label': 'Kantor',
            'recipientName': 'Rina Live',
            'phone': '081234567890',
            'addressLine': 'Jl. Palmerah No. 9',
            'province': 'DKI JAKARTA',
            'city': 'KOTA JAKARTA BARAT',
            'district': 'PALMERAH',
            'village': 'KEMANGGISAN',
            'postalCode': '11480',
            'latitude': -6.2019,
            'longitude': 106.7815,
            'isDefault': false,
          },
        ];
        final sessions = <Map<String, dynamic>>[
          {
            'id': 's-1',
            'device_name': 'Pixel 8',
            'created_ip': '10.0.2.2',
            'last_seen_at': '2026-12-07T08:00:00Z',
            'current': true,
          },
          {
            'id': 's-2',
            'device_name': 'Chrome Web',
            'created_ip': '127.0.0.1',
            'last_seen_at': '2026-12-07T07:00:00Z',
            'current': false,
          },
        ];

        final calls = <String>[];
        final mockClient = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          final path = request.url.path;
          if (request.method == 'POST' && path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'token': 'live_test_token',
                  'user': {
                    'id': 'usr-live-1',
                    'fullName': 'Rina Live',
                    'email': 'rina.live@servio.id',
                    'phone': '081234567890',
                    'role': 'CUSTOMER',
                    'status': 'ACTIVE',
                  },
                },
              }),
              200,
            );
          }
          if (request.method == 'GET' && path.endsWith('/profiles/me')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'usr-live-1',
                  'name': 'Rina Refreshed',
                  'email': 'rina.live@servio.id',
                  'phone': '081234567890',
                  'account_status': 'ACTIVE',
                },
              }),
              200,
            );
          }
          if (request.method == 'POST' && path.endsWith('/profiles/me/avatar')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'photo_url': '/storage/avatars/live_avatar.png'},
              }),
              200,
            );
          }
          if (request.method == 'POST' && path.endsWith('/identity/customer/nik')) {
            return http.Response(
              jsonEncode({
                'success': false,
                'code': 'IDENTITY_NIK_PERMANENTLY_LOCKED',
                'message': 'NIK sudah terkunci permanen dan tidak dapat diubah.',
              }),
              409,
            );
          }
          if (request.method == 'GET' && path.endsWith('/me/addresses')) {
            return http.Response(jsonEncode({'success': true, 'data': addresses}), 200);
          }
          if (request.method == 'PATCH' && path.endsWith('/me/addresses/addr-2')) {
            addresses[0]['isDefault'] = false;
            addresses[1]['isDefault'] = true;
            return http.Response(
              jsonEncode({'success': true, 'data': addresses[1]}),
              200,
            );
          }
          if (request.method == 'GET' && path.endsWith('/auth/sessions')) {
            return http.Response(
              jsonEncode({'success': true, 'data': {'items': sessions}}),
              200,
            );
          }
          if (request.method == 'DELETE' && path.endsWith('/auth/sessions/s-2')) {
            sessions.removeWhere((s) => s['id'] == 's-2');
            return http.Response('', 204);
          }
          if (request.method == 'POST' && path.endsWith('/auth/logout-all')) {
            return http.Response('', 204);
          }
          return http.Response('Not Found', 404);
        });

        final apiClient = ApiClient(httpClient: mockClient, tokenStorage: tokenStorage);
        final authService = AuthApiService(
          client: apiClient,
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        );
        final session = AppSessionController(
          authService: authService,
          tokenStorage: tokenStorage,
          enableLocalDemoFallback: false,
        );
        await session.loginWithCredentials(
          email: 'rina.live@servio.id',
          password: 'password123',
        );
        final location = LocationController(
          addressService: AddressApiService(
            client: apiClient,
            tokenStorage: tokenStorage,
            baseUrl: 'http://127.0.0.1:8001/api/v1',
          ),
        );
        final account = AccountHubController(authService: authService);
        addTearDown(() {
          session.dispose();
          location.dispose();
          account.dispose();
        });

        await tester.pumpWidget(
          _wrapTest(
            child: ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Rina Refreshed'), findsWidgets);
        expect(calls, contains('GET /api/v1/profiles/me'));
        expect(calls, contains('GET /api/v1/me/addresses'));

        // Avatar upload
        await tester.tap(find.byKey(const ValueKey('profile_avatar_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Foto Studio A'));
        await tester.pumpAndSettle();
        expect(session.currentUser?.avatarUrl, '/storage/avatars/live_avatar.png');
        FloatingToast.dismiss();

        // 409 NIK permanently locked inline error
        await tester.tap(find.text('Lengkapi NIK (16 Digit)'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complete_nik_field')),
          '3174012345678901',
        );
        await tester.tap(find.text('Simpan NIK Permanen'));
        await tester.pumpAndSettle();
        expect(find.textContaining('terkunci permanen'), findsOneWidget);
        Navigator.of(
          tester.element(find.byKey(const Key('complete_nik_field'))),
        ).pop();
        await tester.pumpAndSettle();

        // AddressBookSection set default remote
        final makeDefaultBtn = find.text('Jadikan Utama').first;
        await tester.scrollUntilVisible(
          makeDefaultBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(makeDefaultBtn);
        await tester.pumpAndSettle();
        await tester.tap(makeDefaultBtn);
        await tester.pumpAndSettle();
        expect(calls, contains('PATCH /api/v1/me/addresses/addr-2'));
        FloatingToast.dismiss();

        // SecurityScreen live sessions + revoke single + logout-all
        var loggedOutAllCalled = false;
        await tester.pumpWidget(
          _wrapTest(
            child: SecurityScreen(
              session: session,
              accountController: account,
              onLoggedOutAll: () => loggedOutAllCalled = true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Chrome Web'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Chrome Web'), findsOneWidget);

        final revokeSingleBtn = find.text('Cabut Akses');
        await tester.ensureVisible(revokeSingleBtn);
        await tester.pumpAndSettle();
        await tester.tap(revokeSingleBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ya, Cabut'));
        await tester.pumpAndSettle();
        expect(calls, contains('DELETE /api/v1/auth/sessions/s-2'));
        expect(find.text('Chrome Web'), findsNothing);
        FloatingToast.dismiss();

        final revokeAllBtn = find.text('Cabut Semua Sesi Lain');
        await tester.scrollUntilVisible(
          revokeAllBtn,
          -150,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(revokeAllBtn);
        await tester.pumpAndSettle();
        await tester.tap(revokeAllBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ya, Cabut'));
        await tester.pumpAndSettle();
        expect(calls, contains('POST /api/v1/auth/logout-all'));
        expect(loggedOutAllCalled, isTrue);
      },
    );
  });
}
