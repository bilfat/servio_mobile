import 'package:servio_mobile/data/mock/mock_services_extra.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';

/// Mock catalog repository of verified Servio services across all 6 big domains.
class MockServices {
  const MockServices._();

  static const List<String> _jabodetabekCities = [
    'JKT-SELATAN',
    'JKT-BARAT',
    'JKT-PUSAT',
    'JKT-TIMUR',
    'JKT-UTARA',
    'TANGERANG',
    'TANGSEL',
    'BEKASI',
    'DEPOK',
  ];

  static const List<ServiceItemModel> _coreItems = [
    ServiceItemModel(
      id: 'srv-cuci-ac',
      categoryId: 'cat-rep-ac',
      subcategoryId: 'sub-ac-cuci',
      domainId: 'repair',
      title: 'Cuci AC Split & Cek Tekanan Freon',
      description:
          'Pencucian menyeluruh evaporator indoor, kipas blower, kondensor outdoor, serta pengecekan tekanan freon & ampere.',
      providerId: 'prv-sejuk-jaya',
      providerName: 'Sejuk Jaya Teknik',
      providerCity: 'Jakarta Selatan',
      minPrice: 85000,
      maxPrice: 150000,
      surveyFee: 0,
      surveyRequirement: SurveyRequirement.gratis,
      durationLabel: '45 - 60 Menit',
      rating: 4.9,
      completedJobs: 420,
      warrantyDays: 30,
      warrantyName: 'Garansi Dingin & Bebas Bocor 30 Hari',
      warrantyCoverage: 'Pembersihan ulang saluran drainase bila menetes pasca cuci.',
      warrantyExclusions: 'Kerusakan modul PCB atau kebocoran pipa tanam dinding.',
      warrantyTerms: 'Klaim garansi melalui menu Garansi Aktif di aplikasi Servio.',
      sopSteps: [
        'Cek suhu awal, tekanan freon, dan ampere kompresor',
        'Pasang terpal pelindung dinding dan cuci unit indoor',
        'Tembak saluran pembuangan agar bebas lendir penyumbat',
        'Cuci kondensor outdoor dan verifikasi suhu akhir Before-After',
      ],
      includedItems: ['Cuci unit indoor & outdoor', 'Cek tekanan freon R32/R410A'],
      excludedItems: ['Penambahan freon jika tekanan kurang dari standar'],
      customerRequirements: ['Siapkan tangga lipat bila posisi AC > 3.5 meter'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.2560,
      longitude: 106.8095,
      imageIconKey: 'fan',
      isFeatured: true,
    ),
    ServiceItemModel(
      id: 'srv-perbaikan-ac',
      categoryId: 'cat-rep-ac',
      subcategoryId: 'sub-ac-isi-freon',
      domainId: 'repair',
      title: 'Perbaikan AC Tidak Dingin, Bocor & Isi Freon R32',
      description:
          'Diagnosa menyeluruh AC tidak dingin, bocor air indoor, kebocoran sambungan flare, serta isi ulang refrigeran R32.',
      providerId: 'prv-sejuk-jaya',
      providerName: 'Sejuk Jaya Teknik',
      providerCity: 'Jakarta Selatan',
      minPrice: 180000,
      maxPrice: 650000,
      surveyFee: 50000,
      surveyRequirement: SurveyRequirement.required,
      durationLabel: '1.5 - 3 Jam',
      rating: 4.9,
      completedJobs: 318,
      warrantyDays: 60,
      warrantyName: 'Garansi Perbaikan & Freon 60 Hari',
      warrantyCoverage: 'Perbaikan ulang kebocoran titik sambungan yang sama.',
      warrantyExclusions: 'Kompresor mati total akibat usia unit > 10 tahun.',
      warrantyTerms: 'Biaya survei Rp 50.000 otomatis memotong tagihan bila disetujui.',
      sopSteps: [
        'Pemeriksaan kebocoran pipa & sambungan dengan busa tekanan',
        'Pengajuan rincian biaya perbaikan & pilihan sumber sparepart',
        'Vakum sistem & pengisian freon R32 sesuai timbangan digital',
        'Pengujian suhu dingin stabil minimal 15 menit',
      ],
      includedItems: ['Diagnosa alat ukur tekanan', 'Potongan biaya survei'],
      excludedItems: ['Kompresor atau modul inverter baru bila rusak berat'],
      customerRequirements: ['Akses unit outdoor aman dijangkau teknisi'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.2560,
      longitude: 106.8095,
      imageIconKey: 'thermometerCold',
      isFeatured: true,
    ),
    ServiceItemModel(
      id: 'srv-kulkas-pcb',
      categoryId: 'cat-rep-elektronik',
      subcategoryId: 'sub-kulkas',
      domainId: 'repair',
      title: 'Servis Kulkas 2 Pintu & Penggantian Modul PCB',
      description:
          'Penanganan kulkas atas dingin bawah tidak, sensor defrost, kipas evaporator macet, hingga modul PCB inverter.',
      providerId: 'prv-kilat-listrik',
      providerName: 'Kilat Listrik & Elektronik',
      providerCity: 'Jakarta Barat',
      minPrice: 150000,
      maxPrice: 550000,
      surveyFee: 45000,
      surveyRequirement: SurveyRequirement.required,
      durationLabel: '1 - 2.5 Jam',
      rating: 4.8,
      completedJobs: 245,
      warrantyDays: 60,
      warrantyName: 'Garansi Servis Elektronik 60 Hari',
      warrantyCoverage: 'Garansi kerja komponen dan perbaikan ulang tanpa biaya jasa.',
      warrantyExclusions: 'Kerusakan akibat tegangan listrik ekstrem tanpa stabilizer.',
      warrantyTerms: 'Suku cadang lama dikembalikan sebagai bukti transparansi.',
      sopSteps: [
        'Pengukuran resistansi sensor defrost, fuse, dan fan evaporator',
        'Pengujian tegangan output dari modul PCB utama',
        'Pembersihan saluran bunga es dan penggantian komponen disetujui',
        'Uji pendinginan kompartemen bawah selama 20 menit',
      ],
      includedItems: ['Diagnosa multimeter digital', 'Pembersihan drainase es'],
      excludedItems: ['Harga modul PCB atau kompresor kulkas baru'],
      customerRequirements: ['Kosongkan sementara rak freezer sebelum teknisi tiba'],
      supportedCities: _jabodetabekCities,
      serviceModes: [
        ServiceExecutionModes.homeService,
        ServiceExecutionModes.workshop,
      ],
      latitude: -6.1710,
      longitude: 106.7620,
      imageIconKey: 'snowflake',
    ),
    ServiceItemModel(
      id: 'srv-listrik-mcb',
      categoryId: 'cat-rep-listrik',
      subcategoryId: 'sub-mcb',
      domainId: 'repair',
      title: 'Perbaikan Korsleting Listrik, MCB Sering Turun & Instalasi',
      description:
          'Penelusuran titik korsleting, penyeimbangan beban fasa, penggantian MCB berstandar SNI, dan perbaikan stopkontak.',
      providerId: 'prv-kilat-listrik',
      providerName: 'Kilat Listrik & Elektronik',
      providerCity: 'Jakarta Barat',
      minPrice: 120000,
      maxPrice: 450000,
      surveyFee: 50000,
      surveyRequirement: SurveyRequirement.required,
      durationLabel: '1 - 2 Jam',
      rating: 4.9,
      completedJobs: 315,
      warrantyDays: 30,
      warrantyName: 'Garansi Keamanan Instalasi 30 Hari',
      warrantyCoverage: 'Pengecekan ulang jalur listrik yang sama bila MCB trip.',
      warrantyExclusions: 'Penambahan beban alat baru melebihi kapasitas daya PLN.',
      warrantyTerms: 'Mengikuti standar keselamatan K3 & PUIL resmi.',
      sopSteps: [
        'Pemutusan jalur aman & inspeksi panel box MCB dengan tang ampere',
        'Isolasi jalur penyebab korsleting dan ajukan rincian kuotasi',
        'Pengencangan terminal atau penggantian MCB standar SNI',
        'Uji beban simultan dan serah terima laporan arus aman',
      ],
      includedItems: ['Cek beban per jalur', 'Isolasi kabel standar SNI'],
      excludedItems: ['Material MCB, kabel NYM panjang, atau stopkontak baru'],
      customerRequirements: ['Pastikan akses ke panel MCB utama rumah terbuka'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.1710,
      longitude: 106.7620,
      imageIconKey: 'lightning',
      isFeatured: true,
    ),
    ServiceItemModel(
      id: 'srv-pipa-bocor',
      categoryId: 'cat-home-plumbing',
      subcategoryId: 'sub-pipa-bocor',
      domainId: 'home',
      title: 'Deteksi & Perbaikan Pipa Air Bocor / Saluran Mampet',
      description:
          'Pelacakan kebocoran pipa air bersih di dinding/lantai serta pembersihan saluran kamar mandi atau wastafel mampet.',
      providerId: 'prv-karya-pipa',
      providerName: 'Karya Pipa & Bangunan',
      providerCity: 'Jakarta Pusat',
      minPrice: 175000,
      maxPrice: 550000,
      surveyFee: 50000,
      surveyRequirement: SurveyRequirement.required,
      durationLabel: '1.5 - 3 Jam',
      rating: 4.8,
      completedJobs: 268,
      warrantyDays: 45,
      warrantyName: 'Garansi Sambungan Bebas Rembes 45 Hari',
      warrantyCoverage: 'Perbaikan ulang pada titik sambungan yang dikerjakan.',
      warrantyExclusions: 'Pengerjaan pembongkaran keramik luas di luar titik bocor.',
      warrantyTerms: 'Disertai foto bukti uji tekan air bebas rembes.',
      sopSteps: [
        'Uji tekanan pompa untuk memetakan jalur pipa yang bocor',
        'Persetujuan rincian perbaikan & material seal/pipa',
        'Penggantian sambungan atau pembersihan sumbatan dengan spiral drain',
        'Uji aliran air lancar & bebas rembesan 20 menit',
      ],
      includedItems: ['Deteksi tekanan pipa', 'Seal tape & lem PVC standar'],
      excludedItems: ['Keramik pengganti atau bobok beton struktur'],
      customerRequirements: ['Informasikan letak stopkran utama air rumah'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.1912,
      longitude: 106.8325,
      imageIconKey: 'drop',
    ),
    ServiceItemModel(
      id: 'srv-cat-interior',
      categoryId: 'cat-home-cat',
      subcategoryId: 'sub-cat-interior',
      domainId: 'home',
      title: 'Jasa Pengecatan Dinding Interior & Anti Lembab',
      description:
          'Pengecatan ulang dinding kamar/ruang tamu lengkap dengan pengerokan cat mengelupas, plamir, dan lapisan anti jamur.',
      providerId: 'prv-karya-pipa',
      providerName: 'Karya Pipa & Bangunan',
      providerCity: 'Jakarta Pusat',
      minPrice: 350000,
      maxPrice: 1500000,
      surveyFee: 35000,
      surveyRequirement: SurveyRequirement.optional,
      durationLabel: '4 - 8 Jam',
      rating: 4.7,
      completedJobs: 154,
      warrantyDays: 90,
      warrantyName: 'Garansi Pengecatan Rapi 90 Hari',
      warrantyCoverage: 'Touch-up ulang apabila cat menggelembung akibat aplikasi.',
      warrantyExclusions: 'Kebocoran atap atau rembesan pipa aktif dari luar.',
      warrantyTerms: 'Luas bidang dihitung per meter persegi saat survei.',
      sopSteps: [
        'Penutupan lantai & furnitur dengan plastik pelindung',
        'Pengerokan area lembab, pengamplasan, dan aplikasi cat dasar',
        'Pengecatan 2 lapis merata hingga warna solid',
        'Pembersihan area kerja dan inspeksi hasil akhir',
      ],
      includedItems: ['Plastik pelindung furnitur', 'Alat rol & kuas'],
      excludedItems: ['Kaleng cat warna pilihan pelanggan'],
      customerRequirements: ['Geser sementara barang pecah belah dari dinding'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.1912,
      longitude: 106.8325,
      imageIconKey: 'paintRoller',
    ),
    ServiceItemModel(
      id: 'srv-deep-clean',
      categoryId: 'cat-clean-rumah',
      subcategoryId: 'sub-deep-clean',
      domainId: 'cleaning',
      title: 'General Deep Cleaning Rumah & Apartemen',
      description:
          'Pembersihan detail seluruh ruangan termasuk kerak kamar mandi, kompor/kitchen set, kaca jendela, dan lantai.',
      providerId: 'prv-bersih-prima',
      providerName: 'Bersih Prima Sanitasi',
      providerCity: 'Tangerang Selatan',
      minPrice: 250000,
      maxPrice: 750000,
      surveyFee: 0,
      surveyRequirement: SurveyRequirement.gratis,
      durationLabel: '3 - 5 Jam',
      rating: 4.9,
      completedJobs: 512,
      warrantyDays: 14,
      warrantyName: 'Garansi Kepuasan Kebersihan',
      warrantyCoverage: 'Pembersihan ulang bagian terlewat maksimal 24 jam pasca cek.',
      warrantyExclusions: 'Noda semen membatu atau kerak permanen bertahun-tahun.',
      warrantyTerms: 'Peralatan vakum dan chemical ramah lingkungan dibawa tim.',
      sopSteps: [
        'Cek kondisi ruangan bersama pelanggan sebelum mulai',
        'Pembersihan debu tinggi, kaca, dan kitchen set',
        'Pembersihan kerak kamar mandi & sanitasi permukaan',
        'Pengepelan akhir disinfektan dan inspeksi checklist ruangan',
      ],
      includedItems: ['Tim 2-3 cleaner berseragam', 'Peralatan vakum & chemical'],
      excludedItems: ['Pembuangan puing bangunan berat'],
      customerRequirements: ['Simpan barang berharga dan perhiasan pribadi'],
      supportedCities: _jabodetabekCities,
      serviceModes: [ServiceExecutionModes.homeService],
      latitude: -6.2830,
      longitude: 106.7230,
      imageIconKey: 'broom',
      isFeatured: true,
    ),
  ];

  static List<ServiceItemModel> get all =>
      <ServiceItemModel>[..._coreItems, ...MockServicesExtra.items];

  static ServiceItemModel? findById(String id) {
    for (final service in all) {
      if (service.id == id) return service;
    }
    return null;
  }

  static List<ServiceItemModel> byDomain(String domainId) {
    return all.where((s) => s.domainId == domainId).toList(growable: false);
  }

  static List<ServiceItemModel> byCategory(
    String categoryId, {
    String? subcategoryId,
  }) {
    return all.where((s) {
      if (s.categoryId != categoryId) return false;
      if (subcategoryId != null && s.subcategoryId != subcategoryId) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  static List<ServiceItemModel> byProvider(String providerId) {
    return all
        .where((s) => s.providerId == providerId)
        .toList(growable: false);
  }

  static List<ServiceItemModel> search(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return all;
    return all.where((s) {
      return s.title.toLowerCase().contains(normalized) ||
          s.description.toLowerCase().contains(normalized) ||
          s.providerName.toLowerCase().contains(normalized) ||
          s.domainId.toLowerCase().contains(normalized);
    }).toList(growable: false);
  }
}
