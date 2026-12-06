import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';

/// Deterministic seed data for Worker Warranty Rework (Rp 0) assignments.
class MockWorkerReworkData {
  const MockWorkerReworkData._();

  static List<WorkerWarrantyReworkModel> createInitialReworkJobs() {
    return const [
      WorkerWarrantyReworkModel(
        id: 'rwk-01',
        caseNumber: '#CLM-WRK-01',
        sourceOrderId: 'ord-109',
        orderNumber: '#SRV-2026-109',
        serviceTitle: 'Garansi Pengerjaan Ulang: Flare Nut & Tekanan Freon AC',
        customerName: 'Ibu Rina Kartika',
        customerPhone: '+62 811-2233-4455',
        providerName: 'PT Servio Mandiri Teknik',
        addressStreet: 'Jl. Kemang Selatan VIII No. 22',
        cityLabel: 'Jakarta Selatan',
        scheduleDateLabel: 'Hari ini',
        scheduleTimeLabel: '16:30 WIB',
        isScheduledToday: true,
        submittedDateLabel: 'Hari ini, 08:15 WIB',
        issueReason: 'Kebocoran Pipa Flare & Hembusan Kurang Dingin',
        requestedSolution: 'REWORK',
        claimMainStatus: 'IN_RESOLUTION',
        workerName: 'Ahmad Teknisi',
        slaDeadlineAtLabel: 'SLA: 2x24 jam · Batas 08 Des 2026',
        complaintText:
            'Hembusan terasa kurang dingin setelah hari keempat dan terdengar desis halus dekat indoor.',
        evidencePhotos: ['bukti_desis_pipa.jpg', 'suhu_24c.jpg'],
        providerInstructions:
            'Cek sambungan nepel flare indoor dengan air sabun, kencangkan torsi standar & top-up R32 gratis (Rp 0).',
        status: WorkerReworkStatus.assigned,
      ),
      WorkerWarrantyReworkModel(
        id: 'rwk-02',
        caseNumber: '#CLM-WRK-02',
        sourceOrderId: 'ord-102',
        orderNumber: '#SRV-2026-102',
        serviceTitle: 'Garansi Pengerjaan Ulang: Cek Seal Sambungan Pipa',
        customerName: 'Pak Hendro Wijaya',
        customerPhone: '+62 812-3344-5566',
        providerName: 'PT Servio Mandiri Teknik',
        addressStreet: 'Jl. Bendungan Hilir No. 19',
        cityLabel: 'Jakarta Pusat',
        scheduleDateLabel: 'Hari ini',
        scheduleTimeLabel: '14:30 WIB',
        isScheduledToday: true,
        submittedDateLabel: 'Kemarin, 18:10 WIB',
        issueReason: 'Rembesan Tipis pada Seal Sambungan Pipa',
        requestedSolution: 'REPAIR',
        claimMainStatus: 'IN_RESOLUTION',
        workerName: 'Ahmad Teknisi',
        slaDeadlineAtLabel: 'SLA: 2x24 jam · Batas 07 Des 2026',
        complaintText:
            'Tetesan tipis muncul saat pompa pendorong menyala penuh.',
        evidencePhotos: ['tetesan_sambungan.jpg'],
        providerInstructions:
            'Ulangi pengencangan seal viton dan uji tekan minimal 15 menit (Rp 0).',
        status: WorkerReworkStatus.inProgress,
      ),
    ];
  }
}
