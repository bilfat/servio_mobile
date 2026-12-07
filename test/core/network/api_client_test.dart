import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApiConfig', () {
    test('resolves host for web, android, desktop, and explicit override', () {
      expect(
        ApiConfig.resolveHost(isWeb: true, isAndroid: true),
        '127.0.0.1',
      );
      expect(
        ApiConfig.resolveHost(isWeb: false, isAndroid: true),
        '10.0.2.2',
      );
      expect(
        ApiConfig.resolveHost(isWeb: false, isAndroid: false),
        '127.0.0.1',
      );
      expect(
        ApiConfig.resolveHost(
          isWeb: false,
          isAndroid: true,
          hostOverride: '192.168.1.50',
        ),
        '192.168.1.50',
      );
    });

    test('builds identity and service base URLs', () {
      expect(
        ApiConfig.buildBaseUrl(8001, host: '10.0.2.2'),
        'http://10.0.2.2:8001/api/v1',
      );
      expect(
        ApiConfig.identityBaseUrl,
        'http://${ApiConfig.defaultHost}:8001/api/v1',
      );
    });
  });

  group('TokenStorage', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saves, reads, and clears bearer token in SharedPreferences', () async {
      final storage = TokenStorage();

      expect(await storage.readToken(), isNull);

      await storage.saveToken('servio_tok_abc123');
      expect(await storage.readToken(), 'servio_tok_abc123');

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getString('servio_auth_bearer_token'),
        'servio_tok_abc123',
      );

      await storage.clearToken();
      expect(await storage.readToken(), isNull);
      expect(prefs.getString('servio_auth_bearer_token'), isNull);
    });
  });

  group('ApiClient', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        'servio_auth_bearer_token': 'bearer_secret_token',
      });
    });

    test('adds Authorization Bearer, Accept, and queryParameters on GET', () async {
      late http.Request capturedRequest;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'IDENTITY_CONTEXT_LOADED',
            'data': {'id': 'user-1'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );

      final result = await client.get(
        'http://127.0.0.1:8001/api/v1/auth/me',
        queryParameters: {'include': 'profile'},
      );

      expect(capturedRequest.method, 'GET');
      expect(
        capturedRequest.url.toString(),
        'http://127.0.0.1:8001/api/v1/auth/me?include=profile',
      );
      expect(capturedRequest.headers['Accept'], 'application/json');
      expect(
        capturedRequest.headers['Authorization'],
        'Bearer bearer_secret_token',
      );
      expect(result['code'], 'IDENTITY_CONTEXT_LOADED');
    });

    test('omits Authorization header when authenticated is false', () async {
      late http.Request capturedRequest;
      final mockClient = MockClient((request) async {
        capturedRequest = request;
        return http.Response(jsonEncode({'success': true}), 200);
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );

      await client.post(
        'http://127.0.0.1:8001/api/v1/auth/login',
        body: {'identifier': 'user@servio.id', 'password': 'secret'},
        authenticated: false,
      );

      expect(capturedRequest.headers.containsKey('Authorization'), isFalse);
      expect(capturedRequest.headers['Accept'], 'application/json');
      expect(capturedRequest.headers['Content-Type'], contains('application/json'));
    });

    test('attaches Idempotency-Key header on POST and PATCH', () async {
      final capturedHeaders = <String, Map<String, String>>{};
      final mockClient = MockClient((request) async {
        capturedHeaders[request.method] = Map<String, String>.from(request.headers);
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );

      await client.post(
        'http://127.0.0.1:8001/api/v1/me/addresses',
        body: {'label': 'Rumah'},
        idempotencyKey: 'idem-post-001',
      );
      await client.patch(
        'http://127.0.0.1:8001/api/v1/profiles/me',
        body: {'display_name': 'Budi'},
        idempotencyKey: 'idem-patch-002',
      );

      expect(capturedHeaders['POST']?['Idempotency-Key'], 'idem-post-001');
      expect(capturedHeaders['PATCH']?['Idempotency-Key'], 'idem-patch-002');
      expect(
        capturedHeaders['PATCH']?['Authorization'],
        'Bearer bearer_secret_token',
      );
    });

    test('supports PUT, DELETE, and multipartPost with bearer token', () async {
      final seenMethods = <String>[];
      late http.BaseRequest lastRequest;
      final mockClient = MockClient((request) async {
        seenMethods.add(request.method);
        lastRequest = request;
        return http.Response(
          jsonEncode({'success': true, 'data': {'photo_url': '/avatar.png'}}),
          200,
        );
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );

      await client.put('http://127.0.0.1:8001/api/v1/item', body: {'a': 1});
      await client.delete('http://127.0.0.1:8001/api/v1/item');
      final uploadRes = await client.multipartPost(
        'http://127.0.0.1:8001/api/v1/profiles/me/avatar',
        fields: {'kind': 'avatar'},
        fileField: 'avatar',
        fileBytes: [137, 80, 78, 71],
        fileName: 'avatar.png',
      );

      expect(seenMethods, ['PUT', 'DELETE', 'POST']);
      expect(
        lastRequest.headers['Authorization'],
        'Bearer bearer_secret_token',
      );
      expect(lastRequest.headers['Accept'], 'application/json');
      expect(uploadRes['data']['photo_url'], '/avatar.png');
    });

    test('throws ApiException with code, statusCode, message, and fieldErrors on 422 and 403', () async {
      var unauthorizedCalled = false;
      final mockClient = MockClient((request) async {
        if (request.url.path.endsWith('/register')) {
          return http.Response(
            jsonEncode({
              'success': false,
              'code': 'IDENTITY_VALIDATION_FAILED',
              'message': 'Data registrasi tidak valid.',
              'error': {
                'field_errors': {
                  'email': ['Email sudah terdaftar.'],
                },
              },
            }),
            422,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'IDENTITY_VERIFICATION_REQUIRED',
            'message': 'Akun Anda belum aktif.',
          }),
          403,
        );
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
        onUnauthorized: () {
          unauthorizedCalled = true;
        },
      );

      await expectLater(
        () => client.post(
          'http://127.0.0.1:8001/api/v1/auth/register',
          body: {'email': 'dup@servio.id'},
          authenticated: false,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having((e) => e.code, 'code', 'IDENTITY_VALIDATION_FAILED')
              .having((e) => e.message, 'message', 'Data registrasi tidak valid.')
              .having(
                (e) => e.fieldErrors['email'],
                'fieldErrors.email',
                ['Email sudah terdaftar.'],
              ),
        ),
      );

      await expectLater(
        () => client.post(
          'http://127.0.0.1:8001/api/v1/auth/login',
          body: {'identifier': 'unverified@servio.id', 'password': 'x'},
          authenticated: false,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.code, 'code', 'IDENTITY_VERIFICATION_REQUIRED')
              .having((e) => e.message, 'message', 'Akun Anda belum aktif.'),
        ),
      );

      expect(unauthorizedCalled, isFalse);
    });

    test('invokes onUnauthorized callback and throws ApiException on 401', () async {
      var unauthorizedCount = 0;
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'code': 'IDENTITY_AUTH_UNAUTHENTICATED',
            'message': 'Unauthenticated',
          }),
          401,
        );
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
        onUnauthorized: () {
          unauthorizedCount++;
        },
      );

      await expectLater(
        () => client.get('http://127.0.0.1:8001/api/v1/auth/me'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.code, 'code', 'IDENTITY_AUTH_UNAUTHENTICATED')
              .having((e) => e.message, 'message', 'Unauthenticated'),
        ),
      );

      expect(unauthorizedCount, 1);
    });

    test('maps network timeout to structured ApiException', () async {
      final mockClient = MockClient((request) async {
        throw TimeoutException('Request timed out');
      });

      final client = ApiClient(
        httpClient: mockClient,
        tokenStorage: TokenStorage(),
      );

      await expectLater(
        () => client.get('http://127.0.0.1:8001/api/v1/auth/me'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 0)
              .having((e) => e.code, 'code', 'NETWORK_TIMEOUT'),
        ),
      );
    });
  });
}
