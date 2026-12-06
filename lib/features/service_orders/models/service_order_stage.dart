import 'service_order_enums.dart';

/// 14-stage lifecycle step descriptor for the `05B` Service Order Stage Banner.
class ServiceOrderStage {
  const ServiceOrderStage({
    required this.number,
    required this.title,
    required this.shortLabel,
  });

  final int number;
  final String title;
  final String shortLabel;

  static const List<ServiceOrderStage> allStages = [
    ServiceOrderStage(
      number: 1,
      title: 'Pesanan Dibuat & Bayar Survei',
      shortLabel: 'Order',
    ),
    ServiceOrderStage(
      number: 2,
      title: 'Penugasan Teknisi Mitra',
      shortLabel: 'Penugasan',
    ),
    ServiceOrderStage(
      number: 3,
      title: 'Teknisi Terjadwal',
      shortLabel: 'Terjadwal',
    ),
    ServiceOrderStage(
      number: 4,
      title: 'Teknisi Dalam Perjalanan',
      shortLabel: 'OTW',
    ),
    ServiceOrderStage(
      number: 5,
      title: 'Teknisi Tiba di Lokasi',
      shortLabel: 'Tiba',
    ),
    ServiceOrderStage(
      number: 6,
      title: 'Diagnosa Unit',
      shortLabel: 'Diagnosa',
    ),
    ServiceOrderStage(
      number: 7,
      title: 'Persetujuan Biaya',
      shortLabel: 'Persetujuan',
    ),
    ServiceOrderStage(
      number: 8,
      title: 'Pembayaran Pengerjaan',
      shortLabel: 'Bayar',
    ),
    ServiceOrderStage(
      number: 9,
      title: 'Siap Dikerjakan',
      shortLabel: 'Siap Kerja',
    ),
    ServiceOrderStage(
      number: 10,
      title: 'Pengerjaan Perbaikan',
      shortLabel: 'Pengerjaan',
    ),
    ServiceOrderStage(
      number: 11,
      title: 'Pekerjaan & Uji Selesai',
      shortLabel: 'Uji Hasil',
    ),
    ServiceOrderStage(
      number: 12,
      title: 'Penutupan Kunjungan',
      shortLabel: 'Tutup',
    ),
    ServiceOrderStage(
      number: 13,
      title: 'Konfirmasi & Escrow',
      shortLabel: 'Konfirmasi',
    ),
    ServiceOrderStage(
      number: 14,
      title: 'Selesai & Bergaransi',
      shortLabel: 'Selesai',
    ),
  ];

  static ServiceOrderStage resolve(
    ServiceOrderSubStatus subStatus, {
    bool isCancelled = false,
  }) {
    final targetStage = subStatus.stageNumber;
    if (isCancelled && targetStage < 1) {
      return allStages.first;
    }
    return allStages[(targetStage - 1).clamp(0, allStages.length - 1)];
  }
}

/// Live technician tracking status states (`CUST-14`).
enum TrackingStatus {
  departed,
  nearby,
  arrived,
  inactive;

  String get code => switch (this) {
    departed => 'DEPARTED',
    nearby => 'NEARBY',
    arrived => 'ARRIVED',
    inactive => 'INACTIVE',
  };

  String get labelId => switch (this) {
    departed => 'Teknisi Sedang OTW',
    nearby => 'Dekat Lokasi Anda',
    arrived => 'Teknisi Telah Tiba',
    inactive => 'Pelacakan Belum Aktif',
  };
}

/// Quotation lifecycle states (`CUST-15`).
enum QuotationStatus {
  pendingCustomer,
  accepted,
  rejected,
  negotiating,
  expired;

  String get code => switch (this) {
    pendingCustomer => 'PENDING_CUSTOMER',
    accepted => 'ACCEPTED',
    rejected => 'REJECTED',
    negotiating => 'NEGOTIATING',
    expired => 'EXPIRED',
  };

  String get labelId => switch (this) {
    pendingCustomer => 'Menunggu Persetujuan',
    accepted => 'Disetujui',
    rejected => 'Ditolak',
    negotiating => 'Dalam Negosiasi',
    expired => 'Kedaluwarsa',
  };
}

/// Work proof verification states (`CUST-15`).
enum ProofReviewStatus {
  pendingReview,
  verified,
  revisionRequested;

  String get code => switch (this) {
    pendingReview => 'PENDING_REVIEW',
    verified => 'VERIFIED',
    revisionRequested => 'REVISION_REQUESTED',
  };

  String get labelId => switch (this) {
    pendingReview => 'Menunggu Tinjauan',
    verified => 'Terverifikasi',
    revisionRequested => 'Perlu Revisi',
  };
}
