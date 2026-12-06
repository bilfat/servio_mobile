/// Domain category for warranty certificates and after-sales claims (`CUST-24`).
enum AfterSalesCategory {
  service,
  product;

  String get labelId => switch (this) {
    service => 'Jasa Servis',
    product => 'Produk & Barang',
  };
}

/// Resolution choice requested by customer in `WarrantyClaimModal` (`CUST-24`).
enum ClaimSolutionType {
  replacement,
  rework,
  refund;

  String get code => switch (this) {
    replacement => 'REPLACEMENT',
    rework => 'REWORK',
    refund => 'REFUND',
  };

  String get labelId => switch (this) {
    replacement => 'Tukar Unit Baru',
    rework => 'Perbaikan Ulang (Rework)',
    refund => 'Refund ke S-Pay',
  };
}

/// Canonical after-sales case lifecycle (`CUST-24`).
enum AfterSalesMainStatus {
  submitted,
  underReview,
  awaitingCustomerInfo,
  awaitingCustomerConsent,
  awaitingReturn,
  inResolution,
  completed,
  rejected,
  cancelled;

  String get labelId => switch (this) {
    submitted => 'Diajukan',
    underReview => 'Ditinjau Mitra',
    awaitingCustomerInfo => 'Butuh Bukti Tambahan',
    awaitingCustomerConsent => 'Butuh Persetujuan Solusi',
    awaitingReturn => 'Menunggu Kirim Retur',
    inResolution => 'Dalam Penanganan',
    completed => 'Selesai',
    rejected => 'Ditolak',
    cancelled => 'Dibatalkan',
  };

  bool get needsCustomerAction =>
      this == awaitingCustomerInfo ||
      this == awaitingCustomerConsent ||
      this == awaitingReturn;

  bool get isTerminal =>
      this == completed || this == rejected || this == cancelled;
}

/// History subfilter on `WarrantiesHubScreen` Tab 3 (`CUST-24`).
enum WarrantyHistoryFilter {
  all,
  claimed,
  expired;

  String get labelId => switch (this) {
    all => 'Semua',
    claimed => 'Selesai Diklaim',
    expired => 'Kedaluwarsa Alami',
  };
}

/// Return eligibility reasons (`CUST-25`).
enum ReturnReasonCode {
  defective,
  damaged,
  wrongItem,
  wrongVariant,
  missingItem,
  notAsDescribed,
  customerChangedMind,
  other;

  String get labelId => switch (this) {
    defective => 'Produk Cacat / Tidak Berfungsi',
    damaged => 'Rusak Saat Pengiriman',
    wrongItem => 'Barang Salah Kirim',
    wrongVariant => 'Varian / Ukuran Tidak Sesuai',
    missingItem => 'Item / Kelengkapan Kurang',
    notAsDescribed => 'Tidak Sesuai Deskripsi',
    customerChangedMind => 'Berubah Pikiran',
    other => 'Alasan Lainnya',
  };
}

/// Claimed physical condition during return eligibility check (`CUST-25`).
enum ReturnConditionClaim {
  defectiveManufacture,
  damagedTransit,
  unopenedSealed,
  openedUnused,
  used;

  String get labelId => switch (this) {
    defectiveManufacture => 'Cacat Pabrik',
    damagedTransit => 'Rusak di Ekspedisi',
    unopenedSealed => 'Tersegel & Belum Dibuka',
    openedUnused => 'Dibuka tapi Belum Dipakai',
    used => 'Sudah Digunakan',
  };
}

/// Eligibility assessment outcome (`CUST-25`).
enum ReturnEligibilityVerdict {
  eligible,
  partiallyEligible,
  notEligible,
  requiresReview,
  returnWindowExpired;

  String get labelId => switch (this) {
    eligible => 'ELIGIBLE — Memenuhi Syarat Retur',
    partiallyEligible => 'PARTIALLY ELIGIBLE — Retur Sebagian',
    notEligible => 'NOT ELIGIBLE — Tidak Memenuhi Syarat',
    requiresReview => 'REQUIRES REVIEW — Perlu Tinjauan Manual',
    returnWindowExpired => 'RETURN WINDOW EXPIRED — Lewat Batas Hari',
  };
}

/// Physical return tracking states (`/returns/:returnId`, `CUST-25`).
enum ReturnShipmentStatus {
  requested,
  approved,
  waitingReturn,
  returnShipped,
  itemReceived,
  inspection,
  resolved,
  rejected;

  String get labelId => switch (this) {
    requested => 'Diajukan',
    approved => 'Disetujui Retur',
    waitingReturn => 'Menunggu Kirim Balik',
    returnShipped => 'Dalam Pengiriman Balik',
    itemReceived => 'Diterima Gudang QC',
    inspection => 'Inspeksi Kualitas (QC)',
    resolved => 'Refund / Pengganti Selesai',
    rejected => 'Retur Ditolak QC',
  };
}

/// Dispute mediation status (`/complaints/:caseId`, `CUST-26`).
enum DisputeCaseStatus {
  open,
  inMediation,
  investigating,
  underAppeal,
  resolvedRework,
  resolvedRefund,
  resolved,
  rejected;

  String get labelId => switch (this) {
    open => 'Komplain Dibuka',
    inMediation => 'Dalam Mediasi CS',
    investigating => 'Investigasi Bukti',
    underAppeal => 'Dalam Banding Supervisor (2x24 jam)',
    resolvedRework => 'Disetujui Perbaikan Ulang',
    resolvedRefund => 'Refund Penuh ke S-Pay',
    resolved => 'Kasus Selesai',
    rejected => 'Ditolak',
  };
}
