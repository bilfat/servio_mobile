import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_guide_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_profile_hub_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_photo_gallery_field.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'WorkerProfileHubScreen toggles availability/GPS, hides competencies, and opens WorkerGuideScreen 4 tabs',
    (tester) async {
      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.worker);
      final themeController = ThemeController();
      final controller = WorkerPortalController();
      var openedGuide = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: WorkerProfileHubScreen(
              session: session,
              themeController: themeController,
              controller: controller,
              onOpenGuide: () => openedGuide = true,
              onLogout: () {},
            ),
          ),
        ),
      );

      expect(find.text('Ahmad Teknisi'), findsOneWidget);
      expect(find.textContaining('Layanan Dikuasai'), findsNothing);
      final gpsBtn = find.text('Hentikan Pelacakan');
      await tester.scrollUntilVisible(
        gpsBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(gpsBtn);
      await tester.pumpAndSettle();
      await tester.tap(gpsBtn);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(controller.gpsTelemetry.isActive, isFalse);

      final guideTile = find.text('Buku Saku Panduan SOP & Batasan Wewenang');
      await tester.scrollUntilVisible(
        guideTile,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(guideTile);
      await tester.pumpAndSettle();
      await tester.tap(guideTile);
      await tester.pumpAndSettle();
      expect(openedGuide, isTrue);

      // Verify WorkerGuideScreen 4 tabs & overflow safety at 360px + 1.3x Dark Mode
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const WorkerGuideScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buka Semua'));
      await tester.pumpAndSettle();
      final roleLockTab = find.text('Batasan Wewenang');
      await tester.ensureVisible(roleLockTab);
      await tester.pumpAndSettle();
      await tester.tap(roleLockTab);
      await tester.pumpAndSettle();
      expect(find.textContaining('10 HAK & WEWENANG'), findsOneWidget);
      final postServiceTab = find.text('Garansi & Uang Aman');
      await tester.ensureVisible(postServiceTab);
      await tester.pumpAndSettle();
      await tester.tap(postServiceTab);
      await tester.pumpAndSettle();
      expect(find.textContaining('Escrow'), findsWidgets);
      final checkInRule = find.text('Absensi Check-In Shift (Wajib GPS)');
      await tester.scrollUntilVisible(
        checkInRule,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(checkInRule, findsOneWidget);
      expect(find.text('Lapor Keterlambatan Perjalanan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'WorkerProfileHubScreen displays Provider Naungan, uploads/removes avatar & validates changePassword against session',
    (tester) async {
      addTearDown(() => WorkerPhotoGalleryField.debugImagePickerOverride = null);
      WorkerPhotoGalleryField.debugImagePickerOverride = (source) async => (
        bytes: const <int>[7, 8, 9],
        name: 'seragam_baru.jpg',
      );

      final session = AppSessionController();
      await session.loginDemoRole(ServioRole.worker);
      final themeController = ThemeController();
      final controller = WorkerPortalController(
        organizationNameProvider: () => 'PT Mitra Teknik Nusantara',
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: WorkerProfileHubScreen(
              session: session,
              themeController: themeController,
              controller: controller,
              onLogout: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Provider Naungan displayed prominently
      expect(find.byKey(const Key('worker_profile_org_name')), findsOneWidget);
      expect(find.text('Naungan: PT Mitra Teknik Nusantara'), findsOneWidget);
      expect(find.text('Provider Naungan'), findsOneWidget);
      expect(find.text('Absensi Check-In Shift'), findsOneWidget);

      // Upload avatar via picker override -> updates avatarLabel
      await tester.tap(find.byKey(const Key('worker_avatar_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('worker_avatar_camera_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(controller.avatarLabel, 'seragam_baru.jpg');
      expect(session.currentUser?.avatarLabel, 'seragam_baru.jpg');

      // Remove avatar -> clears avatarLabel & avatarUrl
      await tester.tap(find.byKey(const Key('worker_avatar_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('worker_avatar_remove_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(controller.avatarLabel, isNull);
      expect(session.currentUser?.avatarUrl, isNull);

      // Change password form -> wrong old password shows inline error, correct succeeds
      final pwdTile = find.text('Ubah Kata Sandi / Keamanan');
      await tester.scrollUntilVisible(
        pwdTile,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(pwdTile);
      await tester.tap(pwdTile);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('worker_old_password_field')),
        'salah123',
      );
      await tester.enterText(
        find.byKey(const Key('worker_new_password_field')),
        'baru12345',
      );
      await tester.tap(find.byKey(const Key('worker_save_password_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('tidak sesuai'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('worker_old_password_field')),
        MockAuthUsers.demoPassword,
      );
      await tester.tap(find.byKey(const Key('worker_save_password_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('worker_save_password_btn')), findsNothing);
    },
  );
}
