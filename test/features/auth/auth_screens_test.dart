import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/auth/screens/forgot_password_screen.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';
import 'package:servio_mobile/features/auth/screens/worker_invitation_screen.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'LoginScreen validates empty fields and logs in Worker to Worker shell',
    (tester) async {
      final session = AppSessionController();
      String? destination;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) {
            destination = s.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Dest')),
            );
          },
          home: LoginScreen(session: session),
        ),
      );

      await tester.tap(find.text('Masuk').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('wajib diisi'), findsWidgets);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'ahmad.teknisi@servio.id',
      );
      await tester.enterText(find.byType(TextFormField).at(1), '12345678');
      await tester.tap(find.text('Masuk').last);
      await tester.pumpAndSettle();

      expect(destination, RouteNames.workerShell);
    },
  );

  testWidgets(
    'LoginScreen shows inline error on invalid password, hides Customer demo button, and logs in Customer via form',
    (tester) async {
      final session = AppSessionController();
      String? destination;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) {
            destination = s.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Dest')),
            );
          },
          home: LoginScreen(session: session),
        ),
      );

      expect(find.text('Masuk sebagai Pelanggan Demo'), findsNothing);
      expect(find.text('Masuk sebagai Teknisi Demo'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).at(0),
        MockAuthUsers.demoCustomerEmail,
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'wrongpass');
      await tester.tap(find.text('Masuk').last);
      await tester.pumpAndSettle();

      expect(find.text('Email atau kata sandi tidak sesuai'), findsOneWidget);
      expect(destination, isNull);

      await tester.enterText(
        find.byType(TextFormField).at(1),
        MockAuthUsers.demoPassword,
      );
      await tester.tap(find.text('Masuk').last);
      await tester.pumpAndSettle();

      expect(destination, RouteNames.customerShell);
      expect(session.isCustomer, isTrue);
    },
  );

  testWidgets(
    'RegisterCustomerScreen completes 2-step Opsi B flow with OTP 123456',
    (tester) async {
      final session = AppSessionController();
      String? destination;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) {
            destination = s.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Home')),
            );
          },
          home: RegisterCustomerScreen(session: session),
        ),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Siti Aminah');
      await tester.enterText(fields.at(1), 'siti@example.com');
      await tester.enterText(fields.at(2), '081234567890');
      await tester.enterText(fields.at(3), 'password123');
      await tester.enterText(fields.at(4), 'password123');

      final checkbox = find.byType(Checkbox);
      await tester.ensureVisible(checkbox);
      await tester.tap(checkbox);
      await tester.pumpAndSettle();

      final submitBtn = find.text('Daftar & Kirim OTP');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(find.textContaining('Verifikasi Kode OTP'), findsOneWidget);
      expect(find.textContaining('Kode Simulasi: 123456'), findsOneWidget);
      final resendBtn = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Kirim Ulang Kode'),
      );
      expect(resendBtn.onPressed, isNull);

      await tester.enterText(find.byType(TextFormField).first, '123456');
      final verifyBtn = find.text('Verifikasi & Masuk');
      await tester.ensureVisible(verifyBtn);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      expect(destination, RouteNames.customerShell);
      expect(session.isCustomer, isTrue);
    },
  );

  testWidgets('ForgotPasswordScreen completes 4-step OTP reset flow', (
    tester,
  ) async {
    final session = AppSessionController();
    String? destination;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        onGenerateRoute: (s) {
          destination = s.name;
          return MaterialPageRoute(
            builder: (_) => const Scaffold(body: Text('Login')),
          );
        },
        home: ForgotPasswordScreen(session: session),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).first,
      MockAuthUsers.demoCustomerEmail,
    );
    await tester.tap(find.text('Kirim Kode Pemulihan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Verifikasi Kode OTP'), findsOneWidget);
    final resendBtn = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Kirim Ulang Kode'),
    );
    expect(resendBtn.onPressed, isNull);

    await tester.enterText(find.byType(TextFormField).first, '123456');
    await tester.tap(find.text('Verifikasi Kode'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Kata Sandi Baru'), findsWidgets);
    await tester.enterText(find.byType(TextFormField).at(0), 'newpass123');
    await tester.enterText(find.byType(TextFormField).at(1), 'newpass123');
    await tester.tap(find.text('Simpan Kata Sandi Baru'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Berhasil'), findsWidgets);
    await tester.tap(find.text('Masuk ke Akun Sekarang'));
    await tester.pumpAndSettle();

    expect(destination, RouteNames.login);
  });

  testWidgets(
    'WorkerInvitationScreen extracts token from full URL and activates Worker to Worker shell',
    (tester) async {
      final session = AppSessionController();
      String? destination;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          onGenerateRoute: (s) {
            destination = s.name;
            return MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('WorkerShell')),
            );
          },
          home: WorkerInvitationScreen(session: session),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField).first,
        'https://servio.id/worker/activate?token=INV-TECH-2026',
      );
      await tester.tap(find.text('Periksa Undangan'));
      await tester.pumpAndSettle();

      expect(find.text('Undangan Teknisi Terverifikasi'), findsOneWidget);
      expect(find.text('PT Servio Mandiri Teknik'), findsOneWidget);

      final fields = find.byType(TextFormField);
      // fields: 0=token, 1=password, 2=confirmPassword, 3=displayName, 4=phone, 5=birthDate
      await tester.enterText(fields.at(1), 'workerpass123');
      await tester.enterText(fields.at(2), 'workerpass123');

      final sopCheckbox = find.byType(Checkbox);
      await tester.ensureVisible(sopCheckbox);
      await tester.tap(sopCheckbox);
      await tester.pumpAndSettle();

      // BirthDate is pre-fillable via date picker, or tap birthDate field to pick date
      final birthField = fields.at(5);
      await tester.ensureVisible(birthField);
      await tester.tap(birthField);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final activateBtn = find.text('Aktifkan Akun Teknisi');
      await tester.ensureVisible(activateBtn);
      await tester.tap(activateBtn);
      await tester.pumpAndSettle();

      expect(destination, RouteNames.workerShell);
      expect(session.isWorker, isTrue);
    },
  );

  testWidgets(
    'RegisterCustomerScreen opens TermsPrivacySheet when terms link tapped',
    (tester) async {
      final session = AppSessionController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: RegisterCustomerScreen(session: session),
        ),
      );

      final termsLink = find.text('Syarat & Kebijakan Privasi SERVIO');
      await tester.ensureVisible(termsLink);
      await tester.tap(termsLink);
      await tester.pumpAndSettle();

      expect(find.text('Syarat & Kebijakan Privasi'), findsOneWidget);
      expect(find.text('Saya Mengerti'), findsOneWidget);

      await tester.tap(find.text('Saya Mengerti'));
      await tester.pumpAndSettle();

      expect(find.text('Saya Mengerti'), findsNothing);
    },
  );

  testWidgets(
    'WorkerInvitationScreen with initialToken renders preview card and badges cleanly on 360px at 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final session = AppSessionController();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: WorkerInvitationScreen(
            session: session,
            initialToken: MockAuthUsers.demoInvitationToken,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Undangan Teknisi Terverifikasi'), findsOneWidget);
      expect(
        find.text(MockAuthUsers.demoWorkerInvitation.employeeId),
        findsOneWidget,
      );
      expect(
        find.text(MockAuthUsers.demoWorkerInvitation.organizationName),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'RegisterCustomerScreen hides mock e-KTP upload & KYC address when isLiveAuth is true',
    (tester) async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'user_id': 'usr-live-reg',
              'status': 'VERIFICATION_REQUIRED',
              'verification': {
                'challenge_id': 'chl-live-1',
                'destination': 'siti.live@example.com',
              },
            },
          }),
          201,
        );
      });
      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        enableLocalDemoFallback: true,
      );
      addTearDown(session.dispose);

      await session.startCustomerRegistration(
        fullName: 'Siti Live',
        email: 'siti.live@example.com',
        phone: '081234567890',
        password: 'password123',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: RegisterCustomerScreen(session: session),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('register_kyc_nik_field')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('register_kyc_address_field')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('register_kyc_upload_btn')),
        findsNothing,
      );
    },
  );
}
