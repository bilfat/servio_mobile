export 'service_order_stage.dart';

/// Primary lifecycle buckets for `05B` Servio service orders.
enum ServiceOrderMainStatus {
  pendingPayment,
  scheduled,
  inProgress,
  completed,
  cancelled;

  String get code => switch (this) {
    pendingPayment => 'PENDING_PAYMENT',
    scheduled => 'SCHEDULED',
    inProgress => 'IN_PROGRESS',
    completed => 'COMPLETED',
    cancelled => 'CANCELLED',
  };

  String get labelId => switch (this) {
    pendingPayment => 'Menunggu Pembayaran',
    scheduled => 'Terjadwal',
    inProgress => 'Berlangsung',
    completed => 'Selesai',
    cancelled => 'Dibatalkan',
  };
}

/// Complete `05B` sub-status enum covering all 27 canonical service states.
enum ServiceOrderSubStatus {
  // PENDING_PAYMENT (3)
  diagnosisPending,
  executionPending,
  paymentOverdue,

  // SCHEDULED (4)
  unassigned,
  assignedPending,
  workerAccepted,
  rescheduleProposed,

  // IN_PROGRESS (11)
  workerOtw,
  workerArrived,
  diagnosing,
  waitingCustomerConsent,
  inPersonConsentRecorded,
  priceApproved,
  executing,
  workFinished,
  waitingWorkerCloseVisit,
  visitClosed,
  awaitingCustomerConfirmation,

  // COMPLETED (2)
  completedNormal,
  autoCompleted72h,

  // CANCELLED (7)
  cancelledBeforeOtw,
  cancelledDiagnosisUnpaid,
  cancelledPriceRejected,
  cancelledSparepartUnavailable,
  cancelledRemoteTimeout,
  cancelledOperationalFailure,
  cancelledProviderRejected;

  ServiceOrderMainStatus get mainStatus => switch (this) {
    diagnosisPending ||
    executionPending ||
    paymentOverdue => ServiceOrderMainStatus.pendingPayment,
    unassigned ||
    assignedPending ||
    workerAccepted ||
    rescheduleProposed => ServiceOrderMainStatus.scheduled,
    workerOtw ||
    workerArrived ||
    diagnosing ||
    waitingCustomerConsent ||
    inPersonConsentRecorded ||
    priceApproved ||
    executing ||
    workFinished ||
    waitingWorkerCloseVisit ||
    visitClosed ||
    awaitingCustomerConfirmation => ServiceOrderMainStatus.inProgress,
    completedNormal || autoCompleted72h => ServiceOrderMainStatus.completed,
    cancelledBeforeOtw ||
    cancelledDiagnosisUnpaid ||
    cancelledPriceRejected ||
    cancelledSparepartUnavailable ||
    cancelledRemoteTimeout ||
    cancelledOperationalFailure ||
    cancelledProviderRejected => ServiceOrderMainStatus.cancelled,
  };

  String get code => switch (this) {
    diagnosisPending => 'DIAGNOSIS_PENDING',
    executionPending => 'EXECUTION_PENDING',
    paymentOverdue => 'PAYMENT_OVERDUE',
    unassigned => 'UNASSIGNED',
    assignedPending => 'ASSIGNED_PENDING',
    workerAccepted => 'WORKER_ACCEPTED',
    rescheduleProposed => 'RESCHEDULE_PROPOSED',
    workerOtw => 'WORKER_OTW',
    workerArrived => 'WORKER_ARRIVED',
    diagnosing => 'DIAGNOSING',
    waitingCustomerConsent => 'WAITING_CUSTOMER_CONSENT',
    inPersonConsentRecorded => 'IN_PERSON_CONSENT_RECORDED',
    priceApproved => 'PRICE_APPROVED',
    executing => 'EXECUTING',
    workFinished => 'WORK_FINISHED',
    waitingWorkerCloseVisit => 'WAITING_WORKER_CLOSE_VISIT',
    visitClosed => 'VISIT_CLOSED',
    awaitingCustomerConfirmation => 'AWAITING_CUSTOMER_CONFIRMATION',
    completedNormal => 'COMPLETED_NORMAL',
    autoCompleted72h => 'AUTO_COMPLETED_72H',
    cancelledBeforeOtw => 'CANCELLED_BEFORE_OTW',
    cancelledDiagnosisUnpaid => 'CANCELLED_DIAGNOSIS_UNPAID',
    cancelledPriceRejected => 'CANCELLED_PRICE_REJECTED',
    cancelledSparepartUnavailable => 'CANCELLED_SPAREPART_UNAVAILABLE',
    cancelledRemoteTimeout => 'CANCELLED_REMOTE_TIMEOUT',
    cancelledOperationalFailure => 'CANCELLED_OPERATIONAL_FAILURE',
    cancelledProviderRejected => 'CANCELLED_PROVIDER_REJECTED',
  };

  String get labelId => switch (this) {
    diagnosisPending => 'Menunggu Bayar Survei',
    executionPending => 'Menunggu Bayar Pengerjaan',
    paymentOverdue => 'Pembayaran Terlambat',
    unassigned => 'Menunggu Penugasan Teknisi',
    assignedPending => 'Menunggu Respons Teknisi',
    workerAccepted => 'Teknisi Terjadwal',
    rescheduleProposed => 'Usulan Jadwal Ulang',
    workerOtw => 'Teknisi Sedang OTW',
    workerArrived => 'Teknisi Tiba di Lokasi',
    diagnosing => 'Sedang Diagnosa Unit',
    waitingCustomerConsent => 'Menunggu Persetujuan Biaya',
    inPersonConsentRecorded => 'Persetujuan Langsung Tercatat',
    priceApproved => 'Biaya Disetujui',
    executing => 'Sedang Dikerjakan',
    workFinished => 'Pengerjaan Selesai',
    waitingWorkerCloseVisit => 'Menunggu Penutupan Kunjungan',
    visitClosed => 'Kunjungan Ditutup',
    awaitingCustomerConfirmation => 'Menunggu Konfirmasi Anda',
    completedNormal => 'Selesai',
    autoCompleted72h => 'Selesai Otomatis (72 Jam)',
    cancelledBeforeOtw => 'Dibatalkan Sebelum OTW',
    cancelledDiagnosisUnpaid => 'Batal: Survei Belum Dibayar',
    cancelledPriceRejected => 'Batal: Biaya Diagnosa Ditolak',
    cancelledSparepartUnavailable => 'Batal: Sparepart Kosong',
    cancelledRemoteTimeout => 'Batal: Batas Persetujuan Habis',
    cancelledOperationalFailure => 'Batal: Kendala Operasional',
    cancelledProviderRejected => 'Ditolak Mitra Bengkel',
  };

  int get stageNumber => switch (this) {
    diagnosisPending || cancelledDiagnosisUnpaid => 1,
    unassigned ||
    assignedPending ||
    cancelledBeforeOtw ||
    cancelledProviderRejected => 2,
    workerAccepted || rescheduleProposed => 3,
    workerOtw => 4,
    workerArrived => 5,
    diagnosing => 6,
    waitingCustomerConsent ||
    inPersonConsentRecorded ||
    cancelledPriceRejected ||
    cancelledSparepartUnavailable ||
    cancelledRemoteTimeout => 7,
    executionPending || paymentOverdue => 8,
    priceApproved => 9,
    executing || cancelledOperationalFailure => 10,
    workFinished => 11,
    waitingWorkerCloseVisit || visitClosed => 12,
    awaitingCustomerConfirmation => 13,
    completedNormal || autoCompleted72h => 14,
  };

  String get responsibleParty => switch (this) {
    diagnosisPending ||
    executionPending ||
    paymentOverdue ||
    waitingCustomerConsent ||
    rescheduleProposed ||
    awaitingCustomerConfirmation => 'Customer',
    unassigned || assignedPending => 'Provider',
    workerAccepted ||
    workerOtw ||
    workerArrived ||
    diagnosing ||
    inPersonConsentRecorded ||
    priceApproved ||
    executing ||
    workFinished ||
    waitingWorkerCloseVisit ||
    visitClosed => 'Teknisi',
    completedNormal ||
    autoCompleted72h ||
    cancelledBeforeOtw ||
    cancelledDiagnosisUnpaid ||
    cancelledPriceRejected ||
    cancelledSparepartUnavailable ||
    cancelledRemoteTimeout ||
    cancelledOperationalFailure ||
    cancelledProviderRejected => 'Sistem',
  };

  String get nextStepHint => switch (this) {
    diagnosisPending => 'Selesaikan pembayaran biaya survei untuk menjadwalkan teknisi.',
    executionPending => 'Bayar rincian pengerjaan agar teknisi dapat langsung mengeksekusi perbaikan.',
    paymentOverdue => 'Segera selesaikan pembayaran sebelum pesanan dibatalkan otomatis.',
    unassigned => 'Mitra bengkel sedang memilih teknisi terbaik sesuai jadwal Anda.',
    assignedPending => 'Menunggu teknisi mengonfirmasi kesiapan jadwal kunjungan.',
    workerAccepted => 'Teknisi sudah siap dan akan berangkat sesuai slot jadwal.',
    rescheduleProposed => 'Tinjau usulan jadwal baru yang diajukan oleh mitra bengkel.',
    workerOtw => 'Pantau pergerakan teknisi menuju alamat Anda melalui Live Tracking.',
    workerArrived => 'Teknisi telah tiba di lokasi dan siap memeriksa unit Anda.',
    diagnosing => 'Teknisi sedang memeriksa kondisi unit untuk menyusun diagnosa.',
    waitingCustomerConsent => 'Tinjau hasil diagnosa, atur sumber sparepart, lalu setujui atau tolak.',
    inPersonConsentRecorded => 'Persetujuan di tempat telah dicatat; lanjutkan ke tahap pengerjaan.',
    priceApproved => 'Biaya disetujui. Teknisi segera memulai perbaikan unit.',
    executing => 'Perbaikan unit sedang berlangsung sesuai SOP Servio.',
    workFinished => 'Teknisi menyelesaikan pekerjaan dan mengunggah bukti Before-After.',
    waitingWorkerCloseVisit => 'Menunggu teknisi menutup laporan kunjungan lapangan.',
    visitClosed => 'Laporan kunjungan ditutup dan diteruskan untuk konfirmasi pelanggan.',
    awaitingCustomerConfirmation => 'Periksa hasil pengujian lalu konfirmasi selesai untuk melepas dana Escrow.',
    completedNormal => 'Layanan selesai dengan perlindungan garansi digital aktif.',
    autoCompleted72h => 'Pesanan diselesaikan otomatis setelah 72 jam tanpa komplain.',
    cancelledBeforeOtw => 'Pesanan dibatalkan sebelum teknisi berangkat ke lokasi.',
    cancelledDiagnosisUnpaid => 'Pesanan dibatalkan karena biaya survei tidak dibayar tepat waktu.',
    cancelledPriceRejected => 'Penawaran biaya ditolak; dana survei diproses sesuai ketentuan.',
    cancelledSparepartUnavailable => 'Anda dapat membuat booking lanjutan bebas biaya survei (Rp 0).',
    cancelledRemoteTimeout => 'Batas waktu persetujuan jarak jauh telah berakhir.',
    cancelledOperationalFailure => 'Mitra mengalami kendala operasional; silakan jadwalkan ulang.',
    cancelledProviderRejected => 'Mitra tidak dapat menerima pesanan pada slot yang dipilih.',
  };

  bool get isTerminal =>
      mainStatus == ServiceOrderMainStatus.completed ||
      mainStatus == ServiceOrderMainStatus.cancelled;
}

/// Source selection for each sparepart line item in `SparepartSourceModal`.
enum SparepartSource {
  provider,
  merchant05a,
  customerOwn;

  String get code => switch (this) {
    provider => 'PROVIDER',
    merchant05a => 'MERCHANT_05A',
    customerOwn => 'CUSTOMER',
  };

  String get label => switch (this) {
    provider => 'Dari Bengkel Provider',
    merchant05a => 'Beli di Toko SERVIO',
    customerOwn => 'Milik Pelanggan Sendiri (Rp 0)',
  };

  String get shortLabel => switch (this) {
    provider => 'Bengkel Provider',
    merchant05a => 'Toko SERVIO',
    customerOwn => 'Milik Sendiri (Rp 0)',
  };
}

/// Supported Indonesian payment channels for service bookings & execution bills.
enum ServicePaymentMethod {
  qris,
  bcaVa,
  mandiriVa,
  briVa,
  bniVa,
  gopay;

  String get code => switch (this) {
    qris => 'QRIS',
    bcaVa => 'BCA_VA',
    mandiriVa => 'MANDIRI_VA',
    briVa => 'BRI_VA',
    bniVa => 'BNI_VA',
    gopay => 'GOPAY',
  };

  String get label => switch (this) {
    qris => 'QRIS (Semua E-Wallet & Bank)',
    bcaVa => 'BCA Virtual Account',
    mandiriVa => 'Mandiri Virtual Account',
    briVa => 'BRI Virtual Account',
    bniVa => 'BNI Virtual Account',
    gopay => 'GoPay',
  };

  bool get isVirtualAccount =>
      this == bcaVa || this == mandiriVa || this == briVa || this == bniVa;
}
