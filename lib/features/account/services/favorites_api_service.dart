import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../models/account_feature_models.dart';

/// Client for SERVIO Identity Service (`:8001`) customer favorites (`/me/favorites`).
class FavoritesApiService {
  FavoritesApiService({
    ApiClient? client,
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(
             httpClient: httpClient,
             tokenStorage: tokenStorage,
           ),
       _baseUrl = (baseUrl ?? ApiConfig.identityBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;

  /// Closes the underlying HTTP client if owned by this service.
  void close() => _client.close();

  /// Lists customer favorites via `GET /me/favorites` with optional [targetType].
  Future<List<FavoriteItemModel>> listFavorites({String? targetType}) async {
    final normalizedType = targetType?.trim().toUpperCase();
    final response = await _client.get(
      '$_baseUrl/me/favorites',
      queryParameters:
          (normalizedType != null && normalizedType.isNotEmpty)
              ? <String, String>{'target_type': normalizedType}
              : null,
      authenticated: true,
    );

    final data = response['data'];
    final List<dynamic> rawItems;
    if (data is Map<String, dynamic> && data['items'] is List) {
      rawItems = data['items'] as List<dynamic>;
    } else if (data is List) {
      rawItems = data;
    } else if (response['items'] is List) {
      rawItems = response['items'] as List<dynamic>;
    } else {
      rawItems = const <dynamic>[];
    }

    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(FavoriteItemModel.fromBackendJson)
        .toList();
  }

  /// Idempotently saves or updates a favorite snapshot via `POST /me/favorites`.
  Future<FavoriteItemModel> saveFavorite({
    required String targetType,
    required String targetId,
    required String title,
    String? partnerName,
    int priceIdr = 0,
    double? rating,
    String? defaultMode,
    String? technicianName,
    String? lastBookedDate,
    Map<String, dynamic>? metadata,
  }) async {
    final response = await _client.post(
      '$_baseUrl/me/favorites',
      authenticated: true,
      body: _buildPayload(
        targetType: targetType,
        targetId: targetId,
        title: title,
        partnerName: partnerName,
        priceIdr: priceIdr,
        rating: rating,
        defaultMode: defaultMode,
        technicianName: technicianName,
        lastBookedDate: lastBookedDate,
        metadata: metadata,
      ),
    );

    final data = _unwrapDataMap(response);
    final favoriteMap = _asMap(data['favorite']) ?? data;
    if (favoriteMap.isEmpty) {
      throw const ApiException(
        statusCode: 500,
        code: 'INVALID_FAVORITE_RESPONSE',
        message: 'Data favorit tidak ditemukan pada respons server.',
      );
    }
    return FavoriteItemModel.fromBackendJson(favoriteMap);
  }

  /// Toggles a favorite on or off via `POST /me/favorites/toggle`.
  Future<({bool favorited, FavoriteItemModel? favorite})> toggleFavorite({
    required String targetType,
    required String targetId,
    required String title,
    String? partnerName,
    int priceIdr = 0,
    double? rating,
    String? defaultMode,
    String? technicianName,
    String? lastBookedDate,
    Map<String, dynamic>? metadata,
  }) async {
    final response = await _client.post(
      '$_baseUrl/me/favorites/toggle',
      authenticated: true,
      body: _buildPayload(
        targetType: targetType,
        targetId: targetId,
        title: title,
        partnerName: partnerName,
        priceIdr: priceIdr,
        rating: rating,
        defaultMode: defaultMode,
        technicianName: technicianName,
        lastBookedDate: lastBookedDate,
        metadata: metadata,
      ),
    );

    final data = _unwrapDataMap(response);
    final favoriteMap = _asMap(data['favorite']);
    final favorite = favoriteMap != null
        ? FavoriteItemModel.fromBackendJson(favoriteMap)
        : null;
    final favorited = data['favorited'] is bool
        ? data['favorited'] as bool
        : favorite != null;
    return (favorited: favorited, favorite: favorite);
  }

  /// Removes a favorite by row UUID or `target_id` via `DELETE /me/favorites/{id}`.
  Future<void> removeFavorite(String idOrTargetId, {String? targetType}) async {
    final cleanId = idOrTargetId.trim();
    final baseUri = Uri.parse(
      '$_baseUrl/me/favorites/${Uri.encodeComponent(cleanId)}',
    );
    final normalizedType = targetType?.trim().toUpperCase();
    final uri = (normalizedType != null && normalizedType.isNotEmpty)
        ? baseUri.replace(
            queryParameters: <String, String>{'target_type': normalizedType},
          )
        : baseUri;

    await _client.delete(uri.toString(), authenticated: true);
  }

  Map<String, dynamic> _buildPayload({
    required String targetType,
    required String targetId,
    required String title,
    String? partnerName,
    required int priceIdr,
    double? rating,
    String? defaultMode,
    String? technicianName,
    String? lastBookedDate,
    Map<String, dynamic>? metadata,
  }) {
    return <String, dynamic>{
      'target_type': targetType.trim().toUpperCase(),
      'target_id': targetId.trim(),
      'title': title.trim(),
      if (partnerName != null && partnerName.trim().isNotEmpty)
        'partner_name': partnerName.trim(),
      'price_idr': priceIdr < 0 ? 0 : priceIdr,
      if (rating != null) 'rating': rating,
      if (defaultMode != null && defaultMode.trim().isNotEmpty)
        'default_mode': defaultMode.trim(),
      if (technicianName != null && technicianName.trim().isNotEmpty)
        'technician_name': technicianName.trim(),
      if (lastBookedDate != null && lastBookedDate.trim().isNotEmpty)
        'last_booked_date': lastBookedDate.trim(),
      if (metadata != null) 'metadata': metadata,
    };
  }

  Map<String, dynamic> _unwrapDataMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }

  Map<String, dynamic>? _asMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }
    return null;
  }
}
