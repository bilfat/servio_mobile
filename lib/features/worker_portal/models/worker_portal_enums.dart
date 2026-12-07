/// Navigation & filter tabs on Worker Dashboard (`WORK-01`).
enum WorkerDashboardTab {
  operational,
  schedule,
  performanceSop;

  String get labelId => switch (this) {
    operational => 'Operasional',
    schedule => 'Papan Jadwal',
    performanceSop => 'Performa & K3',
  };
}

/// Schedule queue sub-filter pills inside Worker Dashboard Tab 2 (`WORK-01`).
enum WorkerScheduleFilter {
  all,
  ongoing,
  today,
  future,
  completed;

  String get labelId => switch (this) {
    all => 'Semua',
    ongoing => 'Sedang Berjalan',
    today => 'Hari Ini',
    future => 'Mendatang',
    completed => 'Selesai',
  };
}

/// Six operational job buckets for `/worker/jobs` (`WORK-02`).
enum WorkerJobTab {
  incoming,
  today,
  scheduled,
  ongoing,
  completed,
  history;

  String get labelId => switch (this) {
    incoming => 'Tugas Masuk',
    today => 'Hari Ini',
    scheduled => 'Terjadwal',
    ongoing => 'Berlangsung',
    completed => 'Selesai',
    history => 'Batal & Ditolak',
  };

  String get queryCode => switch (this) {
    incoming => 'TUGAS_MASUK',
    today => 'HARI_INI',
    scheduled => 'TERJADWAL',
    ongoing => 'BERLANGSUNG',
    completed => 'SELESAI',
    history => 'RIWAYAT',
  };

  static WorkerJobTab fromQueryParam(String? raw) {
    final normalized = raw?.trim().toUpperCase() ?? '';
    return switch (normalized) {
      'TUGAS_MASUK' => incoming,
      'HARI_INI' => today,
      'TERJADWAL' => scheduled,
      'BERLANGSUNG' => ongoing,
      'SELESAI' => completed,
      'RIWAYAT' => history,
      _ => incoming,
    };
  }
}

/// Lifecycle state for Rp 0 Warranty Rework assignments (`WORK-02`).
enum WorkerReworkStatus {
  assigned,
  accepted,
  otw,
  inProgress,
  done;

  String get code => switch (this) {
    assigned => 'ASSIGNED',
    accepted => 'ACCEPTED',
    otw => 'OTW',
    inProgress => 'IN_PROGRESS',
    done => 'DONE',
  };

  String get labelId => switch (this) {
    assigned => 'Menunggu Terima',
    accepted => 'Diterima',
    otw => 'Menuju Lokasi',
    inProgress => 'Sedang Dikerjakan',
    done => 'Selesai',
  };
}

/// Filter categories for Worker Notifications (`WORK-06`).
enum WorkerNotificationCategory {
  assignment,
  approvalPayment,
  warrantyRework;

  String get labelId => switch (this) {
    assignment => 'Penugasan Baru',
    approvalPayment => 'Persetujuan & Bayar',
    warrantyRework => 'Perbaikan Garansi',
  };
}

/// Interactive tabs on Worker SOP Guide (`/worker/guide`, `WORK-05`).
enum WorkerGuideTab {
  steps,
  roleLock,
  costMaterial,
  postService;

  String get labelId => switch (this) {
    steps => '8 Langkah SOP',
    roleLock => 'Batasan Wewenang',
    costMaterial => 'Biaya & Sparepart',
    postService => 'Garansi & Uang Aman',
  };
}

/// Usage outcome of technician material items in `/worker/jobs/:id/materials`.
enum WorkerMaterialStatus {
  used,
  returnedToShop;

  String get code => switch (this) {
    used => 'USED',
    returnedToShop => 'RETURNED_TO_SHOP',
  };

  String get labelId => switch (this) {
    used => 'Terpasang di Unit',
    returnedToShop => 'Retur ke Bengkel',
  };
}

/// Seven sparepart station tabs inside `/worker/jobs/:id/materials`.
enum WorkerSparepartStationTab {
  overview,
  providerPrepared,
  partnerSearch,
  recommendation,
  shipment,
  usageRecord,
  fallback;

  String get labelId => switch (this) {
    overview => 'Ringkasan',
    providerPrepared => 'Siapan Bengkel',
    partnerSearch => 'Cari Toko Mitra',
    recommendation => 'Rekomendasi',
    shipment => 'Pengiriman',
    usageRecord => 'Catatan Terpasang',
    fallback => 'Opsi Alternatif',
  };
}

