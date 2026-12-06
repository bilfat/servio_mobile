import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/features/location/models/saved_address.dart';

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
  LocationController() {
    _savedAddresses.addAll(_seededAddresses);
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
  }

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

  ActiveLocation get activeLocation => _activeLocation;
  List<SavedAddress> get savedAddresses => UnmodifiableListView(_savedAddresses);
  bool get isGpsActive => _activeLocation.isGpsActive;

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
