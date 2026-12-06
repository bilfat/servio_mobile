import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';

/// Customer saved service/delivery address model (`CUST-02`).
class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.recipientName,
    required this.phone,
    required this.province,
    required this.city,
    required this.district,
    required this.village,
    required this.postalCode,
    required this.streetAddress,
    this.rtRw,
    this.landmark,
    required this.latitude,
    required this.longitude,
    this.isDefault = false,
    this.cityCode,
  });

  final String id;
  final String label;
  final String recipientName;
  final String phone;
  final String province;
  final String city;
  final String district;
  final String village;
  final String postalCode;
  final String streetAddress;
  final String? rtRw;
  final String? landmark;
  final double latitude;
  final double longitude;
  final bool isDefault;
  final String? cityCode;

  /// Resolves the Servio official city code for coverage checks.
  String get resolvedCityCode {
    if (cityCode != null && cityCode!.isNotEmpty) {
      return cityCode!;
    }
    return IndonesiaRegionsMock.findCityByName(city)?.code ?? 'JKT-SELATAN';
  }

  /// Compact display string used in header and cards.
  String get shortLabel => '$city, $district';

  /// Multi-part street summary for address book cards.
  String get fullAddress {
    final parts = <String>[
      streetAddress,
      if (rtRw != null && rtRw!.trim().isNotEmpty) 'RT/RW ${rtRw!.trim()}',
      '$village, $district',
      '$city, $province $postalCode',
    ];
    return parts.join(', ');
  }

  SavedAddress copyWith({
    String? id,
    String? label,
    String? recipientName,
    String? phone,
    String? province,
    String? city,
    String? district,
    String? village,
    String? postalCode,
    String? streetAddress,
    String? rtRw,
    String? landmark,
    double? latitude,
    double? longitude,
    bool? isDefault,
    String? cityCode,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      province: province ?? this.province,
      city: city ?? this.city,
      district: district ?? this.district,
      village: village ?? this.village,
      postalCode: postalCode ?? this.postalCode,
      streetAddress: streetAddress ?? this.streetAddress,
      rtRw: rtRw ?? this.rtRw,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
      cityCode: cityCode ?? this.cityCode,
    );
  }
}
