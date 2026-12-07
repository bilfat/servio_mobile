import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/features/auth/models/app_user.dart';
import 'package:servio_mobile/features/auth/models/worker_invitation_preview.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthApiService', () {
    test('login parses CUSTOMER role and persists bearer token', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/auth/login');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['identifier'], 'rina@servio.id');
        expect(body['password'], 'secret123');
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'IDENTITY_LOGIN_SUCCESS',
            'data': {
              'token': 'servio_tok_cust_001',
              'id': 'usr-cust-001',
              'fullName': 'Rina Pelanggan',
              'email': 'rina@servio.id',
              'phone': '081234567890',
              'role': 'CUSTOMER',
              'status': 'ACTIVE',
              'session': {'id': 'sess-1', 'expires_at': '2026-12-08T00:00:00Z'},
            },
          }),
          200,
        );
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final payload = await service.login(
        identifier: 'rina@servio.id',
        password: 'secret123',
      );

      expect(payload.user.role, ServioRole.customer);
      expect(payload.user.name, 'Rina Pelanggan');
      expect(payload.user.isVerified, isTrue);
      expect(payload.token, 'servio_tok_cust_001');
      expect(await tokenStorage.readToken(), 'servio_tok_cust_001');
    });

    test('login parses WORKER_TECHNICIAN with employeeId and organizationName', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'IDENTITY_LOGIN_SUCCESS',
            'data': {
              'token': 'servio_tok_wrk_001',
              'id': 'usr-wrk-001',
              'fullName': 'Ahmad Teknisi',
              'email': 'ahmad@servio.id',
              'phone': '081298765432',
              'role': 'WORKER_TECHNICIAN',
              'status': 'ACTIVE',
              'employeeId': 'SMT-AHM-206',
              'activeOrganization': {
                'id': 'org-1',
                'name': 'PT Servio Mandiri Teknik',
              },
            },
          }),
          200,
        );
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final payload = await service.login(
        identifier: 'ahmad@servio.id',
        password: 'secret123',
      );

      expect(payload.user.role, ServioRole.worker);
      expect(payload.user.employeeId, 'SMT-AHM-206');
      expect(payload.user.organizationName, 'PT Servio Mandiri Teknik');
      expect(await tokenStorage.readToken(), 'servio_tok_wrk_001');
    });

    test('login rejects non-mobile roles (MERCHANT / ADMIN_OPERATIONS) without storing token', () async {
      for (final disallowedRole in ['MERCHANT', 'ADMIN_OPERATIONS']) {
        SharedPreferences.setMockInitialValues({});
        final tokenStorage = TokenStorage();
        final mockClient = MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'code': 'IDENTITY_LOGIN_SUCCESS',
              'data': {
                'token': 'servio_tok_disallowed',
                'id': 'usr-biz-001',
                'fullName': 'Akun Bisnis',
                'email': 'biz@servio.id',
                'phone': '081200001111',
                'role': disallowedRole,
                'status': 'ACTIVE',
              },
            }),
            200,
          );
        });

        final service = AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        );

        await expectLater(
          () => service.login(identifier: 'biz@servio.id', password: 'secret123'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.code, 'code', 'MOBILE_ROLE_UNSUPPORTED')
                .having(
                  (e) => e.message,
                  'message',
                  contains('Pelanggan dan Teknisi'),
                ),
          ),
        );
        expect(await tokenStorage.readToken(), isNull);
      }
    });

    test('login propagates 403 IDENTITY_VERIFICATION_REQUIRED cleanly', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'IDENTITY_VERIFICATION_REQUIRED',
            'message': 'Akun Anda belum aktif. Silakan masukkan kode OTP.',
          }),
          403,
        );
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      await expectLater(
        () => service.login(identifier: 'pending@servio.id', password: 'secret123'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'IDENTITY_VERIFICATION_REQUIRED'),
        ),
      );
      expect(await tokenStorage.readToken(), isNull);
    });

    test('registerCustomer, verifyRegistrationOtp, and resendOtp hit exact :8001 routes', () async {
      final tokenStorage = TokenStorage();
      final requests = <http.Request>[];
      final mockClient = MockClient((request) async {
        requests.add(request);
        if (request.url.path == '/api/v1/auth/register') {
          return http.Response(
            jsonEncode({
              'success': true,
              'code': 'IDENTITY_REGISTRATION_CREATED',
              'data': {
                'user_id': 'usr-reg-01',
                'status': 'VERIFICATION_REQUIRED',
                'next_step': 'VERIFY_OTP',
                'verification': {
                  'id': 'chl-999',
                  'challenge_id': 'chl-999',
                  'type': 'EMAIL_VERIFICATION',
                  'destination': 'siti@example.com',
                },
              },
            }),
            201,
          );
        }
        if (request.url.path == '/api/v1/otp/challenges/chl-999/resend') {
          return http.Response(
            jsonEncode({
              'success': true,
              'code': 'IDENTITY_OTP_RESENT',
              'data': {'challenge_id': 'chl-1000'},
            }),
            202,
          );
        }
        if (request.url.path == '/api/v1/auth/verification/verify') {
          return http.Response(
            jsonEncode({
              'success': true,
              'code': 'IDENTITY_OTP_VERIFIED',
              'data': {
                'verified': true,
                'next_step': 'CUSTOMER_ACTIVE',
                'account_status': 'ACTIVE',
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final reg = await service.registerCustomer(
        fullName: 'Siti Aminah',
        email: 'siti@example.com',
        phone: '081234567890',
        password: 'password123',
      );
      expect(reg.userId, 'usr-reg-01');
      expect(reg.challengeId, 'chl-999');
      expect(reg.destination, 'siti@example.com');

      final newChallengeId = await service.resendOtp(
        identifier: 'siti@example.com',
        challengeId: reg.challengeId,
      );
      expect(newChallengeId, 'chl-1000');

      final verify = await service.verifyRegistrationOtp(
        identifier: 'siti@example.com',
        otp: '654321',
        challengeId: newChallengeId,
      );
      expect(verify.verified, isTrue);
      expect(verify.accountStatus, 'ACTIVE');
      expect(verify.nextStep, 'CUSTOMER_ACTIVE');
    });

    test('forgotPassword -> verifyPasswordResetOtp -> resetPassword flow', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/forgot-password') {
          return http.Response(
            jsonEncode({'success': true, 'data': {'status': 'ACCEPTED'}}),
            202,
          );
        }
        if (request.url.path == '/api/v1/auth/password/verify-otp') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'verified': true,
                'reset_grant': 'grant_tok_abc123',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/reset-password') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['reset_grant'], 'grant_tok_abc123');
          expect(body['new_password'], 'NewPassword123');
          expect(body['confirm_password'], 'NewPassword123');
          return http.Response(
            jsonEncode({'success': true, 'data': {'status': 'ACTIVE'}}),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      await service.requestPasswordReset(identifier: 'rina@servio.id');
      final grant = await service.verifyPasswordResetOtp(
        identifier: 'rina@servio.id',
        otp: '123456',
      );
      expect(grant, 'grant_tok_abc123');

      await service.resetPassword(
        resetGrant: grant,
        newPassword: 'NewPassword123',
        confirmPassword: 'NewPassword123',
      );
    });

    test('previewInvitation and acceptInvitation activate WORKER and auto-login', () async {
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/invitations/TokCaseSensitive99/preview') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'kind': 'WORKER',
                'organization_name': 'Bengkel Maju Jaya',
                'role_label': 'Teknisi Lapangan',
                'masked_recipient': 'te***@servio.id',
                'raw_email': 'teknisi.baru@servio.id',
                'worker_name': 'Budi Teknisi',
                'employee_id': 'BMJ-BUD-101',
                'phone': '081311223344',
                'token': 'TokCaseSensitive99',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/invitations/TokCaseSensitive99/accept') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'kind': 'WORKER',
                'user_id': 'usr-wrk-99',
                'membership_id': 'mem-99',
                'redirect_url': '/worker/profile',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['identifier'], 'teknisi.baru@servio.id');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'token': 'servio_wrk_live_tok',
                'id': 'usr-wrk-99',
                'fullName': 'Budi Teknisi',
                'email': 'teknisi.baru@servio.id',
                'phone': '081311223344',
                'role': 'WORKER_TECHNICIAN',
                'status': 'ACTIVE',
                'employeeId': 'BMJ-BUD-101',
                'activeOrganization': {'name': 'Bengkel Maju Jaya'},
              },
            }),
            200,
          );
        }
        return http.Response('{}', 404);
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final preview = await service.previewInvitation(
        'https://servio.id/auth/invitation?token=TokCaseSensitive99',
      );
      expect(preview.kind, WorkerInvitationKind.worker);
      expect(preview.organizationName, 'Bengkel Maju Jaya');
      expect(preview.rawEmail, 'teknisi.baru@servio.id');
      expect(preview.token, 'TokCaseSensitive99');

      final payload = await service.acceptInvitation(
        token: preview.token,
        password: 'workerPass123',
        email: preview.rawEmail,
        displayName: 'Budi Teknisi',
        phone: '081311223344',
        gender: 'LAKI_LAKI',
        birthDate: '1995-05-10',
        sopAgreed: true,
      );

      expect(payload.user.role, ServioRole.worker);
      expect(payload.user.organizationName, 'Bengkel Maju Jaya');
      expect(await tokenStorage.readToken(), 'servio_wrk_live_tok');
    });

    test('profile, nik, sessions, avatar upload (file field), and logout endpoints work', () async {
      SharedPreferences.setMockInitialValues({
        TokenStorage.tokenKey: 'active_bearer_tok',
      });
      final tokenStorage = TokenStorage();
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/profiles/me' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-1',
                'name': 'Rina',
                'email': 'rina@servio.id',
                'phone': '081234567890',
                'account_status': 'ACTIVE',
                'bio': 'Pelanggan setia',
                'emergency_contact': '081122334455',
                'nik_masked': '3174************',
                'photo_url': '/storage/avatars/rina.png',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/profiles/me' && request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body.containsKey('nik'), isFalse);
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'usr-1',
                'name': body['display_name'],
                'email': 'rina@servio.id',
                'phone': body['phone'] ?? '081234567890',
                'bio': body['bio'],
                'emergency_contact': body['emergency_contact'],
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
              'data': {'nik_masked': '************8901', 'nik_locked': true},
            }),
            201,
          );
        }
        if (request.url.path == '/api/v1/profiles/me/avatar') {
          expect(request.body, contains('name="file"'));
          expect(request.body, contains('filename="avatar.jpg"'));
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'photo_url': '/storage/avatars/new.jpg'},
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/sessions' && request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'sess-1',
                    'device_name': 'Pixel 8',
                    'created_ip': '127.0.0.1',
                    'last_seen_at': '2026-12-07T08:00:00Z',
                    'current': true,
                  },
                ],
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/sessions/sess-2' &&
            request.method == 'DELETE') {
          return http.Response('', 204);
        }
        if (request.url.path == '/api/v1/auth/logout') {
          return http.Response('', 204);
        }
        return http.Response('{}', 404);
      });

      final service = AuthApiService(
        client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
        baseUrl: 'http://127.0.0.1:8001/api/v1',
      );

      final profile = await service.fetchMyProfile();
      expect(profile.name, 'Rina');
      expect(profile.bio, 'Pelanggan setia');
      expect(profile.emergencyContact, '081122334455');
      expect(profile.nik, '3174************');
      expect(profile.avatarUrl, '/storage/avatars/rina.png');

      final updated = await service.updateMyProfile(
        displayName: 'Rina Updated',
        phone: '081299990000',
        bio: 'Updated bio',
        emergencyContact: '081100001111',
      );
      expect(updated.name, 'Rina Updated');
      expect(updated.bio, 'Updated bio');

      final maskedNik = await service.submitCustomerNik('3174012345678901');
      expect(maskedNik, '************8901');

      final photoUrl = await service.uploadAvatar(
        bytes: [1, 2, 3],
        filename: 'avatar.jpg',
      );
      expect(photoUrl, '/storage/avatars/new.jpg');

      final sessions = await service.listSessions();
      expect(sessions, hasLength(1));
      expect(sessions.first.deviceName, 'Pixel 8');
      expect(sessions.first.isCurrent, isTrue);

      await service.revokeSession('sess-2');
      await service.logout();
      expect(await tokenStorage.readToken(), isNull);
    });
  });
}
