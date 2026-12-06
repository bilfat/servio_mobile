import 'package:servio_mobile/core/router/route_names.dart';
import 'package:servio_mobile/features/notifications/models/notification_models.dart';

/// Seeded Indonesian customer notifications for `CUST-22`.
class MockNotifications {
  const MockNotifications._();

  static List<CustomerNotificationItem> createInitialNotifications() {
    return [
      CustomerNotificationItem(
        id: 'notif-101',
        category: NotificationCategory.orderUpdate,
        title: 'Diagnosa #SRV-2026-108 Butuh Persetujuan',
        summary:
            'Teknisi Budi Santoso mengirim temuan kebocoran kapasitor & rincian biaya. Setujui agar pengerjaan dimulai.',
        timestampLabel: '5 menit lalu',
        targetRoute: RouteNames.orderDetail('ord-108'),
        isRead: false,
        badgeLabel: 'Perlu Aksi',
      ),
      CustomerNotificationItem(
        id: 'notif-102',
        category: NotificationCategory.warrantySpay,
        title: 'Peringatan SLA 72 Jam Klaim #WRM-2026-02',
        summary:
            'Respon klaim garansi Anda telah melewati batas SLA 72 jam. Anda dapat eskalasikan ke Dukungan Servio.',
        timestampLabel: '22 menit lalu',
        targetRoute: RouteNames.warrantyDetail('case-wrm-02'),
        isRead: false,
        badgeLabel: 'SLA 72j',
      ),
      CustomerNotificationItem(
        id: 'notif-103',
        category: NotificationCategory.orderUpdate,
        title: 'Paket #PRD-2026-203 Sedang Dikirim',
        summary:
            'Kurir GoSend Instant sedang membawa Freon R32 & Seal Pipa menuju alamat utama Anda.',
        timestampLabel: '1 jam lalu',
        targetRoute: RouteNames.shipmentTracking('shp-203'),
        isRead: false,
      ),
      CustomerNotificationItem(
        id: 'notif-104',
        category: NotificationCategory.warrantySpay,
        title: 'Dana Refund Rp 130.000 Masuk ke S-Pay',
        summary:
            'Pembatalan order #PRD-2026-206 telah dikreditkan penuh dan siap ditarik ke rekening BCA terverifikasi.',
        timestampLabel: 'Kemarin, 11:45 WIB',
        targetRoute: RouteNames.spay,
        isRead: true,
      ),
      CustomerNotificationItem(
        id: 'notif-105',
        category: NotificationCategory.maintenancePromo,
        title: 'AC Kamar Utama Jatuh Tempo Servis Rutin!',
        summary:
            'Sudah 95 hari sejak cuci AC terakhir. Jadwalkan perawatan berkala untuk menjaga efisiensi listrik.',
        timestampLabel: '2 hari lalu',
        targetRoute: RouteNames.maintenanceDetail('mnt-ac-1'),
        isRead: true,
        badgeLabel: 'Jatuh Tempo',
      ),
      CustomerNotificationItem(
        id: 'notif-106',
        category: NotificationCategory.maintenancePromo,
        title: '850 Servio Koin Akan Kedaluwarsa Bulan Ini',
        summary:
            'Klaim voucher potongan servis AC atau sparepart sebelum koin Anda hangus pada akhir bulan.',
        timestampLabel: '3 hari lalu',
        targetRoute: RouteNames.loyalty,
        isRead: true,
      ),
    ];
  }
}
