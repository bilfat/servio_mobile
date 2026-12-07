import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/network/api_exception.dart';

/// Administrative region node returned by the Emsifa Wilayah Indonesia API.
class EmsifaRegionItem {
  const EmsifaRegionItem({
    required this.id,
    required this.name,
    this.provinceId,
    this.regencyId,
    this.districtId,
    this.postalCode,
  });

  final String id;
  final String name;
  final String? provinceId;
  final String? regencyId;
  final String? districtId;
  final String? postalCode;

  factory EmsifaRegionItem.fromJson(Map<String, dynamic> json) {
    return EmsifaRegionItem(
      id: (json['id'] ?? '').toString().trim(),
      name: (json['name'] ?? '').toString().trim(),
      provinceId: _optionalString(json['province_id']),
      regencyId: _optionalString(json['regency_id']),
      districtId: _optionalString(json['district_id']),
      postalCode: _optionalString(json['postal_code']),
    );
  }

  static String? _optionalString(Object? value) {
    if (value == null) return null;
    final trimmed = value.toString().trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// Client for Emsifa Wilayah Indonesia public API with in-memory caching.
class EmsifaRegionService {
  EmsifaRegionService({
    http.Client? httpClient,
    String baseUrl = defaultBaseUrl,
    Duration timeout = const Duration(seconds: 15),
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsClient = httpClient == null,
       _baseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), ''),
       _timeout = timeout;

  static const String defaultBaseUrl =
      'https://www.emsifa.com/api-wilayah-indonesia/api';

  /// Fallback postal code lookup by uppercase district name (matches web `AddressCascadingForm.tsx`).
  static const Map<String, String> knownPostalCodes = <String, String>{
    'KEBON JERUK': '11530',
    'KEMBANGAN': '11610',
    'PALMERAH': '11480',
    'GROGOL PETAMBURAN': '11470',
    'TAMBORA': '11210',
    'TAMAN SARI': '11180',
    'CENGKARENG': '11730',
    'KALI DERES': '11840',
    'TEBET': '12810',
    'SETIABUDI': '12910',
    'MAMPANG PRAPATAN': '12790',
    'PASAR MINGGU': '12520',
    'KEBAYORAN BARU': '12110',
    'KEBAYORAN LAMA': '12240',
    'PANCORAN': '12780',
    'JAGAKARSA': '12620',
    'GAMBIR': '10110',
    'MENTENG': '10310',
    'SENEN': '10410',
    'CAKUNG': '13910',
    'PULOGADUNG': '13220',
    'DUREN SAWIT': '13440',
    'COBLONG': '40135',
    'SUKAJADI': '40162',
    'GUBENG': '60281',
    'TEGALSARI': '60262',
  };

  final http.Client _httpClient;
  final bool _ownsClient;
  final String _baseUrl;
  final Duration _timeout;
  final Map<String, List<EmsifaRegionItem>> _cache =
      <String, List<EmsifaRegionItem>>{};

  /// Returns an estimated Indonesian postal code for [districtName] when known.
  static String? estimatePostalCode(String? districtName) {
    if (districtName == null || districtName.trim().isEmpty) return null;
    return knownPostalCodes[districtName.trim().toUpperCase()];
  }

  /// Clears all cached Emsifa region lists.
  void clearCache() => _cache.clear();

  /// Fetches all Indonesian provinces (`provinces.json`).
  Future<List<EmsifaRegionItem>> getProvinces() {
    return _fetchList(
      cacheKey: 'provinces',
      path: 'provinces.json',
      errorContext: 'data provinsi',
    );
  }

  /// Fetches regencies/cities for [provinceId] (`regencies/{provinceId}.json`).
  Future<List<EmsifaRegionItem>> getRegencies(String provinceId) {
    final cleanId = provinceId.trim();
    if (cleanId.isEmpty) return Future.value(const []);
    return _fetchList(
      cacheKey: 'regencies_$cleanId',
      path: 'regencies/${Uri.encodeComponent(cleanId)}.json',
      errorContext: 'daftar Kota/Kabupaten',
    );
  }

  /// Fetches districts/kecamatan for [regencyId] (`districts/{regencyId}.json`).
  Future<List<EmsifaRegionItem>> getDistricts(String regencyId) {
    final cleanId = regencyId.trim();
    if (cleanId.isEmpty) return Future.value(const []);
    return _fetchList(
      cacheKey: 'districts_$cleanId',
      path: 'districts/${Uri.encodeComponent(cleanId)}.json',
      errorContext: 'daftar Kecamatan',
    );
  }

  /// Fetches villages/kelurahan for [districtId] (`villages/{districtId}.json`).
  Future<List<EmsifaRegionItem>> getVillages(String districtId) {
    final cleanId = districtId.trim();
    if (cleanId.isEmpty) return Future.value(const []);
    return _fetchList(
      cacheKey: 'villages_$cleanId',
      path: 'villages/${Uri.encodeComponent(cleanId)}.json',
      errorContext: 'daftar Kelurahan/Desa',
    );
  }

  Future<List<EmsifaRegionItem>> _fetchList({
    required String cacheKey,
    required String path,
    required String errorContext,
  }) async {
    final cached = _cache[cacheKey];
    if (cached != null) return cached;

    final uri = Uri.parse('$_baseUrl/$path');
    final http.Response response;
    try {
      response = await _httpClient.get(uri).timeout(_timeout);
    } on TimeoutException {
      throw ApiException.network(
        'Waktu koneksi API Wilayah habis saat memuat $errorContext.',
        code: 'EMSIFA_TIMEOUT',
      );
    } on http.ClientException catch (error) {
      throw ApiException.network(
        'Gagal terhubung ke API Wilayah Indonesia: ${error.message}',
        code: 'EMSIFA_NETWORK_ERROR',
      );
    } catch (error) {
      if (error.runtimeType.toString().contains('SocketException')) {
        throw ApiException.network(
          'Tidak dapat terhubung ke API Wilayah Indonesia. Periksa koneksi internet Anda.',
          code: 'EMSIFA_NETWORK_UNREACHABLE',
        );
      }
      rethrow;
    }

    if (response.statusCode != 200) {
      throw ApiException(
        statusCode: response.statusCode,
        code: 'EMSIFA_HTTP_${response.statusCode}',
        message:
            'Gagal memuat $errorContext dari API Wilayah (HTTP ${response.statusCode}).',
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('Expected JSON list');
      }
      final items = List<EmsifaRegionItem>.unmodifiable(
        decoded
            .whereType<Map<String, dynamic>>()
            .map(EmsifaRegionItem.fromJson)
            .where((item) => item.id.isNotEmpty && item.name.isNotEmpty),
      );
      _cache[cacheKey] = items;
      return items;
    } on FormatException {
      throw const ApiException(
        statusCode: 500,
        code: 'EMSIFA_INVALID_JSON',
        message: 'Format respons API Wilayah Indonesia tidak valid.',
      );
    }
  }

  /// Closes the underlying HTTP client when owned by this instance.
  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }
}
