import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/saved_address.dart';

/// Client for SERVIO Identity Service customer address book (`/api/v1/me/addresses`).
class AddressApiService {
  AddressApiService({
    ApiClient? client,
    TokenStorage? tokenStorage,
    String? baseUrl,
  }) : _client =
           client ??
           ApiClient(tokenStorage: tokenStorage ?? TokenStorage()),
       _baseUrl = (baseUrl ?? ApiConfig.identityBaseUrl).replaceFirst(
         RegExp(r'/+$'),
         '',
       );

  final ApiClient _client;
  final String _baseUrl;

  /// Lists all active saved addresses via `GET /me/addresses`.
  Future<List<SavedAddress>> listAddresses() async {
    final response = await _client.get('$_baseUrl/me/addresses');
    final data = response['data'] ?? response['items'];
    final List<dynamic> rawList;
    if (data is List) {
      rawList = data;
    } else if (data is Map<String, dynamic> && data['items'] is List) {
      rawList = data['items'] as List<dynamic>;
    } else {
      rawList = const [];
    }

    return rawList
        .whereType<Map<String, dynamic>>()
        .map(SavedAddress.fromBackendJson)
        .toList();
  }

  /// Creates a new saved address via `POST /me/addresses`.
  Future<SavedAddress> createAddress(SavedAddress address) async {
    final response = await _client.post(
      '$_baseUrl/me/addresses',
      body: address.toBackendJson(),
    );
    return SavedAddress.fromBackendJson(_unwrapMap(response));
  }

  /// Updates an existing saved address via `PATCH /me/addresses/{id}`.
  Future<SavedAddress> updateAddress(SavedAddress address) async {
    final response = await _client.patch(
      '$_baseUrl/me/addresses/${Uri.encodeComponent(address.id.trim())}',
      body: address.toBackendJson(),
    );
    return SavedAddress.fromBackendJson(_unwrapMap(response));
  }

  /// Deletes a saved address via `DELETE /me/addresses/{id}`.
  Future<void> deleteAddress(String id) async {
    await _client.delete(
      '$_baseUrl/me/addresses/${Uri.encodeComponent(id.trim())}',
    );
  }

  Map<String, dynamic> _unwrapMap(Map<String, dynamic> response) {
    final data = response['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return response;
  }
}
