import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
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
        final account = AccountHubController();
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
        final location = LocationController();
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

        expect(find.text('Profil & Buku Alamat'), findsOneWidget);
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
        final account = AccountHubController();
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
        final location = LocationController();
        final account = AccountHubController();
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
}
