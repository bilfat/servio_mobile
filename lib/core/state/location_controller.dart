import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/core/network/api_exception.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';
import 'package:servio_mobile/features/location/services/address_api_service.dart';

/// Result of an async address book mutation on [LocationController].
class LocationActionResult {
  const LocationActionResult({
    required this.isSuccess,
    this.address,
    this.message,
  });

  const LocationActionResult.success(this.address, {this.message})
    : isSuccess = true;

  const LocationActionResult.failure(this.message)
    : isSuccess = false,
      address = null;

  final bool isSuccess;
  final SavedAddress? address;
  final String? message;
}

/// Currently active customer location state used for distance & coverage checks.
class ActiveLocation {
  const ActiveLocation({
    required this.label,
    required this.cityCode,
    required this.latitude,
    required this.longitude,
    this.isGpsActive = false,
    this.selectedAddressId,
  });

  final String label;
  final String cityCode;
  final double latitude;
  final double longitude;
  final bool isGpsActive;
  final String? selectedAddressId;

  ActiveLocation copyWith({
    String? label,
    String? cityCode,
    double? latitude,
    double? longitude,
    bool? isGpsActive,
    String? selectedAddressId,
  }) {
    return ActiveLocation(
      label: label ?? this.label,
      cityCode: cityCode ?? this.cityCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isGpsActive: isGpsActive ?? this.isGpsActive,
      selectedAddressId: selectedAddressId ?? this.selectedAddressId,
    );
  }
}

/// Manages active service/delivery location, mock GPS detection, and saved address book.
class LocationController extends ChangeNotifier {
  LocationController({
    AddressApiService? addressService,
    bool Function()? canUseRemote,
  }) : _addressService = addressService,
       _canUseRemote = canUseRemote {
    _resetAddressesToSeeded();
  }

  final AddressApiService? _addressService;
  final bool Function()? _canUseRemote;

  static const List<SavedAddress> _seededAddresses = [
    SavedAddress(
      id: 'addr-jaksel-1',
      label: 'Rumah',
      recipientName: 'Nadia Putri',
      phone: '081298765432',
      province: 'DKI Jakarta',
      city: 'Jakarta Selatan',
      district: 'Kebayoran Baru',
      village: 'Melawai',
      postalCode: '12160',
      streetAddress: 'Jl. Dharmawangsa Raya No. 18',
      rtRw: '003/005',
      landmark: 'Sebelah Apotek Dharmawangsa',
      latitude: -6.2442,
      longitude: 106.7988,
      isDefault: true,
      cityCode: 'JKT-SELATAN',
    ),
    SavedAddress(
      id: 'addr-jakbar-2',
      label: 'Kantor',
      recipientName: 'Nadia Putri',
      phone: '081298765432',
      province: 'DKI Jakarta',
      city: 'Jakarta Barat',
      district: 'Palmerah',
      village: 'Kemanggisan',
      postalCode: '11480',
      streetAddress: 'Jl. Kemanggisan Raya No. 45',
      rtRw: '004/002',
      landmark: 'Gedung Graha Tekno Lt. 3',
      latitude: -6.2019,
      longitude: 106.7815,
      isDefault: false,
      cityCode: 'JKT-BARAT',
    ),
  ];

  final List<SavedAddress> _savedAddresses = <SavedAddress>[];
  late ActiveLocation _activeLocation;
  bool _isSyncingAddresses = false;
  String? _addressError;

  ActiveLocation get activeLocation => _activeLocation;
  List<SavedAddress> get savedAddresses => UnmodifiableListView(_savedAddresses);
  bool get isGpsActive => _activeLocation.isGpsActive;
  bool get isSyncingAddresses => _isSyncingAddresses;
  String? get addressError => _addressError;
  bool get isRemoteEnabled =>
      _addressService != null && (_canUseRemote?.call() ?? true);

  void _resetAddressesToSeeded() {
    _savedAddresses
      ..clear()
      ..addAll(_seededAddresses);
    final initial = _savedAddresses.firstWhere(
      (addr) => addr.isDefault,
      orElse: () => _savedAddresses.first,
    );
    _activeLocation = ActiveLocation(
      label: initial.shortLabel,
      cityCode: initial.resolvedCityCode,
      latitude: initial.latitude,
      longitude: initial.longitude,
      isGpsActive: false,
      selectedAddressId: initial.id,
    );
    _addressError = null;
  }

  /// Restores seeded addresses when logging out of a live backend session.
  void resetToSeeded() {
    _resetAddressesToSeeded();
    notifyListeners();
  }

  /// Syncs saved addresses from `GET /api/v1/me/addresses` when remote mode is active.
  Future<bool> syncAddressesFromBackend() async {
    if (!isRemoteEnabled) return true;
    _isSyncingAddresses = true;
    _addressError = null;
    notifyListeners();

    try {
      final remote = await _addressService!.listAddresses();
      _savedAddresses
        ..clear()
        ..addAll(remote);
      if (_savedAddresses.isNotEmpty) {
        final preferred = _savedAddresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => _savedAddresses.first,
        );
        _activeLocation = ActiveLocation(
          label: preferred.shortLabel,
          cityCode: preferred.resolvedCityCode,
          latitude: preferred.latitude,
          longitude: preferred.longitude,
          isGpsActive: false,
          selectedAddressId: preferred.id,
        );
      } else {
        _activeLocation = const ActiveLocation(
          label: 'Jakarta Selatan',
          cityCode: 'JKT-SELATAN',
          latitude: -6.2615,
          longitude: 106.8106,
          isGpsActive: false,
        );
      }
      return true;
    } on ApiException catch (e) {
      _addressError = e.message;
      return false;
    } catch (_) {
      _addressError = 'Gagal memuat buku alamat dari server.';
      return false;
    } finally {
      _isSyncingAddresses = false;
      notifyListeners();
    }
  }

  /// Creates an address on the backend (`POST /me/addresses`) or locally in demo mode.
  Future<LocationActionResult> createAddressRemote(
    SavedAddress address, {
    bool selectImmediately = true,
  }) async {
    if (!isRemoteEnabled) {
      addAddress(address, selectImmediately: selectImmediately);
      return LocationActionResult.success(
        address,
        message: 'Alamat baru ditambahkan.',
      );
    }

    try {
      final created = await _addressService!.createAddress(address);
      addAddress(created, selectImmediately: selectImmediately);
      return LocationActionResult.success(
        created,
        message: 'Alamat baru ditambahkan.',
      );
    } on ApiException catch (e) {
      return LocationActionResult.failure(e.message);
    } catch (_) {
      return const LocationActionResult.failure(
        'Gagal menyimpan alamat baru. Silakan coba lagi.',
      );
    }
  }

  /// Updates an address on the backend (`PATCH /me/addresses/{id}`) or locally in demo mode.
  Future<LocationActionResult> updateAddressRemote(
    SavedAddress address, {
    bool selectImmediately = true,
  }) async {
    if (!isRemoteEnabled) {
      addAddress(address, selectImmediately: selectImmediately);
      return LocationActionResult.success(
        address,
        message: 'Alamat ${address.label} diperbarui.',
      );
    }

    try {
      final updated = await _addressService!.updateAddress(address);
      addAddress(updated, selectImmediately: selectImmediately);
      return LocationActionResult.success(
        updated,
        message: 'Alamat ${updated.label} diperbarui.',
      );
    } on ApiException catch (e) {
      return LocationActionResult.failure(e.message);
    } catch (_) {
      return const LocationActionResult.failure(
        'Gagal memperbarui alamat. Silakan coba lagi.',
      );
    }
  }

  /// Marks [addressId] as default via `PATCH /me/addresses/{id}` or locally in demo mode.
  Future<LocationActionResult> setDefaultAddressRemote(String addressId) async {
    final idx = _savedAddresses.indexWhere((a) => a.id == addressId);
    if (idx < 0) {
      return const LocationActionResult.failure('Alamat tidak ditemukan.');
    }
    final target = _savedAddresses[idx];

    if (!isRemoteEnabled) {
      setDefaultAddress(addressId);
      return LocationActionResult.success(
        _savedAddresses[idx],
        message: '"${target.label}" ditetapkan sebagai Alamat Utama.',
      );
    }

    try {
      final updated = await _addressService!.updateAddress(
        target.copyWith(isDefault: true),
      );
      addAddress(updated);
      return LocationActionResult.success(
        updated,
        message: '"${updated.label}" ditetapkan sebagai Alamat Utama.',
      );
    } on ApiException catch (e) {
      return LocationActionResult.failure(e.message);
    } catch (_) {
      return const LocationActionResult.failure(
        'Gagal menetapkan alamat utama. Silakan coba lagi.',
      );
    }
  }

  /// Deletes [addressId] via `DELETE /me/addresses/{id}` or locally in demo mode.
  Future<LocationActionResult> deleteAddressRemote(String addressId) async {
    if (!isRemoteEnabled) {
      final removed = removeAddress(addressId);
      if (!removed) {
        return const LocationActionResult.failure(
          'Minimal satu alamat tersimpan harus dipertahankan.',
        );
      }
      return const LocationActionResult.success(
        null,
        message: 'Alamat berhasil dihapus.',
      );
    }

    try {
      await _addressService!.deleteAddress(addressId);
      _removeAddressUnchecked(addressId);
      return const LocationActionResult.success(
        null,
        message: 'Alamat berhasil dihapus.',
      );
    } on ApiException catch (e) {
      return LocationActionResult.failure(e.message);
    } catch (_) {
      return const LocationActionResult.failure(
        'Gagal menghapus alamat. Silakan coba lagi.',
      );
    }
  }

  void _removeAddressUnchecked(String addressId) {
    final idx = _savedAddresses.indexWhere((a) => a.id == addressId);
    if (idx < 0) return;

    final removed = _savedAddresses.removeAt(idx);
    if (_savedAddresses.isEmpty) {
      _activeLocation = const ActiveLocation(
        label: 'Jakarta Selatan',
        cityCode: 'JKT-SELATAN',
        latitude: -6.2615,
        longitude: 106.8106,
        isGpsActive: false,
      );
      notifyListeners();
      return;
    }

    if (removed.isDefault && !_savedAddresses.any((a) => a.isDefault)) {
      _savedAddresses[0] = _savedAddresses[0].copyWith(isDefault: true);
    }
    if (_activeLocation.selectedAddressId == removed.id) {
      final fallback = _savedAddresses.firstWhere(
        (a) => a.isDefault,
        orElse: () => _savedAddresses.first,
      );
      selectAddress(fallback);
      return;
    }
    notifyListeners();
  }

  /// Simulates GPS detection resolving the user's current position in Jakarta Selatan.
  void detectMockGps() {
    _activeLocation = const ActiveLocation(
      label: 'Jakarta Selatan, Kebayoran Baru (GPS Aktif)',
      cityCode: 'JKT-SELATAN',
      latitude: -6.2442,
      longitude: 106.7988,
      isGpsActive: true,
    );
    notifyListeners();
  }

  /// Selects a saved customer address and clears the GPS-override flag.
  void selectAddress(SavedAddress address) {
    _activeLocation = ActiveLocation(
      label: address.shortLabel,
      cityCode: address.resolvedCityCode,
      latitude: address.latitude,
      longitude: address.longitude,
      isGpsActive: false,
      selectedAddressId: address.id,
    );
    notifyListeners();
  }

  /// Adds or updates a saved address and optionally selects it as active.
  void addAddress(SavedAddress address, {bool selectImmediately = true}) {
    if (address.isDefault) {
      for (var i = 0; i < _savedAddresses.length; i++) {
        if (_savedAddresses[i].isDefault) {
          _savedAddresses[i] = _savedAddresses[i].copyWith(isDefault: false);
        }
      }
    }

    final existingIndex = _savedAddresses.indexWhere((a) => a.id == address.id);
    if (existingIndex >= 0) {
      _savedAddresses[existingIndex] = address;
    } else {
      _savedAddresses.add(address);
    }

    if (selectImmediately) {
      selectAddress(address);
    } else {
      notifyListeners();
    }
  }

  /// Marks [addressId] as the default address (`CUST-27`).
  void setDefaultAddress(String addressId) {
    final idx = _savedAddresses.indexWhere((a) => a.id == addressId);
    if (idx < 0) return;

    for (var i = 0; i < _savedAddresses.length; i++) {
      final isTarget = i == idx;
      if (_savedAddresses[i].isDefault != isTarget) {
        _savedAddresses[i] = _savedAddresses[i].copyWith(isDefault: isTarget);
      }
    }
    selectAddress(_savedAddresses[idx]);
  }

  /// Removes a saved address unless it is the last remaining entry, promoting fallback default.
  bool removeAddress(String addressId) {
    if (_savedAddresses.length <= 1) return false;
    final idx = _savedAddresses.indexWhere((a) => a.id == addressId);
    if (idx < 0) return false;

    final removed = _savedAddresses.removeAt(idx);
    if (removed.isDefault && !_savedAddresses.any((a) => a.isDefault)) {
      _savedAddresses[0] = _savedAddresses[0].copyWith(isDefault: true);
    }
    if (_activeLocation.selectedAddressId == removed.id) {
      final fallback = _savedAddresses.firstWhere(
        (a) => a.isDefault,
        orElse: () => _savedAddresses.first,
      );
      selectAddress(fallback);
      return true;
    }
    notifyListeners();
    return true;
  }

  /// Switches the active location by official city code and display label.
  void selectCityCode(String code, String label) {
    final official = IndonesiaRegionsMock.findCityByCode(code);
    _activeLocation = ActiveLocation(
      label: label,
      cityCode: official?.code ?? code,
      latitude: official?.latitude ?? -6.2615,
      longitude: official?.longitude ?? 106.8106,
      isGpsActive: false,
    );
    notifyListeners();
  }
}
