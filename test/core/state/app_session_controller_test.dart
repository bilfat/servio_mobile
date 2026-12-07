import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_auth_users.dart';
import 'package:servio_mobile/features/account/screens/profile_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/security_screen.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/screens/login_screen.dart';
import 'package:servio_mobile/features/auth/screens/register_customer_screen.dart';
import 'package:servio_mobile/features/auth/screens/worker_invitation_screen.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AppSessionController (live AuthApiService wiring)', () {
    test('loadInitialState refreshes user from /auth/me when token exists', () async {
      SharedPreferences.setMockInitialValues({
        TokenStorage.tokenKey: 'valid_tok_123',
        AppSessionController.sessionUserStorageKey: jsonEncode(
          const AppUser(
            id: 'usr-1',
            name: 'Nama Lama',
            email: 'rina@servio.id',
            phone: '081234567890',
            role: ServioRole.customer,
            isVerified: true,
          ).toJson(),
        ),
      });

      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/me');
        expect(request.headers['Authorization'], 'Bearer valid_tok_123');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'id': 'usr-1',
              'fullName': 'Rina Terbaru',
              'email': 'rina@servio.id',
              'phone': '081234567890',
              'role': 'CUSTOMER',
              'status': 'ACTIVE',
            },
          }),
          200,
        );
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      await session.loadInitialState();
      expect(session.isCustomer, isTrue);
      expect(session.currentUser?.name, 'Rina Terbaru');
    });

    test('loadInitialState clears token and enters guest on 401', () async {
      SharedPreferences.setMockInitialValues({
        TokenStorage.tokenKey: 'expired_tok',
        AppSessionController.sessionUserStorageKey: jsonEncode(
          const AppUser(
            id: 'usr-1',
            name: 'Rina',
            email: 'rina@servio.id',
            phone: '081234567890',
            role: ServioRole.customer,
            isVerified: true,
          ).toJson(),
        ),
      });

      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({'success': false, 'code': 'IDENTITY_AUTH_UNAUTHENTICATED'}),
          401,
        );
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      await session.loadInitialState();
      expect(session.isGuest, isTrue);
      expect(session.currentUser, isNull);
      expect(await tokenStorage.readToken(), isNull);
    });

    test('loadInitialState keeps cached user when offline/timeout occurs', () async {
      SharedPreferences.setMockInitialValues({
        TokenStorage.tokenKey: 'offline_tok',
        AppSessionController.sessionUserStorageKey: jsonEncode(
          const AppUser(
            id: 'usr-1',
            name: 'Rina Cached',
            email: 'rina@servio.id',
            phone: '081234567890',
            role: ServioRole.customer,
            isVerified: true,
          ).toJson(),
        ),
      });

      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        throw TimeoutException('offline');
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      await session.loadInitialState();
      expect(session.isCustomer, isTrue);
      expect(session.currentUser?.name, 'Rina Cached');
      expect(await tokenStorage.readToken(), 'offline_tok');
    });

    test('loginWithCredentials handles Customer, Worker, disallowed role, and 403 verification required', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final id = body['identifier'] as String;
        if (id == 'merchant@servio.id') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'token': 'should_not_save',
                'id': 'usr-m1',
                'fullName': 'Toko A',
                'email': id,
                'phone': '081200000001',
                'role': 'MERCHANT',
                'status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (id == 'unverified@servio.id') {
          return http.Response(
            jsonEncode({
              'success': false,
              'code': 'IDENTITY_VERIFICATION_REQUIRED',
              'message': 'Akun Anda belum aktif. Silakan masukkan kode OTP.',
            }),
            403,
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'token': 'tok_worker_live',
              'id': 'usr-w1',
              'fullName': 'Ahmad Teknisi',
              'email': id,
              'phone': '081298765432',
              'role': 'WORKER_TECHNICIAN',
              'status': 'ACTIVE',
              'employeeId': 'WRK-88',
              'activeOrganization': {'name': 'Bengkel Utama'},
            },
          }),
          200,
        );
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      final bizRes = await session.loginWithCredentials(
        email: 'merchant@servio.id',
        password: 'password123',
      );
      expect(bizRes.isSuccess, isFalse);
      expect(bizRes.message, contains('Pelanggan dan Teknisi'));
      expect(session.isGuest, isTrue);
      expect(await tokenStorage.readToken(), isNull);

      final unverifiedRes = await session.loginWithCredentials(
        email: 'unverified@servio.id',
        password: 'password123',
      );
      expect(unverifiedRes.isSuccess, isFalse);
      expect(unverifiedRes.requiresVerification, isTrue);
      expect(session.pendingRegistrationEmail, 'unverified@servio.id');

      final workerRes = await session.loginWithCredentials(
        email: 'ahmad@servio.id',
        password: 'password123',
      );
      expect(workerRes.isSuccess, isTrue);
      expect(workerRes.role, ServioRole.worker);
      expect(session.isWorker, isTrue);
      expect(session.currentUser?.organizationName, 'Bengkel Utama');
      expect(await tokenStorage.readToken(), 'tok_worker_live');
    });

    test('2-step Customer Opsi B register -> OTP verify -> auto-login without NIK', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/register') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user_id': 'usr-c9',
                'status': 'VERIFICATION_REQUIRED',
                'verification': {
                  'challenge_id': 'chl-c9',
                  'destination': 'siti@example.com',
                },
              },
            }),
            201,
          );
        }
        if (request.url.path == '/api/v1/auth/verification/verify') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'verified': true,
                'next_step': 'CUSTOMER_ACTIVE',
                'account_status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/login') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'token': 'tok_cust_new',
                'id': 'usr-c9',
                'fullName': 'Siti Aminah',
                'email': 'siti@example.com',
                'phone': '081234567890',
                'role': 'CUSTOMER',
                'status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      final step1 = await session.startCustomerRegistration(
        fullName: 'Siti Aminah',
        email: 'siti@example.com',
        phone: '081234567890',
        password: 'password123',
      );
      expect(step1.isSuccess, isTrue);
      expect(session.pendingRegistrationEmail, 'siti@example.com');

      final step2 = await session.verifyRegistrationOtp('654321');
      expect(step2.isSuccess, isTrue);
      expect(step2.role, ServioRole.customer);
      expect(session.isCustomer, isTrue);
      expect(session.currentUser?.nik, isNull);
      expect(await tokenStorage.readToken(), 'tok_cust_new');
    });

    test('refreshProfile, updateProfile, completeNik, changePassword, and logout wire to AuthApiService', () async {
      SharedPreferences.setMockInitialValues({
        TokenStorage.tokenKey: 'tok_live_cust',
        AppSessionController.sessionUserStorageKey: jsonEncode(
          const AppUser(
            id: 'usr-1',
            name: 'Rina',
            email: 'rina@servio.id',
            phone: '081234567890',
            role: ServioRole.customer,
            isVerified: true,
          ).toJson(),
        ),
      });
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/me') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-1',
                'fullName': 'Rina',
                'email': 'rina@servio.id',
                'phone': '081234567890',
                'role': 'CUSTOMER',
                'status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/profiles/me' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-1',
                'name': 'Rina Profile',
                'email': 'rina@servio.id',
                'phone': '081234567890',
                'bio': 'Bio dari server',
                'account_status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/profiles/me' && request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-1',
                'name': body['display_name'],
                'email': 'rina@servio.id',
                'phone': body['phone'] ?? '081234567890',
                'bio': body['bio'],
                'account_status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/identity/customer/nik') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'nik_masked': '************8901'},
            }),
            201,
          );
        }
        if (request.url.path == '/api/v1/auth/password/change') {
          return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
        }
        if (request.url.path == '/api/v1/auth/logout') {
          return http.Response('', 204);
        }
        return http.Response('{}', 404);
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      await session.loadInitialState();

      final refreshed = await session.refreshProfile();
      expect(refreshed.isSuccess, isTrue);
      expect(session.currentUser?.name, 'Rina Profile');
      expect(session.currentUser?.bio, 'Bio dari server');

      final updated = await session.updateProfile(
        displayName: 'Rina Suryani',
        bio: 'Updated',
      );
      expect(updated.isSuccess, isTrue);
      expect(session.currentUser?.name, 'Rina Suryani');
      expect(session.currentUser?.role, ServioRole.customer);

      final nikRes = await session.completeNik('3174012345678901');
      expect(nikRes.isSuccess, isTrue);
      expect(session.currentUser?.nik, '************8901');

      final pwdRes = await session.changePassword(
        oldPassword: 'oldPassword123',
        newPassword: 'newPassword123',
      );
      expect(pwdRes.isSuccess, isTrue);

      await session.logout();
      expect(session.isGuest, isTrue);
      expect(await tokenStorage.readToken(), isNull);
    });

    test('startPasswordReset -> verifyPasswordResetOtp -> completePasswordReset wires to :8001', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/forgot-password') {
          return http.Response(jsonEncode({'success': true, 'data': {}}), 202);
        }
        if (request.url.path == '/api/v1/auth/password/verify-otp') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'verified': true, 'reset_grant': 'grant_live_001'},
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/reset-password') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['reset_grant'], 'grant_live_001');
          expect(body['new_password'], 'NewSecurePass123');
          return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
        }
        return http.Response('{}', 404);
      });

      final session = AppSessionController(
        authService: AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
        tokenStorage: tokenStorage,
        useMockAuthFallback: false,
      );

      final s1 = await session.startPasswordReset('rina@servio.id');
      expect(s1.isSuccess, isTrue);
      expect(session.pendingResetEmail, 'rina@servio.id');

      final s2 = await session.verifyPasswordResetOtp('123456');
      expect(s2.isSuccess, isTrue);
      expect(session.isResetOtpVerified, isTrue);

      final s3 = await session.completePasswordReset(
        'NewSecurePass123',
        confirmPassword: 'NewSecurePass123',
      );
      expect(s3.isSuccess, isTrue);
      expect(session.pendingResetEmail, isNull);
      expect(session.isResetOtpVerified, isFalse);
    });

    testWidgets(
      'LoginScreen 403 IDENTITY_VERIFICATION_REQUIRED opens RegisterCustomerScreen Step 2 without simulation hint',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        final tokenStorage = TokenStorage();
        final mockClient = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': false,
              'code': 'IDENTITY_VERIFICATION_REQUIRED',
              'message': 'Akun belum terverifikasi OTP.',
            }),
            403,
          );
        });

        final session = AppSessionController(
          authService: AuthApiService(
            client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
            tokenStorage: tokenStorage,
            baseUrl: 'http://127.0.0.1:8001/api/v1',
          ),
          tokenStorage: tokenStorage,
          useMockAuthFallback: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            routes: {
              RouteNames.register: (_) =>
                  RegisterCustomerScreen(session: session),
            },
            home: LoginScreen(session: session),
          ),
        );

        await tester.enterText(
          find.byType(TextFormField).at(0),
          'pending.cust@servio.id',
        );
        await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
        await tester.tap(find.text('Masuk').last);
        await tester.pumpAndSettle();

        expect(find.byType(RegisterCustomerScreen), findsOneWidget);
        expect(find.textContaining('Verifikasi Kode OTP'), findsOneWidget);
        expect(find.textContaining('pending.cust@servio.id'), findsOneWidget);
        expect(find.text('Dikirim via Servio Mail'), findsOneWidget);
        expect(find.textContaining('Kode Simulasi'), findsNothing);
      },
    );

    testWidgets(
      'WorkerInvitationScreen preserves mixed-case token and loads async preview in live mode',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        final tokenStorage = TokenStorage();
        final mockClient = MockClient((request) async {
          expect(
            request.url.path,
            '/api/v1/invitations/AbCdEfGh123456/preview',
          );
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'kind': 'WORKER',
                'organization_name': 'Bengkel Nusantara',
                'role_label': 'Teknisi Lapangan',
                'masked_recipient': 'bu***@servio.id',
                'raw_email': 'budi.wrk@servio.id',
                'worker_name': 'Budi Nusantara',
                'employee_id': 'BN-01',
                'phone': '081234560000',
                'token': 'AbCdEfGh123456',
              },
            }),
            200,
          );
        });

        final session = AppSessionController(
          authService: AuthApiService(
            client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
            tokenStorage: tokenStorage,
            baseUrl: 'http://127.0.0.1:8001/api/v1',
          ),
          tokenStorage: tokenStorage,
          useMockAuthFallback: false,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: WorkerInvitationScreen(
              session: session,
              initialToken: 'https://servio.id/auth/invitation?token=AbCdEfGh123456',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Undangan Teknisi Terverifikasi'), findsOneWidget);
        expect(find.text('Bengkel Nusantara'), findsOneWidget);
        expect(find.textContaining('Token Demo:'), findsNothing);
      },
    );

    test(
      'Demo/Google user with authService != null, enableLocalDemoFallback: true, and empty TokenStorage does not hit :8001 or trigger onUnauthorized',
      () async {
        final tokenStorage = TokenStorage();
        final remoteCalls = <String>[];
        var unauthorizedCount = 0;
        late AppSessionController session;

        final mockClient = MockClient((request) async {
          remoteCalls.add('${request.method} ${request.url.path}');
          return http.Response(
            jsonEncode({'success': false, 'code': 'UNAUTHORIZED'}),
            401,
          );
        });

        session = AppSessionController(
          authService: AuthApiService(
            client: ApiClient(
              httpClient: mockClient,
              tokenStorage: tokenStorage,
              onUnauthorized: () async {
                unauthorizedCount += 1;
                await session.handleUnauthorized();
              },
            ),
            tokenStorage: tokenStorage,
            baseUrl: 'http://127.0.0.1:8001/api/v1',
          ),
          tokenStorage: tokenStorage,
          enableLocalDemoFallback: true,
        );
        addTearDown(session.dispose);

        await session.loginDemoRole(ServioRole.customer);
        expect(session.isCustomer, isTrue);
        expect(await tokenStorage.readToken(), isNull);

        final refreshRes = await session.refreshProfile();
        expect(refreshRes.isSuccess, isTrue);

        final updateRes = await session.updateProfile(
          displayName: 'Rina Demo Baru',
          bio: 'Bio lokal',
        );
        expect(updateRes.isSuccess, isTrue);
        expect(session.currentUser?.name, 'Rina Demo Baru');

        final avatarRes = await session.uploadProfileAvatar(
          bytes: const [1, 2, 3],
          filename: 'avatar.png',
          avatarLabel: 'Foto Studio A',
        );
        expect(avatarRes.isSuccess, isTrue);
        expect(session.currentUser?.avatarLabel, 'Foto Studio A');

        final nikRes = await session.completeNik('3174012345678901');
        expect(nikRes.isSuccess, isTrue);
        expect(session.currentUser?.nik, '3174012345678901');

        final pwdRes = await session.changePassword(
          oldPassword: MockAuthUsers.demoPassword,
          newPassword: 'newpassword123',
        );
        expect(pwdRes.isSuccess, isTrue);

        await session.loginWithGoogleSimulation();
        expect(session.isCustomer, isTrue);
        final googleRefresh = await session.refreshProfile();
        expect(googleRefresh.isSuccess, isTrue);

        expect(remoteCalls, isEmpty);
        expect(unauthorizedCount, 0);
        expect(session.isAuthenticated, isTrue);
      },
    );

    test(
      'previewWorkerInvitationAsync rethrows ApiException.network for unknown/real tokens instead of returning null',
      () async {
        final tokenStorage = TokenStorage();
        final mockClient = MockClient((request) async {
          throw TimeoutException('network down');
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

        await expectLater(
          session.previewWorkerInvitationAsync('REAL-LIVE-TOKEN-XYZ'),
          throwsA(
            isA<ApiException>().having((e) => e.isNetworkError, 'isNetworkError', isTrue),
          ),
        );

        final demoPreview = await session.previewWorkerInvitationAsync(
          MockAuthUsers.demoInvitationToken,
        );
        expect(demoPreview, isNotNull);
      },
    );

    testWidgets(
      'ProfileDetailScreen & SecurityScreen skip :8001 remote calls for Demo user when enableLocalDemoFallback is true and token is empty',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        final tokenStorage = TokenStorage();
        final remoteCalls = <String>[];
        var unauthorizedCount = 0;
        late AppSessionController session;

        final mockClient = MockClient((request) async {
          remoteCalls.add('${request.method} ${request.url.path}');
          return http.Response(
            jsonEncode({'success': false, 'code': 'UNAUTHORIZED'}),
            401,
          );
        });

        session = AppSessionController(
          authService: AuthApiService(
            client: ApiClient(
              httpClient: mockClient,
              tokenStorage: tokenStorage,
              onUnauthorized: () async {
                unauthorizedCount += 1;
                await session.handleUnauthorized();
              },
            ),
            tokenStorage: tokenStorage,
            baseUrl: 'http://127.0.0.1:8001/api/v1',
          ),
          tokenStorage: tokenStorage,
          enableLocalDemoFallback: true,
        );
        final location = LocationController();
        addTearDown(() {
          session.dispose();
          location.dispose();
        });

        await session.loginDemoRole(ServioRole.customer);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: ProfileDetailScreen(
              session: session,
              locationController: location,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('profile_avatar_btn')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Foto Studio A'));
        await tester.pumpAndSettle();
        expect(session.currentUser?.avatarLabel, 'Foto Studio A');

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: SecurityScreen(session: session),
          ),
        );
        await tester.pumpAndSettle();

        expect(remoteCalls, isEmpty);
        expect(unauthorizedCount, 0);
        expect(session.isAuthenticated, isTrue);
      },
    );
  });
}
