import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';
import 'package:servio_mobile/features/worker_portal/widgets/complete_warranty_rework_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/warranty_claim_detail_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_warranty_rework_card.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  WorkerWarrantyReworkModel baseRework() =>
      MockWorkerPortal.createInitialReworkJobs().first;

  group('Phase 8 Task 3 — WorkerWarrantyReworkModel & Controller', () {
    test(
      'Model defaults, copyWith, seeds, and completeRework update claimMainStatus to COMPLETED',
      () {
        const minimal = WorkerWarrantyReworkModel(
          id: 'rwk-min',
          caseNumber: '#CLM-MIN',
          sourceOrderId: 'ord-min',
          orderNumber: '#SRV-MIN',
          serviceTitle: 'Servis AC Minimal',
          customerName: 'Bapak Budi',
          customerPhone: '0812000000',
          providerName: 'Mitra Test',
          addressStreet: 'Jl. Melati No. 1',
          cityLabel: 'Jakarta Selatan',
          scheduleDateLabel: 'Hari ini',
          scheduleTimeLabel: '10:00 WIB',
          isScheduledToday: true,
          submittedDateLabel: 'Hari ini, 08:00 WIB',
          complaintText: 'Kurang dingin',
          evidencePhotos: [],
          providerInstructions: 'Cek tekanan freon',
          status: WorkerReworkStatus.assigned,
        );
        expect(minimal.requestedSolution, 'REWORK');
        expect(minimal.claimMainStatus, 'IN_RESOLUTION');
        expect(minimal.workerName, 'Ahmad Teknisi');
        expect(minimal.issueReason, isNull);
        expect(minimal.slaDeadlineAtLabel, isNull);

        const doneMinimal = WorkerWarrantyReworkModel(
          id: 'rwk-done',
          caseNumber: '#CLM-DONE',
          sourceOrderId: 'ord-d',
          orderNumber: '#SRV-D',
          serviceTitle: 'Servis AC Selesai',
          customerName: 'Ibu Sari',
          customerPhone: '0812111111',
          providerName: 'Mitra Test',
          addressStreet: 'Jl. Mawar No. 2',
          cityLabel: 'Jakarta Pusat',
          scheduleDateLabel: 'Kemarin',
          scheduleTimeLabel: '14:00 WIB',
          isScheduledToday: false,
          submittedDateLabel: 'Kemarin, 09:00 WIB',
          complaintText: 'Normalisasi',
          evidencePhotos: [],
          providerInstructions: 'Selesai',
          status: WorkerReworkStatus.done,
        );
        expect(doneMinimal.claimMainStatus, 'COMPLETED');

        final copied = minimal.copyWith(
          status: WorkerReworkStatus.done,
          issueReason: 'Bocor Flare',
          requestedSolution: 'REPAIR',
          workerName: 'Budi Teknisi',
          slaDeadlineAtLabel: 'SLA: 2x24 jam',
        );
        expect(copied.claimMainStatus, 'COMPLETED');
        expect(copied.issueReason, 'Bocor Flare');
        expect(copied.requestedSolution, 'REPAIR');
        expect(copied.workerName, 'Budi Teknisi');
        expect(copied.slaDeadlineAtLabel, 'SLA: 2x24 jam');

        final seeds = MockWorkerPortal.createInitialReworkJobs();
        expect(seeds.first.issueReason, isNotEmpty);
        expect(seeds.first.slaDeadlineAtLabel, isNotEmpty);
        expect(seeds.first.claimMainStatus, 'IN_RESOLUTION');
        expect(seeds[1].requestedSolution, 'REPAIR');

        final controller = WorkerPortalController();
        final completed = controller.completeRework(
          'rwk-02',
          completionPhoto: 'rework_flare_kering.jpg',
          completionNote: 'Seal viton sudah dikencangkan dan bebas bocor.',
        );
        expect(completed?.status, WorkerReworkStatus.done);
        expect(completed?.claimMainStatus, 'COMPLETED');
      },
    );
  });

  group('Phase 8 Task 3 — WorkerWarrantyReworkCard Parity', () {
    testWidgets(
      'Card displays submitted date, schedule/address, Rp0 row, issueReason, SLA chip, active dot, ServioPhotoPreviewArt lightbox & done evidence report',
      (tester) async {
        final otwRework = baseRework().copyWith(
          status: WorkerReworkStatus.otw,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: WorkerWarrantyReworkCard(
                  rework: otwRework,
                  onAdvanceStatus: () {},
                  onOpenCompleteModal: () {},
                ),
              ),
            ),
          ),
        );

        expect(
          find.text('Diajukan: ${otwRework.submittedDateLabel}'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Jadwal: ${otwRework.scheduleDateLabel} · ${otwRework.scheduleTimeLabel}',
          ),
          findsOneWidget,
        );
        expect(
          find.text('${otwRework.addressStreet}, ${otwRework.cityLabel}'),
          findsOneWidget,
        );
        expect(
          find.text('Biaya Konsumen: Rp0 (Garansi Resmi)'),
          findsOneWidget,
        );
        expect(find.text(otwRework.issueReason!), findsOneWidget);
        expect(
          find.text('${otwRework.requestedSolution} · Garansi Rp 0'),
          findsOneWidget,
        );
        expect(find.text(otwRework.slaDeadlineAtLabel!), findsOneWidget);
        expect(find.byKey(const Key('rework_active_status_dot')), findsOneWidget);
        expect(find.text('Status Klaim: IN_RESOLUTION'), findsOneWidget);
        expect(find.byType(ServioPhotoPreviewArt), findsNWidgets(2));

        // Tap first thumbnail -> opens zoomable ServioPhotoPreviewArt lightbox
        await tester.tap(find.byType(ServioPhotoPreviewArt).first);
        await tester.pumpAndSettle();
        expect(find.text('Pratinjau Foto Bukti Klaim'), findsOneWidget);
        expect(find.byType(InteractiveViewer), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Done rework state renders Garansi Tuntas Selesai + completion evidence card
        final doneRework = otwRework.copyWith(
          status: WorkerReworkStatus.done,
          claimMainStatus: 'COMPLETED',
          completionPhoto: 'rework_ac_normal_13c.jpg',
          completionNote: 'Tekanan freon kembali normal 145 PSI.',
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: SingleChildScrollView(
                child: WorkerWarrantyReworkCard(
                  rework: doneRework,
                  onAdvanceStatus: () {},
                  onOpenCompleteModal: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Garansi Tuntas Selesai'), findsOneWidget);
        expect(
          find.text('Laporan & Bukti Pengerjaan Selesai oleh Teknisi'),
          findsOneWidget,
        );
        expect(find.text('TERCATAT DI SISTEM'), findsOneWidget);
        expect(
          find.text(
            'Catatan Pengerjaan di Lokasi: Tekanan freon kembali normal 145 PSI.',
          ),
          findsOneWidget,
        );
        expect(find.text('Status Klaim: COMPLETED'), findsOneWidget);
        expect(find.byType(ServioPhotoPreviewArt), findsNWidgets(3));
      },
    );
  });

  group('Phase 8 Task 3 — WarrantyClaimDetailSheet Parity', () {
    testWidgets(
      'Detail sheet shows customer form badge, full metadata, empty evidence fallback, completion card & Tutup Formulir',
      (tester) async {
        final emptyPhotoCompleted = const WorkerWarrantyReworkModel(
          id: 'rwk-empty',
          caseNumber: '#CLM-EMPTY-01',
          sourceOrderId: 'ord-99',
          orderNumber: '#SRV-2026-099',
          serviceTitle: 'Perbaikan Pompa Garansi',
          customerName: 'Pak Andi',
          customerPhone: '+62 812-0000-1111',
          providerName: 'PT Servio Mandiri Teknik',
          addressStreet: 'Jl. Panglima Polim No. 8',
          cityLabel: 'Jakarta Selatan',
          scheduleDateLabel: 'Hari ini',
          scheduleTimeLabel: '13:00 WIB',
          isScheduledToday: true,
          submittedDateLabel: '06 Des 2026, 09:00 WIB',
          issueReason: 'Pompa berdengung keras',
          requestedSolution: 'REPAIR',
          workerName: 'Ahmad Teknisi',
          slaDeadlineAtLabel: 'SLA: 2x24 jam',
          complaintText: 'Air tidak keluar walau motor berputar.',
          evidencePhotos: [],
          providerInstructions: 'Cek impeller dan seal mekanis.',
          status: WorkerReworkStatus.done,
          completionPhoto: 'rework_pcb_terkalibrasi.jpg',
          completionNote: 'Impeller dibersihkan dan air mengalir normal.',
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => WarrantyClaimDetailSheet.show(
                      context,
                      rework: emptyPhotoCompleted,
                    ),
                    child: const Text('Buka Detail'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Detail'));
        await tester.pumpAndSettle();

        expect(
          find.text('Formulir Pengajuan Garansi Pelanggan'),
          findsOneWidget,
        );
        expect(find.text('Waktu Pengajuan'), findsOneWidget);
        expect(find.text('06 Des 2026, 09:00 WIB'), findsOneWidget);
        expect(find.text('Status Klaim'), findsOneWidget);
        expect(find.text('COMPLETED'), findsOneWidget);
        expect(find.text('Solusi Diminta'), findsOneWidget);
        expect(find.text('REPAIR'), findsOneWidget);
        expect(find.text('Gejala / Masalah Utama'), findsOneWidget);
        expect(find.text('Pompa berdengung keras'), findsOneWidget);
        expect(find.text('Teknisi Ditugaskan'), findsOneWidget);
        expect(find.text('Ahmad Teknisi'), findsOneWidget);
        expect(find.text('Jadwal Kunjungan'), findsOneWidget);
        expect(find.text('Hari ini · 13:00 WIB'), findsOneWidget);
        expect(
          find.text(
            'Pelanggan tidak melampirkan foto kerusakan pada pengajuan klaim ini.',
          ),
          findsOneWidget,
        );
        expect(find.text('Bukti Penyelesaian Garansi'), findsOneWidget);
        expect(find.text('Catatan Hasil Servis'), findsOneWidget);
        expect(
          find.text('Impeller dibersihkan dan air mengalir normal.'),
          findsOneWidget,
        );
        expect(find.byType(ServioPhotoPreviewArt), findsOneWidget);

        // Tap Tutup Formulir to dismiss sheet
        final closeBtn = find.text('Tutup Formulir');
        await tester.ensureVisible(closeBtn);
        await tester.pumpAndSettle();
        await tester.tap(closeBtn);
        await tester.pumpAndSettle();
        expect(find.text('Formulir Pengajuan Garansi Pelanggan'), findsNothing);
      },
    );
  });

  group('Phase 8 Task 3 — CompleteWarrantyReworkSheet Parity', () {
    testWidgets(
      'Complete sheet shows serviceTitle/customer subtitle, Rp0 banner, Lihat Penuh lightbox, Hapus Foto validation, Batal & submit',
      (tester) async {
        final rework = baseRework();
        ReworkCompletionPayload? payload;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      payload = await CompleteWarrantyReworkSheet.show(
                        context,
                        caseNumber: rework.caseNumber,
                        serviceTitle: rework.serviceTitle,
                        customerName: rework.customerName,
                      );
                    },
                    child: const Text('Buka Form Selesai'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Buka Form Selesai'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining(rework.serviceTitle),
          findsOneWidget,
        );
        expect(
          find.textContaining(rework.customerName),
          findsOneWidget,
        );
        expect(
          find.text('Konfirmasi Penyelesaian Bebas Biaya (Rp0)'),
          findsOneWidget,
        );
        expect(find.byType(ServioPhotoPreviewArt), findsOneWidget);

        // Tap Lihat Penuh -> opens zoomable lightbox
        await tester.tap(find.text('Lihat Penuh'));
        await tester.pumpAndSettle();
        expect(find.text('Pratinjau Bukti Penyelesaian'), findsOneWidget);
        expect(find.byType(InteractiveViewer), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Tap Hapus Foto -> clears photo; submit validates photo & empty note
        await tester.tap(find.text('Hapus Foto'));
        await tester.pumpAndSettle();
        expect(find.byType(ServioPhotoPreviewArt), findsNothing);

        await tester.enterText(
          find.byKey(const Key('rework_completion_note_field')),
          '   ',
        );
        await tester.pumpAndSettle();
        final submitBtn = find.text('Kirim Laporan Selesai Garansi');
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(
          find.text('Foto bukti penyelesaian garansi wajib dipilih.'),
          findsOneWidget,
        );
        expect(
          find.text('Catatan penyelesaian garansi wajib diisi.'),
          findsOneWidget,
        );
        expect(payload, isNull);

        // Select preset photo & fill valid note -> submits cleanly
        await tester.tap(find.text('rework_flare_kering.jpg'));
        await tester.pumpAndSettle();
        expect(find.byType(ServioPhotoPreviewArt), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('rework_completion_note_field')),
          'Nepel flare dikencangkan ulang dan tekanan normal.',
        );
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(payload?.photo, 'rework_flare_kering.jpg');
        expect(
          payload?.note,
          'Nepel flare dikencangkan ulang dan tekanan normal.',
        );

        // Re-open & tap Batal -> returns null
        await tester.tap(find.text('Buka Form Selesai'));
        await tester.pumpAndSettle();
        final cancelBtn = find.text('Batal');
        await tester.ensureVisible(cancelBtn);
        await tester.pumpAndSettle();
        await tester.tap(cancelBtn);
        await tester.pumpAndSettle();
        expect(payload, isNull);
      },
    );
  });

  group('Phase 8 Task 3 — 360px + 1.3x Dark Mode Zero Overflow', () {
    testWidgets(
      'Card (active & done), WarrantyClaimDetailSheet, and CompleteWarrantyReworkSheet render cleanly at 360px + 1.3x Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final doneRework = baseRework().copyWith(
          status: WorkerReworkStatus.done,
          claimMainStatus: 'COMPLETED',
          completionPhoto: 'rework_ac_normal_13c.jpg',
          completionNote: 'Uji suhu 13C stabil tanpa kebocoran.',
        );
        final inProgressRework = MockWorkerPortal.createInitialReworkJobs()[1];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    WorkerWarrantyReworkCard(
                      rework: inProgressRework,
                      onAdvanceStatus: () {},
                      onOpenCompleteModal: () {},
                    ),
                    const SizedBox(height: 12),
                    WorkerWarrantyReworkCard(
                      rework: doneRework,
                      onAdvanceStatus: () {},
                      onOpenCompleteModal: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open Detail sheet on doneRework at 360px + 1.3x Dark Mode
        final detailBtn = find.text('Detail Klaim').last;
        await tester.ensureVisible(detailBtn);
        await tester.pumpAndSettle();
        await tester.tap(detailBtn);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final closeDetailBtn = find.text('Tutup Formulir');
        await tester.ensureVisible(closeDetailBtn);
        await tester.pumpAndSettle();
        await tester.tap(closeDetailBtn);
        await tester.pumpAndSettle();

        // Open Complete sheet at 360px + 1.3x Dark Mode
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (context) => Center(
                  child: ElevatedButton(
                    onPressed: () => CompleteWarrantyReworkSheet.show(
                      context,
                      caseNumber: inProgressRework.caseNumber,
                      serviceTitle: inProgressRework.serviceTitle,
                      customerName: inProgressRework.customerName,
                    ),
                    child: const Text('Buka Complete Dark'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Buka Complete Dark'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
