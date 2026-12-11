import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';

/// Complete static content for `/worker/guide` (4-tab SOP Pocket Book, `WORK-05`).
class MockWorkerSopGuide {
  const MockWorkerSopGuide._();

  static const List<String> flowNodes = [
    'Booking Pelanggan',
    'Terima Provider',
    'Service Order',
    'Penugasan',
    '8 Langkah Eksekusi',
    'Kirim Bukti',
    'Konfirmasi',
    'Escrow & Garansi',
  ];

  static const List<({String title, String subtitle})>
  priceAdjustmentFlowSteps = [
    (title: '1. Temuan Lapangan', subtitle: 'Teknisi periksa unit & foto'),
    (title: '2. Rincian Biaya', subtitle: 'Input jasa & sparepart transparan'),
    (
      title: '3. Otoritas Pelanggan',
      subtitle: 'Persetujuan tatap muka / remote via aplikasi',
    ),
    (title: '4. Lanjut Pengerjaan', subtitle: 'Eksekusi aman setelah disetujui'),
  ];

  static const List<({String title, String detail})> presenceModes = [
    (
      title: 'Mode Pelanggan Hadir di Lokasi (In-Person)',
      detail:
          'Tunjukkan rincian diagnosis & estimasi langsung pada layar aplikasi. Pelanggan memeriksa lalu Anda mencatat persetujuan tatap muka.',
    ),
    (
      title: 'Mode Pelanggan Tidak Hadir (Remote)',
      detail:
          'Sistem mengirimkan notifikasi persetujuan remote ke HP Pelanggan. Teknisi wajib menunggu status berubah menjadi Disetujui sebelum eksekusi.',
    ),
  ];

  static const String serviceBlockingRuleTitle =
      'Aturan Penahanan Servis (Service Blocking Rule)';
  static const String serviceBlockingRuleBody =
      'Jika suku cadang bersifat WAJIB (Mandatory) dan belum tersedia atau belum disetujui pelanggan, pengerjaan servis WAJIB DITAHAN (MANDATORY_PART_BLOCKED). Teknisi dilarang keras memaksakan pengerjaan setengah jadi atau menandai servis selesai!';

  static const List<({String title, String detail})> operationalFieldRules = [
    (
      title: 'Absensi Check-In Shift (Wajib GPS)',
      detail:
          'Teknisi wajib melakukan Check-In Shift harian di Dashboard dengan GPS aktif agar status ketepatan waktu (Tepat Waktu / Terlambat) dan lokasi tercatat untuk Provider. Bersifat non-blocking sehingga order darurat tetap dapat diproses.',
    ),
    (
      title: 'Lapor Keterlambatan Perjalanan',
      detail:
          'Jika order berstatus Diterima atau OTW mengalami kendala di jalan, segera kirim Lapor Keterlambatan (pilih alasan + durasi 5–240 menit) agar ETA terbaru dan notifikasi terkirim otomatis ke Pelanggan dan Provider.',
    ),
  ];

  static const List<WorkerSopStepModel> sopSteps = [
    WorkerSopStepModel(
      stepNumber: 1,
      stageCode: 'ASSIGNED',
      title: 'Lihat & Terima Tugas Baru',
      purpose:
          'Mengecek kesiapan jadwal, lokasi, dan kecocokan alat sebelum merespons SLA 30 menit.',
      requiredContext:
          'Tugas baru berstatus Menunggu Respons Teknisi memiliki batas waktu SLA 30 menit.',
      realExample:
          'Order #SRV-2026-201 masuk untuk Cuci & Cek Freon AC di Kemang Timur pukul 14:00 WIB.',
      absoluteRule:
          'Jangan klik Terima jika tidak memiliki peralatan sesuai jenis unit atau sedang bentrok jadwal.',
      actions: [
        'Tinjau keluhan dan foto awal pelanggan',
        'Konfirmasi dengan tombol Terima Tugas',
      ],
      prohibitions: ['Membiarkan penugasan kedaluwarsa tanpa menolak resmi'],
      dashboardActionLabel: 'TERIMA PENUGASAN SEKARANG',
      nextStepHint: 'Tugas masuk ke daftar Hari Ini / Terjadwal.',
      aftermath:
          'Pekerjaan terkunci di antrean teknisi dan pelanggan mendapat notifikasi konfirmasi teknisi.',
      expertTip:
          'Selalu cek apakah unit Inverter butuh manifold R32/R410A sebelum mengonfirmasi.',
      exampleContext: <String, String>{
        'Order ID': '#SRV-2026-201',
        'Layanan': 'Cuci & Cek Freon AC Split Inverter',
        'Kategori': 'Repair & Technical > AC & Cooling',
        'Pelanggan': 'Ibu Rina Kartika',
        'Lokasi': 'Kemang Timur, Jakarta Selatan',
        'Jadwal': 'Hari Ini · 14:00 WIB (Home Visit)',
      },
    ),
    WorkerSopStepModel(
      stepNumber: 2,
      stageCode: 'PREPARATION',
      title: 'Check-In Shift (Wajib GPS) & Siapkan Alat',
      purpose:
          'Mencatat kehadiran tepat waktu dengan GPS aktif dan memastikan perlengkapan kerja siap sebelum berangkat.',
      requiredContext:
          'Absensi Check-In Shift wajib mengaktifkan izin GPS agar lokasi kehadiran tercatat akurat oleh sistem.',
      realExample:
          'Melakukan Check-In Shift pukul 08:15 WIB dengan GPS aktif serta memastikan multimeter dan terpal penampung air AC terbawa.',
      absoluteRule:
          'Wajib lakukan Absensi Check-In Shift (Wajib GPS) dan aktifkan pelacakan GPS sebelum mulai OTW.',
      actions: [
        'Tekan Check-In Shift (Wajib GPS) di Dashboard Operasional',
        'Sapa pelanggan singkat via Chat Servio',
      ],
      prohibitions: [
        'Berangkat tanpa perlengkapan keselamatan kerja atau alat ukur kelistrikan',
      ],
      dashboardActionLabel: 'Check-In Shift',
      nextStepHint:
          'Tekan Mulai Perjalanan (OTW) ketika sudah bergerak ke lokasi.',
      aftermath:
          'Absensi kehadiran dan kesiapan operasional tercatat aktif sebelum sesi keberangkatan.',
      expertTip:
          'Bawa kain lap mikrofiber cadangan untuk melindungi dinding pelanggan.',
    ),
    WorkerSopStepModel(
      stepNumber: 3,
      stageCode: 'DISPATCHED',
      title: 'Berangkat ke Lokasi (OTW)',
      purpose:
          'Mengaktifkan live tracking agar pelanggan dapat memantau estimasi kedatangan.',
      requiredContext:
          'Hanya tugas berjadwal hari ini atau darurat yang boleh dimulai perjalanannya.',
      realExample:
          'Status berubah ke Teknisi OTW saat meninggalkan bengkel menuju Kemang Timur.',
      absoluteRule:
          'Dilarang menekan Mulai Perjalanan jika masih mengerjakan order lain.',
      actions: [
        'Tekan Mulai Perjalanan (OTW)',
        'Pantau rute alamat melalui detail tugas',
        'Kirim Lapor Keterlambatan Perjalanan jika terjadi kendala di jalan',
      ],
      prohibitions: ['Meminta uang bensin tambahan di luar aplikasi'],
      dashboardActionLabel: 'MULAI PERJALANAN (OTW)',
      nextStepHint:
          'Tekan Saya Sudah Tiba saat di depan alamat pelanggan.',
      aftermath:
          'Radar ETA pelanggan menampilkan posisi teknisi dalam perjalanan secara transparan.',
      expertTip:
          'Jika terjebak macet atau hujan deras, segera gunakan Lapor Keterlambatan Perjalanan (alasan + durasi menit) agar pelanggan & Provider menerima ETA terbaru.',
    ),
    WorkerSopStepModel(
      stepNumber: 4,
      stageCode: 'ARRIVED',
      title: 'Tiba di Lokasi & Verifikasi Unit',
      purpose:
          'Mencatat kedatangan akurat dan mengamankan foto kondisi awal sebelum membongkar.',
      requiredContext:
          'Check-in kedatangan mengunci status hadir di hadapan pelanggan dan Provider.',
      realExample:
          'Teknisi memfoto unit AC menyala dan kode error timer berkedip sebelum servis.',
      absoluteRule:
          'Foto kondisi BEFORE wajib diambil sebelum pembongkaran dimulai.',
      actions: [
        'Tekan Saya Sudah Tiba di Lokasi',
        'Ambil minimal 1 foto BEFORE unit',
      ],
      prohibitions: [
        'Membongkar unit sebelum verifikasi keluhan dengan pelanggan',
      ],
      dashboardActionLabel: 'SAYA SUDAH TIBA DI LOKASI',
      nextStepHint: 'Lanjutkan ke pemeriksaan dan pengisian Form Diagnosis.',
      aftermath:
          'Timestamp tiba terkunci dan akses form diagnosis resmi terbuka.',
      expertTip:
          'Tunjukkan kartu identitas aplikasi Servio saat menyapa pelanggan.',
    ),
    WorkerSopStepModel(
      stepNumber: 5,
      stageCode: 'DIAGNOSING',
      title: 'Diagnosis & Susun Rincian Biaya',
      purpose:
          'Menjelaskan akar masalah secara transparan serta merinci jasa & suku cadang.',
      requiredContext:
          'Biaya survei yang sudah dibayar pelanggan otomatis menjadi potongan total perbaikan.',
      realExample:
          'Menemukan kapasitor outdoor lemah + top-up R32 dengan rincian item per baris.',
      absoluteRule:
          'Sumber suku cadang Milik Pelanggan wajib terkunci Rp 0 tanpa markup.',
      actions: [
        'Isi temuan, akar masalah & foto kerusakan',
        'Susun item pekerjaan dan sparepart',
      ],
      prohibitions: [
        'Menagih biaya tunai langsung tanpa masuk rincian sistem',
      ],
      dashboardActionLabel: 'Buka Form Diagnosis & Harga',
      nextStepHint:
          'Pilih persetujuan tatap muka (IN_PERSON) atau kirim ke HP pelanggan (REMOTE).',
      aftermath:
          'Rincian biaya resmi terhubung ke invoice dan persetujuan pelanggan.',
      expertTip:
          'Jelaskan pilihan part Toko Servio vs Bengkel secara netral.',
      specialSopRules: [
        'ALUR SUKU CADANG: Kebutuhan part dicatat -> Pilih sumber resmi -> Pelanggan setuju -> Kirim/pasang -> Catat barcode.',
        'SERVICE BLOCKING RULE: Jika part WAJIB belum tersedia/disetujui, status WAJIB DITAHAN (MANDATORY_PART_BLOCKED).',
      ],
      exampleContext: <String, String>{
        'Order ID': '#SRV-2026-205',
        'Layanan': 'Perbaikan AC Outdoor Mati Total',
        'Kategori': 'Repair & Technical > AC Split',
        'Pelanggan': 'Bpk. Hendra Kusuma',
        'Lokasi': 'Cipete Selatan, Jakarta Selatan',
        'Jadwal': 'Mode Hadir Di Lokasi (In-Person)',
      },
    ),
    WorkerSopStepModel(
      stepNumber: 6,
      stageCode: 'PRICE_APPROVAL',
      title: 'Konfirmasi Persetujuan & Material',
      purpose:
          'Memastikan pelanggan menyetujui estimasi biaya sebelum pengerjaan fisik dijalankan.',
      requiredContext:
          'Customer adalah pemegang otoritas persetujuan eksklusif.',
      realExample:
          'Pelanggan setuju di lokasi dan teknisi mencentang pernyataan persetujuan lisan.',
      absoluteRule:
          'Dilarang memulai penggantian part sebelum harga disetujui dan tagihan aman.',
      actions: [
        'Catat persetujuan lisan atau tunggu approval HP',
        'Catat barcode material terpasang',
      ],
      prohibitions: [
        'Memaksa pelanggan menyetujui komponen yang tidak relevan',
      ],
      dashboardActionLabel: 'Catat Persetujuan di Lokasi',
      nextStepHint:
          'Masuk tahap pengerjaan fisik setelah status PRICE_APPROVED.',
      aftermath:
          'Otoritas biaya terkunci sah sehingga sengketa perubahan harga dapat dicegah.',
      expertTip:
          'Perlihatkan komponen lama kepada pelanggan sebelum dan sesudah diganti.',
    ),
    WorkerSopStepModel(
      stepNumber: 7,
      stageCode: 'EXECUTING',
      title: 'Kerjakan Layanan Sesuai Standar',
      purpose:
          'Menjalankan perbaikan dengan presisi sesuai langkah teknis dan keamanan K3.',
      requiredContext:
          'Segala perubahan kondisi di tengah pengerjaan harus dikoordinasikan ulang.',
      realExample:
          'Flaring pipa ulang, vakum 15 menit, pengisian R32, lalu uji kebocoran busa.',
      absoluteRule:
          'Semua material bekas atau batal pakai wajib dikembalikan ke bengkel (RETURNED_TO_SHOP).',
      actions: [
        'Lakukan perbaikan sesuai item disetujui',
        'Catat penggunaan & pengembalian material',
      ],
      prohibitions: ['Menggunakan part bekas tanpa izin eksplisit tertulis'],
      dashboardActionLabel: 'Mulai Pengerjaan Fisik',
      nextStepHint: 'Lanjutkan uji ukur dan unggah bukti selesai.',
      aftermath:
          'Log material baru & serial komponen lama terekam untuk jaminan garansi.',
      expertTip:
          'Gunakan pompa vakum minimal 15 menit agar pendinginan optimal.',
    ),
    WorkerSopStepModel(
      stepNumber: 8,
      stageCode: 'PROOF_SUBMITTED',
      title: 'Uji Hasil, Bukti & Tutup Kunjungan',
      purpose:
          'Membuktikan hasil kerja dengan angka pengukuran riil dan menutup kunjungan setelah lunas.',
      requiredContext:
          'Wajib minimal 1 foto BEFORE, 1 foto AFTER, ringkasan kerja, dan hasil uji.',
      realExample:
          'Suhu hembusan turun ke 13.4°C, tekanan 145 PSI, foto AFTER bersih, pelanggan lunas QRIS.',
      absoluteRule:
          'Kunjungan hanya ditutup setelah pembayaran lunas atau kendala dilaporkan resmi.',
      actions: [
        'Unggah foto BEFORE/AFTER & catatan uji',
        'Akhiri kunjungan saat pelunasan berstatus PAID',
      ],
      prohibitions: [
        'Meninggalkan lokasi dengan status menggantung tanpa laporan',
      ],
      dashboardActionLabel: 'Akhiri Kunjungan',
      nextStepHint:
          'Masuk SLA 72 jam konfirmasi pelanggan lalu Escrow & Garansi aktif.',
      aftermath:
          'Alur berpindah ke konfirmasi pelanggan, pencairan Escrow, dan sertifikat garansi resmi.',
      expertTip:
          'Minta pelanggan mengecek langsung dinginnya udara atau tekanan air sebelum berpamitan.',
    ),
  ];

  static const List<String> workerRights = [
    'Menerima atau menolak penugasan sebelum berangkat berdasarkan kecocokan keahlian & jadwal.',
    'Melihat keluhan lengkap, foto awal, alamat, dan kontak pelanggan untuk koordinasi kerja.',
    'Mengaktifkan/menonaktifkan status kesiapan harian (Siap Bertugas vs Istirahat).',
    'Memulai perjalanan (OTW) dan check-in tiba di lokasi secara sah melalui aplikasi.',
    'Menyusun temuan diagnosis, foto kerusakan, rincian jasa, serta kebutuhan sparepart.',
    'Mencatat persetujuan lisan pelanggan tatap muka (IN_PERSON) saat di lokasi.',
    'Memperbarui status material terpasang atau retur sisa part kembali ke bengkel.',
    'Mengunggah foto Before–After serta pembacaan alat ukur sebagai bukti penyelesaian resmi.',
    'Melaporkan kendala pembayaran atau pelanggan tidak di tempat secara aman via form resmi.',
    'Memperoleh perlindungan hukum kerja SOP atas persetujuan harga & bukti foto terdokumentasi.',
  ];

  static const List<String> workerProhibitions = [
    'Dilarang mengubah total tagihan atau melakukan perbaikan besar tanpa persetujuan Customer.',
    'Dilarang mengalihkan transaksi resmi Servio menjadi pembayaran tunai pribadi di luar sistem.',
    'Dilarang menaikkan harga sparepart milik pribadi pelanggan (wajib Rp 0).',
    'Dilarang memulai perjalanan OTW untuk jadwal hari mendatang sebelum hari-H.',
    'Dilarang menyentuh atau mengambil dana Escrow secara sepihak sebelum konfirmasi.',
    'Dilarang memaksa pelanggan membeli komponen opsional di bawah ancaman blokir garansi.',
    'Dilarang menutup kunjungan sebelum bukti Before & After minimal 2 foto diunggah lengkap.',
    'Dilarang membawa pulang atau memperjualbelikan sparepart milik pelanggan tanpa izin.',
    'Dilarang mematikan pelacakan GPS secara sengaja di tengah sesi kunjungan aktif.',
    'Dilarang membagikan data pribadi atau nomor kontak pelanggan kepada pihak ketiga.',
  ];

  static const List<({String title, String summary})> sparepartSources = [
    (
      title: 'Dari Bengkel Mitra (Provider)',
      summary:
          'Stok resmi bengkel naungan teknisi dengan garansi pemasangan terintegrasi.',
    ),
    (
      title: 'Toko Mitra SERVIO (05A)',
      summary:
          'Suku cadang original dari merchant resmi Servio, harga transparan & bergaransi.',
    ),
    (
      title: 'Milik Pelanggan Sendiri (Rp 0)',
      summary:
          'Pelanggan menyediakan part sendiri; harga material di invoice otomatis terkunci Rp 0.',
    ),
  ];

  static const List<({String title, String detail})> postServiceCards = [
    (
      title: 'Konfirmasi Pelanggan (SLA 72 Jam)',
      detail:
          'Pelanggan memiliki waktu 72 jam untuk meninjau hasil Before–After sebelum auto-confirm.',
    ),
    (
      title: 'Escrow & Pelepasan Dana',
      detail:
          'Dana pelunasan diamankan di Escrow Servio dan diteruskan otomatis setelah konfirmasi selesai.',
    ),
    (
      title: 'Sertifikat Garansi 30–90 Hari',
      detail:
          'Pelanggan menerima garansi layanan digital; keluhan kambuh diproses via Garansi Rework Rp 0.',
    ),
    (
      title: 'Mediasi & Sengketa Adil',
      detail:
          'Jika terjadi komplain, bukti diagnosis, foto Before–After, dan catatan alat ukur menjadi rujukan utama.',
    ),
  ];
}
