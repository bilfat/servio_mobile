import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/core/network/api_client.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/core/network/token_storage.dart';
import 'package:servio_mobile/core/state/app_session_controller.dart';
import 'package:servio_mobile/core/state/location_controller.dart';
import 'package:servio_mobile/features/account/controllers/account_hub_controller.dart';
import 'package:servio_mobile/features/auth/services/auth_api_service.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/location/services/address_api_service.dart';
import 'package:servio_mobile/features/location/services/emsifa_region_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('EmsifaRegionService', () {
    test(
      'fetches official Emsifa URLs, parses items, and caches repeated requests',
      () async {
        final requestedUrls = <String>[];
        final mockClient = MockClient((request) async {
          requestedUrls.add(request.url.toString());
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
                {
                  'id': '317407',
                  'regency_id': '3174',
                  'name': 'KEBAYORAN BARU',
                },
              ]),
              200,
            );
          }
          if (path.endsWith('/villages/317407.json')) {
            return http.Response(
              jsonEncode([
                {'id': '3174071001', 'district_id': '317407', 'name': 'MELAWAI'},
              ]),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        final service = EmsifaRegionService(httpClient: mockClient);
        addTearDown(service.close);

        final provinces = await service.getProvinces();
        expect(provinces.length, 2);
        expect(provinces.first.id, '31');
        expect(provinces.first.name, 'DKI JAKARTA');

        final regencies = await service.getRegencies('31');
        expect(regencies.single.name, 'KOTA JAKARTA SELATAN');

        final districts = await service.getDistricts('3174');
        expect(districts.single.name, 'KEBAYORAN BARU');

        final villages = await service.getVillages('317407');
        expect(villages.single.name, 'MELAWAI');

        // Repeat calls hit in-memory cache (no additional HTTP calls)
        await service.getProvinces();
        await service.getRegencies('31');
        await service.getDistricts('3174');
        await service.getVillages('317407');

        expect(requestedUrls, [
          'https://www.emsifa.com/api-wilayah-indonesia/api/provinces.json',
          'https://www.emsifa.com/api-wilayah-indonesia/api/regencies/31.json',
          'https://www.emsifa.com/api-wilayah-indonesia/api/districts/3174.json',
          'https://www.emsifa.com/api-wilayah-indonesia/api/villages/317407.json',
        ]);
      },
    );

    test('throws clear ApiException when HTTP status != 200', () async {
      final mockClient = MockClient(
        (_) async => http.Response('Service Unavailable', 503),
      );
      final service = EmsifaRegionService(httpClient: mockClient);
      addTearDown(service.close);

      await expectLater(
        service.getProvinces(),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 503)
              .having((e) => e.message, 'message', contains('503')),
        ),
      );
    });
  });

  group('AddressApiService & SavedAddress mapping', () {
    test(
      'maps GET/POST/PATCH/DELETE /me/addresses including rtRw, landmark, lat/lng, isDefault',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('servio_addr_token');

        final calls = <String>[];
        Map<String, dynamic>? lastPostedBody;
        Map<String, dynamic>? lastPatchedBody;

        final mockClient = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          expect(
            request.headers['Authorization'],
            'Bearer servio_addr_token',
          );

          if (request.method == 'GET' &&
              request.url.path.endsWith('/me/addresses')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'code': 'IDENTITY_ADDRESSES_LOADED',
                'data': [
                  {
                    'id': 'uuid-addr-1',
                    'label': 'Rumah',
                    'recipientName': 'Nadia Putri',
                    'phone': '081298765432',
                    'addressLine': 'Jl. Dharmawangsa Raya No. 18',
                    'province': 'DKI JAKARTA',
                    'city': 'KOTA JAKARTA SELATAN',
                    'district': 'KEBAYORAN BARU',
                    'village': 'MELAWAI',
                    'postalCode': '12160',
                    'rtRw': '003/005',
                    'landmark': 'Sebelah Apotek',
                    'latitude': -6.2442,
                    'longitude': 106.7988,
                    'isDefault': true,
                  },
                ],
              }),
              200,
            );
          }

          if (request.method == 'POST' &&
              request.url.path.endsWith('/me/addresses')) {
            lastPostedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'code': 'IDENTITY_ADDRESS_CREATED',
                'data': {
                  ...lastPostedBody!,
                  'id': 'uuid-addr-created',
                },
              }),
              201,
            );
          }

          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/me/addresses/uuid-addr-created')) {
            lastPatchedBody = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'code': 'IDENTITY_ADDRESS_UPDATED',
                'data': {
                  ...lastPatchedBody!,
                  'id': 'uuid-addr-created',
                },
              }),
              200,
            );
          }

          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/me/addresses/uuid-addr-created')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'code': 'IDENTITY_ADDRESS_DELETED',
                'data': {'message': 'Alamat berhasil dihapus.'},
              }),
              200,
            );
          }

          return http.Response('Not Found', 404);
        });

        final apiClient = ApiClient(
          httpClient: mockClient,
          tokenStorage: tokenStorage,
        );
        final addressService = AddressApiService(
          client: apiClient,
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        );

        final listed = await addressService.listAddresses();
        expect(listed.length, 1);
        expect(listed.first.id, 'uuid-addr-1');
        expect(listed.first.rtRw, '003/005');
        expect(listed.first.landmark, 'Sebelah Apotek');
        expect(listed.first.latitude, -6.2442);
        expect(listed.first.longitude, 106.7988);
        expect(listed.first.isDefault, isTrue);
        expect(listed.first.resolvedCityCode, 'JKT-SELATAN');

        const draft = SavedAddress(
          id: 'temp-local',
          label: 'Studio',
          recipientName: 'Budi Santoso',
          phone: '081234567890',
          province: 'JAWA BARAT',
          city: 'KOTA BANDUNG',
          district: 'COBLONG',
          village: 'DAGO',
          postalCode: '40135',
          streetAddress: 'Jl. Dago Pakar No. 9',
          rtRw: '002/008',
          landmark: 'Gerbang Kayu',
          latitude: -6.8852,
          longitude: 107.6135,
          isDefault: false,
        );

        final created = await addressService.createAddress(draft);
        expect(created.id, 'uuid-addr-created');
        expect(lastPostedBody?['rtRw'], '002/008');
        expect(lastPostedBody?['landmark'], 'Gerbang Kayu');
        expect(lastPostedBody?['latitude'], -6.8852);
        expect(lastPostedBody?['longitude'], 107.6135);
        expect(lastPostedBody?['isDefault'], isFalse);

        final updated = await addressService.updateAddress(
          created.copyWith(isDefault: true, label: 'Kantor Bandung'),
        );
        expect(updated.label, 'Kantor Bandung');
        expect(updated.isDefault, isTrue);
        expect(lastPatchedBody?['isDefault'], isTrue);

        await addressService.deleteAddress('uuid-addr-created');

        expect(calls, [
          'GET /api/v1/me/addresses',
          'POST /api/v1/me/addresses',
          'PATCH /api/v1/me/addresses/uuid-addr-created',
          'DELETE /api/v1/me/addresses/uuid-addr-created',
        ]);
      },
    );

    test('LocationController syncs, creates, updates, sets default, and deletes via AddressApiService', () async {
      final tokenStorage = TokenStorage();
      await tokenStorage.saveToken('servio_loc_token');

      final store = <Map<String, dynamic>>[
        {
          'id': 'srv-1',
          'label': 'Rumah Lama',
          'recipientName': 'Nadia',
          'phone': '081234567890',
          'addressLine': 'Jl. Melawai No. 1',
          'province': 'DKI JAKARTA',
          'city': 'KOTA JAKARTA SELATAN',
          'district': 'KEBAYORAN BARU',
          'village': 'MELAWAI',
          'postalCode': '12160',
          'rtRw': '001/002',
          'landmark': 'Dekat Blok M',
          'latitude': -6.2442,
          'longitude': 106.7988,
          'isDefault': true,
        },
      ];

      final mockClient = MockClient((request) async {
        if (request.method == 'GET' && request.url.path.endsWith('/me/addresses')) {
          return http.Response(jsonEncode({'success': true, 'data': store}), 200);
        }
        if (request.method == 'POST' && request.url.path.endsWith('/me/addresses')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final item = {...body, 'id': 'srv-2'};
          if (item['isDefault'] == true) {
            for (final existing in store) {
              existing['isDefault'] = false;
            }
          }
          store.add(item);
          return http.Response(jsonEncode({'success': true, 'data': item}), 201);
        }
        if (request.method == 'PATCH' && request.url.path.endsWith('/me/addresses/srv-2')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          final idx = store.indexWhere((e) => e['id'] == 'srv-2');
          if (body['isDefault'] == true) {
            for (final existing in store) {
              existing['isDefault'] = false;
            }
          }
          store[idx] = {...store[idx], ...body};
          return http.Response(jsonEncode({'success': true, 'data': store[idx]}), 200);
        }
        if (request.method == 'DELETE' && request.url.path.endsWith('/me/addresses/srv-1')) {
          store.removeWhere((e) => e['id'] == 'srv-1');
          return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = ApiClient(httpClient: mockClient, tokenStorage: tokenStorage);
      final locationController = LocationController(
        addressService: AddressApiService(
          client: apiClient,
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        ),
      );
      addTearDown(locationController.dispose);

      final synced = await locationController.syncAddressesFromBackend();
      expect(synced, isTrue);
      expect(locationController.savedAddresses.single.id, 'srv-1');

      const nextAddr = SavedAddress(
        id: 'local-tmp',
        label: 'Kantor',
        recipientName: 'Nadia',
        phone: '081234567890',
        province: 'JAWA BARAT',
        city: 'KOTA BANDUNG',
        district: 'COBLONG',
        village: 'DAGO',
        postalCode: '40135',
        streetAddress: 'Jl. Dago No. 22',
        latitude: -6.8852,
        longitude: 107.6135,
        isDefault: false,
      );

      final createRes = await locationController.createAddressRemote(nextAddr);
      expect(createRes.isSuccess, isTrue);
      expect(createRes.address?.id, 'srv-2');
      expect(locationController.savedAddresses.length, 2);

      final defaultRes = await locationController.setDefaultAddressRemote('srv-2');
      expect(defaultRes.isSuccess, isTrue);
      expect(
        locationController.savedAddresses.firstWhere((a) => a.id == 'srv-2').isDefault,
        isTrue,
      );

      final deleteRes = await locationController.deleteAddressRemote('srv-1');
      expect(deleteRes.isSuccess, isTrue);
      expect(locationController.savedAddresses.single.id, 'srv-2');
    });
  });

  group('AppSessionController profile, NIK 409, avatar & AccountHubController sessions', () {
    test(
      'updateProfile calls PATCH /profiles/me, completeNik calls POST /identity/customer/nik & handles 409 lock, uploadProfileAvatar calls POST /profiles/me/avatar',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('servio_profile_token');

        final calledPaths = <String>[];
        final mockClient = MockClient((request) async {
          calledPaths.add('${request.method} ${request.url.path}');
          if (request.method == 'POST' && request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'token': 'servio_profile_token',
                  'user': {
                    'id': 'cust-1',
                    'fullName': 'Rina Awal',
                    'email': 'rina@servio.id',
                    'phone': '081234567890',
                    'role': 'CUSTOMER',
                    'status': 'ACTIVE',
                  },
                },
              }),
              200,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path.endsWith('/profiles/me')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'id': 'cust-1',
                  'name': body['display_name'],
                  'email': 'rina@servio.id',
                  'phone': body['phone'] ?? '081234567890',
                  'bio': body['bio'],
                  'gender': body['gender'],
                  'birth_date': body['birth_date'],
                  'emergency_contact': body['emergency_contact'],
                  'account_status': 'ACTIVE',
                },
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/identity/customer/nik')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            if (body['nik'] == '3174012345678999') {
              return http.Response(
                jsonEncode({
                  'success': false,
                  'code': 'IDENTITY_NIK_PERMANENTLY_LOCKED',
                  'message': 'NIK sudah terkunci permanen dan tidak dapat diubah.',
                }),
                409,
              );
            }
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'nik_masked': '3174************'},
              }),
              200,
            );
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/profiles/me/avatar')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'photo_url': '/storage/avatars/rina_new.png'},
              }),
              200,
            );
          }
          return http.Response('Not Found', 404);
        });

        final authService = AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        );
        final session = AppSessionController(
          authService: authService,
          tokenStorage: tokenStorage,
          enableLocalDemoFallback: false,
        );
        addTearDown(session.dispose);

        final loginRes = await session.loginWithCredentials(
          email: 'rina@servio.id',
          password: 'password123',
        );
        expect(loginRes.isSuccess, isTrue);

        final updateRes = await session.updateProfile(
          displayName: 'Rina Baru',
          phone: '081299990000',
          bio: 'Jakarta Selatan',
          gender: 'PEREMPUAN',
          birthDate: '1996-05-14',
          emergencyContact: '081111222333',
        );
        expect(updateRes.isSuccess, isTrue);
        expect(session.currentUser?.name, 'Rina Baru');
        expect(session.currentUser?.bio, 'Jakarta Selatan');

        final avatarRes = await session.uploadProfileAvatar(
          bytes: const [137, 80, 78, 71, 13, 10, 26, 10],
          filename: 'avatar.png',
          avatarLabel: 'Foto Studio A',
        );
        expect(avatarRes.isSuccess, isTrue);
        expect(session.currentUser?.avatarUrl, '/storage/avatars/rina_new.png');

        // 409 IDENTITY_NIK_PERMANENTLY_LOCKED handling
        final lockRes = await session.completeNik('3174012345678999');
        expect(lockRes.isSuccess, isFalse);
        expect(lockRes.message, contains('terkunci permanen'));

        // Valid write-once NIK submission
        final nikRes = await session.completeNik('3174012345678901');
        expect(nikRes.isSuccess, isTrue);
        expect(session.currentUser?.nik, '3174************');

        expect(calledPaths, contains('PATCH /api/v1/profiles/me'));
        expect(calledPaths, contains('POST /api/v1/profiles/me/avatar'));
        expect(calledPaths, contains('POST /api/v1/identity/customer/nik'));
      },
    );

    test(
      'AccountHubController loads sessions, revokes single session, and revokes all via logout-all',
      () async {
        final tokenStorage = TokenStorage();
        await tokenStorage.saveToken('servio_sess_token');
        final calls = <String>[];

        final mockClient = MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path.endsWith('/auth/sessions')) {
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'id': 'sess-1',
                      'device_name': 'Pixel 8 Pro',
                      'created_ip': '10.0.2.2',
                      'last_seen_at': '2026-12-07T08:00:00Z',
                      'current': true,
                    },
                    {
                      'id': 'sess-2',
                      'device_name': 'Chrome Desktop',
                      'created_ip': '192.168.1.10',
                      'last_seen_at': '2026-12-06T12:00:00Z',
                      'current': false,
                    },
                  ],
                },
              }),
              200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path.endsWith('/auth/sessions/sess-2')) {
            return http.Response('', 204);
          }
          if (request.method == 'POST' &&
              request.url.path.endsWith('/auth/logout-all')) {
            return http.Response('', 204);
          }
          return http.Response('Not Found', 404);
        });

        final authService = AuthApiService(
          client: ApiClient(httpClient: mockClient, tokenStorage: tokenStorage),
          tokenStorage: tokenStorage,
          baseUrl: 'http://127.0.0.1:8001/api/v1',
        );
        final account = AccountHubController(authService: authService);
        addTearDown(account.dispose);

        await account.loadDeviceSessions();
        expect(account.deviceSessions.length, 2);
        expect(account.deviceSessions[1].deviceName, 'Chrome Desktop');

        final revoked = await account.revokeDeviceSessionRemote('sess-2');
        expect(revoked, isTrue);
        expect(account.deviceSessions.length, 1);

        final logoutAllRes = await account.revokeAllOtherSessionsRemote();
        expect(logoutAllRes.success, isTrue);
        expect(logoutAllRes.requiresRelogin, isTrue);
        expect(account.deviceSessions, isEmpty);
        expect(await tokenStorage.readToken(), isNull);

        expect(calls, [
          'GET /api/v1/auth/sessions',
          'DELETE /api/v1/auth/sessions/sess-2',
          'POST /api/v1/auth/logout-all',
        ]);
      },
    );
  });
}
