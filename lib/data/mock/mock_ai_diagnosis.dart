import 'package:servio_mobile/features/ai_diagnosis/models/ai_diagnosis_models.dart';

/// Deterministic Smart Discovery AI diagnosis rules & symptom matcher (`CUST-10`).
class MockAiDiagnosis {
  const MockAiDiagnosis._();

  static const int maxAttachmentsPerTurn = 8;

  static const List<String> quickSymptomChips = [
    'AC tidak dingin & menetes air',
    'MCB listrik sering turun saat nyalakan alat',
    'Kulkas 2 pintu atas dingin bawah tidak',
    'Ban mobil kempes atau bocor halus',
  ];

  /// Analyzes a free-text customer symptom and optional media attachments into
  /// a structured diagnosis referencing real [MockServices] and [MockProducts] IDs.
  static AiStructuredDiagnosis analyzeSymptom(
    String query, {
    List<AiAttachmentItem> attachments = const [],
  }) {
    final normalized = query.trim().toLowerCase();
    final attachmentPrefix = attachments.isEmpty
        ? ''
        : 'Berdasarkan keluhan serta ${attachments.length} lampiran visual yang Anda kirim, ';

    if (_matchesAny(normalized, ['mcb', 'listrik', 'korslet', 'jeglek', 'hangus', 'stopkontak'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Instalasi Listrik & Panel MCB',
        urgency: AiDiagnosisUrgency.high,
        summary:
            '${attachmentPrefix}terindikasi beban berlebih pada salah satu jalur grup atau potensi kebocoran arus (ground fault) pada MCB utama.',
        causes: const [
          'Daya peralatan melebihi kapasitas ampere MCB jalur aktif',
          'Isolasi kabel melemah atau terminal stopkontak longgar',
          'Komponen MCB sudah aus sehingga sensitivitas trip tidak stabil',
        ],
        solutions: const [
          'Matikan peralatan berdaya besar secara bertahap untuk identifikasi jalur',
          'Periksa fisik stopkontak apakah ada tanda menghitam atau bau hangus',
          'Jadwalkan pengecekan jalur & penggantian MCB berstandar SNI',
        ],
        safetyWarning:
            'Peringatan K3: Jangan menyentuh panel MCB dengan tangan basah dan segera matikan saklar utama jika tercium bau kabel terbakar.',
        clarifyingQuestion:
            'Apakah MCB turun tepat saat menyalakan satu alat tertentu (mis. pompa/AC)?',
        quickReplies: const [
          'Ya, turun saat AC dinyalakan',
          'Turun acak meski alat dimatikan',
          'Ada bau hangus di stopkontak',
        ],
        recommendedServiceIds: const ['srv-listrik-mcb'],
        recommendedProductIds: const ['prd-mcb-schneider'],
        estimatedPriceLabel: 'Rp 120.000 - Rp 450.000',
      );
    }

    if (_matchesAny(normalized, ['kulkas', 'freezer', 'pcb', 'bawah tidak dingin', 'es'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Kulkas 2 Pintu / Inverter',
        urgency: AiDiagnosisUrgency.medium,
        summary:
            '${attachmentPrefix}sirkulasi udara dingin dari ruang freezer ke kompartemen bawah kemungkinan terhambat bunga es atau sensor defrost.',
        causes: const [
          'Penumpukan bunga es menutup saluran damper ke ruang bawah',
          'Thermistor / bimetal defrost atau fan evaporator lemah',
          'Gangguan sinyal kontrol pada modul PCB kulkas',
        ],
        solutions: const [
          'Lakukan pengecekan sistem defrost dan saluran drainase belakang',
          'Ukur resistansi thermistor dan periksa putaran kipas evaporator',
          'Ganti modul PCB apabila tegangan ke kompresor tidak stabil',
        ],
        clarifyingQuestion:
            'Apakah suara kipas di dalam freezer masih terdengar berputar saat pintu ditutup?',
        quickReplies: const [
          'Kipas tidak terdengar berputar',
          'Banyak bunga es di bagian freezer',
          'Kompresor terasa sangat panas',
        ],
        recommendedServiceIds: const ['srv-kulkas-pcb'],
        recommendedProductIds: const ['prd-pcb-kulkas'],
        estimatedPriceLabel: 'Rp 150.000 - Rp 550.000',
      );
    }

    if (_matchesAny(normalized, ['pipa', 'bocor', 'rembes', 'mampet', 'air', 'toren', 'kran'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Plumbing & Saluran Air Bersih',
        urgency: AiDiagnosisUrgency.high,
        summary:
            '${attachmentPrefix}terdapat indikasi kebocoran sambungan pipa bertekanan atau sumbatan kotoran pada jalur pembuangan.',
        causes: const [
          'Karet seal / sambungan drat pipa sudah getas',
          'Retak halus pada pipa PVC akibat tekanan pompa pendorong',
          'Endapan lemak atau kerak menyumbat jalur drainase',
        ],
        solutions: const [
          'Lakukan uji tekan pipa untuk menemukan titik bocor tanpa bobok luas',
          'Ganti seal, kran, atau sambungan pipa bertekanan sesuai standar',
          'Kuras toren berkala bila air juga keruh atau berlumut',
        ],
        safetyWarning:
            'Peringatan K3: Tutup stopkran utama dan matikan pompa air listrik sementara jika rembesan dekat dengan stopkontak.',
        clarifyingQuestion:
            'Apakah rembesan muncul terus-menerus atau hanya saat pompa air menyala?',
        quickReplies: const [
          'Rembes terus meski pompa mati',
          'Bocor hanya saat pompa hidup',
          'Air juga keluar keruh dari kran',
        ],
        recommendedServiceIds: const ['srv-pipa-bocor', 'srv-kuras-toren'],
        recommendedProductIds: const ['prd-seal-pipa'],
        estimatedPriceLabel: 'Rp 175.000 - Rp 550.000',
      );
    }

    if (_matchesAny(normalized, ['ban', 'mobil', 'kempes', 'oli', 'mesin', 'tune up', 'aki'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Otomotif & Kendaraan Pribadi',
        urgency: AiDiagnosisUrgency.medium,
        summary:
            '${attachmentPrefix}keluhan mengarah pada penurunan tekanan ban/pentil bocor halus atau kebutuhan servis berkala mesin & pelumasan.',
        causes: const [
          'Paku halus atau karet pentil ban mulai retak',
          'Kualitas oli menurun sehingga tarikan mesin terasa berat',
          'Busi dan filter udara kotor menghambat pembakaran',
        ],
        solutions: const [
          'Inspeksi permukaan ban & pentil serta tambal metode aman',
          'Lakukan tune up berkala, pembersihan ruang bakar, dan ganti oli',
          'Siapkan pompa ban digital di bagasi untuk kondisi darurat',
        ],
        clarifyingQuestion:
            'Apakah mobil masih bisa dikendarai dengan aman atau butuh mekanik datang ke lokasi?',
        quickReplies: const [
          'Butuh mekanik ke lokasi saya',
          'Bisa sekalian tune up & ganti oli',
          'Hanya cek tekanan ban & aki',
        ],
        recommendedServiceIds: const [
          'srv-tuneup-mobil',
          'srv-tambal-ban-darurat',
        ],
        recommendedProductIds: const ['prd-oli-mesin', 'prd-pompa-ban'],
        estimatedPriceLabel: 'Rp 95.000 - Rp 950.000',
      );
    }

    if (_matchesAny(normalized, ['rayap', 'hama', 'kecoa', 'tikus', 'sofa', 'kasur', 'tungau', 'debu', 'bersih'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Sanitasi Hunian & Pengendalian Hama',
        urgency: AiDiagnosisUrgency.routine,
        summary:
            '${attachmentPrefix}kondisi hunian memerlukan penanganan sanitasi mendalam untuk memutus siklus tungau, debu alergen, atau koloni rayap kayu.',
        causes: const [
          'Kelembaban ruangan tinggi memicu rayap dan tungau furnitur',
          'Penumpukan debu mikro di serat kain sofa dan kasur',
          'Jalur masuk hama melalui celah kusen atau saluran lembab',
        ],
        solutions: const [
          'Lakukan vakum ekstraksi basah/kering pada sofa dan kasur',
          'Terapkan injeksi atau umpan anti rayap ramah keluarga pada titik rawan',
          'Jadwalkan deep cleaning menyeluruh secara berkala',
        ],
        clarifyingQuestion:
            'Area mana yang paling terdampak saat ini (furnitur kamar atau struktur kayu)?',
        quickReplies: const [
          'Banyak serbuk kayu / rayap di lemari',
          'Sofa & kasur terasa gatal / bau',
          'Butuh deep cleaning seluruh rumah',
        ],
        recommendedServiceIds: const [
          'srv-pest-rayap',
          'srv-cuci-sofa',
          'srv-deep-clean',
        ],
        recommendedProductIds: const ['prd-filter-ac'],
        estimatedPriceLabel: 'Rp 120.000 - Rp 1.200.000',
      );
    }

    if (_matchesAny(normalized, ['ac', 'freon', 'netes', 'dingin', 'kompresor'])) {
      return AiStructuredDiagnosis(
        deviceCategory: 'Pendingin Ruangan (AC Split / Inverter)',
        urgency: AiDiagnosisUrgency.medium,
        summary:
            '${attachmentPrefix}penurunan dingin disertai tetesan air umumnya disebabkan evaporator kotor berat atau saluran drainase tersumbat lendir.',
        causes: const [
          'Filter & kisi evaporator tertutup debu sehingga aliran udara terhambat',
          'Selang pembuangan air mampet sehingga air meluap di unit indoor',
          'Tekanan refrigeran R32/R410A berkurang akibat sambungan flare kendor',
        ],
        solutions: const [
          'Cuci menyeluruh unit indoor-outdoor dan tembak saluran pembuangan',
          'Cek kebocoran sambungan pipa sebelum melakukan isi ulang freon R32',
          'Ganti filter AC jika saringan sudah berjamur atau sobek',
        ],
        clarifyingQuestion:
            'Sudah berapa lama AC terakhir kali dicuci rutin dan apakah lampu timer berkedip?',
        quickReplies: const [
          'Sudah lebih dari 4 bulan belum cuci',
          'Ada bunga es di pipa tembaga',
          'Unit outdoor tidak berputar',
        ],
        recommendedServiceIds: const ['srv-perbaikan-ac', 'srv-cuci-ac'],
        recommendedProductIds: const ['prd-freon-r32', 'prd-filter-ac'],
        estimatedPriceLabel: 'Rp 85.000 - Rp 650.000',
      );
    }

    return AiStructuredDiagnosis(
      deviceCategory: 'Perangkat & Utilitas Rumah Tangga',
      urgency: AiDiagnosisUrgency.routine,
      summary:
          '${attachmentPrefix}kami siap membantu mencocokkan teknisi terverifikasi sesuai gejala perangkat atau kebutuhan perawatan Anda.',
      causes: const [
        'Kurangnya perawatan berkala atau penumpukan kotoran pada komponen',
        'Keausan suku cadang setelah pemakaian jangka panjang',
      ],
      solutions: const [
        'Jelaskan gejala spesifik (bunyi, suhu, kebocoran, atau error panel)',
        'Lampirkan foto bagian yang bermasalah untuk diagnosa lebih presisi',
        'Jadwalkan kunjungan survei teknisi dengan perlindungan Escrow S-Pay',
      ],
      clarifyingQuestion:
          'Perangkat atau area rumah mana yang sedang bermasalah saat ini?',
      quickReplies: quickSymptomChips,
      recommendedServiceIds: const ['srv-cuci-ac', 'srv-deep-clean'],
      recommendedProductIds: const ['prd-filter-ac'],
      estimatedPriceLabel: 'Rp 85.000 - Rp 450.000',
    );
  }

  static bool _matchesAny(String text, List<String> keywords) {
    for (final keyword in keywords) {
      if (text.contains(keyword)) return true;
    }
    return false;
  }
}
