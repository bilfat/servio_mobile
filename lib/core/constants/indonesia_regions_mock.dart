/// Official Servio service city descriptor with representative coordinates.
class OfficialCity {
  const OfficialCity({
    required this.code,
    required this.label,
    required this.province,
    required this.latitude,
    required this.longitude,
  });

  final String code;
  final String label;
  final String province;
  final double latitude;
  final double longitude;
}

/// Village/Kelurahan node containing its 5-digit Indonesian postal code.
class RegionVillage {
  const RegionVillage({required this.name, required this.postalCode});

  final String name;
  final String postalCode;
}

/// District/Kecamatan node containing child villages.
class RegionDistrict {
  const RegionDistrict({required this.name, required this.villages});

  final String name;
  final List<RegionVillage> villages;
}

/// City/Kota node containing official city code, coordinates, and districts.
class RegionCity {
  const RegionCity({
    required this.code,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.districts,
  });

  final String code;
  final String name;
  final double latitude;
  final double longitude;
  final List<RegionDistrict> districts;
}

/// Province/Provinsi node containing child cities.
class RegionProvince {
  const RegionProvince({required this.name, required this.cities});

  final String name;
  final List<RegionCity> cities;
}

/// Mock Indonesian administrative regions and official Servio city coverage list.
class IndonesiaRegionsMock {
  const IndonesiaRegionsMock._();

  static const List<OfficialCity> officialCities = [
    OfficialCity(code: 'JKT-BARAT', label: 'Jakarta Barat', province: 'DKI Jakarta', latitude: -6.1683, longitude: 106.7588),
    OfficialCity(code: 'JKT-SELATAN', label: 'Jakarta Selatan', province: 'DKI Jakarta', latitude: -6.2615, longitude: 106.8106),
    OfficialCity(code: 'JKT-PUSAT', label: 'Jakarta Pusat', province: 'DKI Jakarta', latitude: -6.1865, longitude: 106.8341),
    OfficialCity(code: 'JKT-TIMUR', label: 'Jakarta Timur', province: 'DKI Jakarta', latitude: -6.2250, longitude: 106.9004),
    OfficialCity(code: 'JKT-UTARA', label: 'Jakarta Utara', province: 'DKI Jakarta', latitude: -6.1384, longitude: 106.8639),
    OfficialCity(code: 'TANGERANG', label: 'Tangerang', province: 'Banten', latitude: -6.1702, longitude: 106.6403),
    OfficialCity(code: 'TANGSEL', label: 'Tangerang Selatan', province: 'Banten', latitude: -6.2886, longitude: 106.7179),
    OfficialCity(code: 'BEKASI', label: 'Bekasi', province: 'Jawa Barat', latitude: -6.2383, longitude: 106.9756),
    OfficialCity(code: 'DEPOK', label: 'Depok', province: 'Jawa Barat', latitude: -6.4025, longitude: 106.7942),
    OfficialCity(code: 'BOGOR', label: 'Bogor', province: 'Jawa Barat', latitude: -6.5971, longitude: 106.8060),
    OfficialCity(code: 'BANDUNG', label: 'Bandung', province: 'Jawa Barat', latitude: -6.9175, longitude: 107.6191),
    OfficialCity(code: 'SURABAYA', label: 'Surabaya', province: 'Jawa Timur', latitude: -7.2575, longitude: 112.7521),
  ];

  static const List<RegionProvince> provinces = [
    RegionProvince(
      name: 'DKI Jakarta',
      cities: [
        RegionCity(
          code: 'JKT-SELATAN',
          name: 'Jakarta Selatan',
          latitude: -6.2615,
          longitude: 106.8106,
          districts: [
            RegionDistrict(
              name: 'Kebayoran Baru',
              villages: [
                RegionVillage(name: 'Senayan', postalCode: '12190'),
                RegionVillage(name: 'Melawai', postalCode: '12160'),
                RegionVillage(name: 'Gandaria Utara', postalCode: '12140'),
              ],
            ),
            RegionDistrict(
              name: 'Tebet',
              villages: [
                RegionVillage(name: 'Tebet Barat', postalCode: '12810'),
                RegionVillage(name: 'Tebet Timur', postalCode: '12820'),
              ],
            ),
            RegionDistrict(
              name: 'Cilandak',
              villages: [
                RegionVillage(name: 'Cipete Selatan', postalCode: '12410'),
                RegionVillage(name: 'Pondok Labu', postalCode: '12450'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'JKT-BARAT',
          name: 'Jakarta Barat',
          latitude: -6.1683,
          longitude: 106.7588,
          districts: [
            RegionDistrict(
              name: 'Palmerah',
              villages: [
                RegionVillage(name: 'Kemanggisan', postalCode: '11480'),
                RegionVillage(name: 'Slipi', postalCode: '11410'),
              ],
            ),
            RegionDistrict(
              name: 'Kebon Jeruk',
              villages: [
                RegionVillage(name: 'Duri Kepa', postalCode: '11510'),
                RegionVillage(name: 'Kedoya Selatan', postalCode: '11520'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'JKT-PUSAT',
          name: 'Jakarta Pusat',
          latitude: -6.1865,
          longitude: 106.8341,
          districts: [
            RegionDistrict(
              name: 'Menteng',
              villages: [
                RegionVillage(name: 'Menteng', postalCode: '10310'),
                RegionVillage(name: 'Gondangdia', postalCode: '10350'),
              ],
            ),
            RegionDistrict(
              name: 'Tanah Abang',
              villages: [
                RegionVillage(name: 'Bendungan Hilir', postalCode: '10210'),
                RegionVillage(name: 'Karet Tengsin', postalCode: '10220'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'JKT-TIMUR',
          name: 'Jakarta Timur',
          latitude: -6.2250,
          longitude: 106.9004,
          districts: [
            RegionDistrict(
              name: 'Duren Sawit',
              villages: [
                RegionVillage(name: 'Pondok Bambu', postalCode: '13430'),
                RegionVillage(name: 'Klender', postalCode: '13470'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'JKT-UTARA',
          name: 'Jakarta Utara',
          latitude: -6.1384,
          longitude: 106.8639,
          districts: [
            RegionDistrict(
              name: 'Kelapa Gading',
              villages: [
                RegionVillage(name: 'Kelapa Gading Barat', postalCode: '14240'),
                RegionVillage(name: 'Kelapa Gading Timur', postalCode: '14240'),
              ],
            ),
          ],
        ),
      ],
    ),
    RegionProvince(
      name: 'Banten',
      cities: [
        RegionCity(
          code: 'TANGERANG',
          name: 'Tangerang',
          latitude: -6.1702,
          longitude: 106.6403,
          districts: [
            RegionDistrict(
              name: 'Karawaci',
              villages: [
                RegionVillage(name: 'Bojong Jaya', postalCode: '15115'),
                RegionVillage(name: 'Cimone', postalCode: '15114'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'TANGSEL',
          name: 'Tangerang Selatan',
          latitude: -6.2886,
          longitude: 106.7179,
          districts: [
            RegionDistrict(
              name: 'Serpong',
              villages: [
                RegionVillage(name: 'Rawa Buntu', postalCode: '15318'),
                RegionVillage(name: 'Lengkong Gudang', postalCode: '15321'),
              ],
            ),
          ],
        ),
      ],
    ),
    RegionProvince(
      name: 'Jawa Barat',
      cities: [
        RegionCity(
          code: 'BEKASI',
          name: 'Bekasi',
          latitude: -6.2383,
          longitude: 106.9756,
          districts: [
            RegionDistrict(
              name: 'Bekasi Barat',
              villages: [
                RegionVillage(name: 'Bintara', postalCode: '17134'),
                RegionVillage(name: 'Kranji', postalCode: '17135'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'DEPOK',
          name: 'Depok',
          latitude: -6.4025,
          longitude: 106.7942,
          districts: [
            RegionDistrict(
              name: 'Beji',
              villages: [
                RegionVillage(name: 'Pondok Cina', postalCode: '16424'),
                RegionVillage(name: 'Kemiri Muka', postalCode: '16423'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'BOGOR',
          name: 'Bogor',
          latitude: -6.5971,
          longitude: 106.8060,
          districts: [
            RegionDistrict(
              name: 'Bogor Tengah',
              villages: [
                RegionVillage(name: 'Paledang', postalCode: '16122'),
                RegionVillage(name: 'Babakan', postalCode: '16128'),
              ],
            ),
          ],
        ),
        RegionCity(
          code: 'BANDUNG',
          name: 'Bandung',
          latitude: -6.9175,
          longitude: 107.6191,
          districts: [
            RegionDistrict(
              name: 'Coblong',
              villages: [
                RegionVillage(name: 'Dago', postalCode: '40135'),
                RegionVillage(name: 'Lebakgede', postalCode: '40132'),
              ],
            ),
          ],
        ),
      ],
    ),
    RegionProvince(
      name: 'Jawa Timur',
      cities: [
        RegionCity(
          code: 'SURABAYA',
          name: 'Surabaya',
          latitude: -7.2575,
          longitude: 112.7521,
          districts: [
            RegionDistrict(
              name: 'Gubeng',
              villages: [
                RegionVillage(name: 'Airlangga', postalCode: '60286'),
                RegionVillage(name: 'Kertajaya', postalCode: '60282'),
              ],
            ),
          ],
        ),
      ],
    ),
  ];

  static List<String> get provinceNames =>
      provinces.map((p) => p.name).toList(growable: false);

  static OfficialCity? findCityByCode(String code) {
    final normalized = code.trim().toUpperCase();
    for (final city in officialCities) {
      if (city.code == normalized) return city;
    }
    return null;
  }

  static OfficialCity? findCityByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final city in officialCities) {
      if (city.label.toLowerCase() == normalized) return city;
    }
    return null;
  }

  static List<RegionCity> citiesForProvince(String provinceName) {
    for (final province in provinces) {
      if (province.name == provinceName) return province.cities;
    }
    return const [];
  }

  static List<RegionDistrict> districtsForCity(
    String provinceName,
    String cityName,
  ) {
    for (final city in citiesForProvince(provinceName)) {
      if (city.name == cityName) return city.districts;
    }
    return const [];
  }

  static List<RegionVillage> villagesForDistrict(
    String provinceName,
    String cityName,
    String districtName,
  ) {
    for (final district in districtsForCity(provinceName, cityName)) {
      if (district.name == districtName) return district.villages;
    }
    return const [];
  }
}
