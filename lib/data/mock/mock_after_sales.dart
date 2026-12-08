import 'package:servio_mobile/features/after_sales/models/after_sales_models.dart';

/// Deterministic seed data for Section 3 (non-backend) 3-party CS Mediation Disputes (`CUST-26`).
class MockAfterSales {
  const MockAfterSales._();

  static List<DisputeCaseModel> createInitialDisputes() {
    return const [
      DisputeCaseModel(
        id: 'disp-901',
        caseNumber: '#MED-2026-901',
        orderId: 'ord-106',
        orderNumber: '#SRV-2026-106',
        title: 'Selisih Biaya Penggantian Kapasitor Outdoor AC',
        reason:
            'Outdoor AC masih berdengung dan mati kembali setelah kapasitor diganti.',
        customerName: 'Rina Pelanggan',
        providerName: 'Sejuk Jaya Teknik',
        requestedSolution: 'FREE_REWORK',
        status: DisputeCaseStatus.inMediation,
        escrowHeldAmount: 275000,
        csRecommendation:
            'Mediator Servio merekomendasikan penggantian kapasitor ulang oleh mitra tanpa biaya jasa tambahan.',
        messages: [
          DisputeMessageItem(
            senderRoleLabel: 'Pelanggan',
            senderName: 'Rina Pelanggan',
            message:
                'Outdoor AC masih belum berputar stabil padahal kapasitor sudah diganti.',
            timeLabel: 'Kemarin, 10:15 WIB',
            photoLabels: ['outdoor_unit.jpg'],
          ),
          DisputeMessageItem(
            senderRoleLabel: 'Mitra Teknisi',
            senderName: 'Sejuk Jaya Teknik',
            message:
                'Kemungkinan perlu pengecekan fan motor dan koneksi terminal ulang.',
            timeLabel: 'Kemarin, 13:40 WIB',
          ),
          DisputeMessageItem(
            senderRoleLabel: 'Mediator Servio',
            senderName: 'CS Maya (Mediator)',
            message:
                'Dana Rp 275.000 tetap kami tahan di Escrow. Kami rekomendasikan teknisi senior melakukan pengecekan ulang gratis.',
            timeLabel: 'Hari ini, 09:05 WIB',
          ),
        ],
      ),
    ];
  }
}
