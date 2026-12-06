import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_materials_screen.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_proof_readings_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_diagnosis_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_finish_work_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_in_person_consent_sheet.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_photo_preview_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 8 Task 5 — Diagnosis, Consent, Finish, 7-Tab Station & Proof Sync', () {
    testWidgets(
      'WorkerDiagnosisSheet supports recommendedActions, lightbox, empty-item Rp100k fallback, and v2 pre-fill',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();
        final order = controller.findJobById('ord-w05')!;
        WorkerDiagnosisPayload? captured;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () async {
                    captured = await WorkerDiagnosisSheet.show(
                      context,
                      order: order,
                    );
                  },
                  child: const Text('Open Diag'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Diag'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Form Diagnosis & Rincian Biaya'), findsOneWidget);
        expect(find.byType(ServioPhotoPreviewArt), findsWidgets);

        await tester.enterText(
          find.byKey(const Key('worker_diagnosis_findings_field')),
          'Kapasitor outdoor lemah & pipa hisap berembun tipis',
        );
        await tester.enterText(
          find.byKey(const Key('diag_recommended_actions_field')),
          'Ganti kapasitor 35uF\nUji ampere running',
        );

        final sheetScroll = find
            .ancestor(
              of: find.byKey(const Key('diag_part_spec_field')),
              matching: find.byType(Scrollable),
            )
            .first;

        // Open photo lightbox & close
        final previewLink = find.text('Lihat Penuh').first;
        await tester.ensureVisible(previewLink);
        await tester.pumpAndSettle();
        await tester.tap(previewLink);
        await tester.pumpAndSettle();
        expect(find.text('Tutup'), findsOneWidget);
        await tester.tap(find.text('Tutup'));
        await tester.pumpAndSettle();

        // Remove seeded default work item so empty-item fallback Rp 100.000 applies
        await tester.drag(sheetScroll, const Offset(0, -250));
        await tester.pumpAndSettle();
        final deleteWorkIcon = find
            .descendant(
              of: find.byType(Container),
              matching: find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == null,
              ),
            )
            .first;
        await tester.ensureVisible(deleteWorkIcon);
        await tester.pumpAndSettle();
        await tester.tap(deleteWorkIcon);
        await tester.pumpAndSettle();

        expect(find.text('Rp 100.000'), findsOneWidget);

        // Submit with default IN_PERSON agreed = true
        final submitBtn = find.text('Simpan & Mulai Pengerjaan');
        await tester.drag(sheetScroll, const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.ensureVisible(submitBtn);
        await tester.pumpAndSettle();
        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        expect(captured, isNotNull);
        expect(captured!.recommendedActions, [
          'Ganti kapasitor 35uF',
          'Uji ampere running',
        ]);
        expect(captured!.workItems.first.price, 100000);
        expect(captured!.inPersonApproved, isTrue);

        // Re-open on v2+ order to confirm pre-fill
        final submittedOrder = controller.submitDiagnosis(
          order.id,
          findings: captured!.findings,
          rootCause: captured!.rootCause,
          recommendedActions: captured!.recommendedActions,
          damagePhotoLabels: captured!.damagePhotos,
          workItems: captured!.workItems,
          spareparts: captured!.spareparts,
          inPersonApproved: captured!.inPersonApproved,
        )!;
        expect(submittedOrder.diagnosis!.version, 1);

        // Pump new launcher with v1 order -> shows v2 title & prefilled findings
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () =>
                      WorkerDiagnosisSheet.show(context, order: submittedOrder),
                  child: const Text('Open Diag v2'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open Diag v2'));
        await tester.pumpAndSettle();
        expect(
          find.text('Revisi Diagnosis & Rincian Biaya (v2)'),
          findsOneWidget,
        );
        expect(
          find.text('Kapasitor outdoor lemah & pipa hisap berembun tipis'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'WorkerInPersonConsentSheet displays customer identity & FinishWork propagates usedSpareparts',
      (tester) async {
        final controller = WorkerPortalController();
        final orderConsent = controller.findJobById('ord-w06')!;
        final orderFinish = controller.findJobById('ord-w05')!;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => WorkerInPersonConsentSheet.show(
                        context,
                        order: orderConsent,
                      ),
                      child: const Text('Open Consent'),
                    ),
                    ElevatedButton(
                      onPressed: () => WorkerFinishWorkSheet.show(
                        context,
                        order: orderFinish,
                      ),
                      child: const Text('Open Finish'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Consent'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(orderConsent.customerName ?? ''),
          findsWidgets,
        );
        expect(
          find.textContaining(orderConsent.customerPhone ?? ''),
          findsWidgets,
        );
        Navigator.of(tester.element(find.text('Catat & Mulai Pengerjaan'))).pop();
        await tester.pumpAndSettle();

        // Diagnose ord-w05 with provider sparepart then finishExecution -> propagates usedSpareparts
        controller.submitDiagnosis(
          orderFinish.id,
          findings: 'Kapasitor rusak, diganti unit bengkel',
          recommendedActions: const ['Ganti Kapasitor 35uF'],
          damagePhotoLabels: const ['foto_kerusakan_unit.jpg'],
          workItems: const [
            ServiceOrderWorkItem(
              id: 'w-sp-test',
              title: 'Penggantian Kapasitor Outdoor',
              description: 'Sesuai SOP teknis',
              quantity: 1,
              price: 150000,
            ),
          ],
          spareparts: const [
            ServiceOrderSparepartItem(
              id: 'sp-test-1',
              name: 'Kapasitor Dual 35uF',
              sku: 'CAP-35',
              quantity: 1,
              baseUnitPrice: 125000,
              source: SparepartSource.provider,
              specification: '450VAC',
            ),
          ],
          inPersonApproved: true,
        );
        final finished = controller.finishExecution(
          orderFinish.id,
          beforePhotos: const ['before_kondisi_awal.jpg'],
          afterPhotos: const ['after_unit_normal.jpg'],
          workSummary: 'Penggantian kapasitor dual run selesai rapi',
          testResults: 'Arus running stabil 3.8A, hembusan 16C',
        );
        expect(finished?.proof?.usedSpareparts.length, 1);
        expect(
          finished?.proof?.usedSpareparts.first.name,
          'Kapasitor Dual 35uF',
        );
        expect(finished?.usedSpareparts.length, 1);
      },
    );

    testWidgets(
      'WorkerMaterialsScreen runs full 7-tab Sparepart Station flow (D1-D11)',
      (tester) async {
        final controller = WorkerPortalController();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: WorkerMaterialsScreen(
              jobId: 'ord-w05',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab 3: Partner Search -> recommend part
        await tester.tap(find.text('Cari Toko Mitra'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Mitra Aktif: Sejuk Sentra Part AC'), findsOneWidget);
        await tester.tap(find.text('Rekomendasikan ke Klien').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kirim Rekomendasi'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Auto switched to Rekomendasi tab with Affiliate Points badge
        expect(find.textContaining('Poin Afiliasi'), findsWidgets);

        // Open Handoff confirmation sheet for first pending recommendation -> SHIPMENT
        await tester.tap(find.text('Buka Lembar Konfirmasi Klien (Handoff)').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Biaya Pengiriman Kurir Instan'), findsOneWidget);
        await tester.tap(find.text('Pelanggan Setuju & Terbitkan'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        // Auto switched to Pengiriman tab -> mark installed
        expect(find.textContaining('Kurir Instan Servio Mitra'), findsOneWidget);
        await tester.tap(find.text('Tandai Part Diterima & Terpasang'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.text('Tandai Part Diterima & Terpasang'), findsNothing);

        // Fallback tab (D11)
        await tester.tap(find.text('Opsi Alternatif'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Klien Sudah Punya Part'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Simpan Opsi Alternatif'));
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();
        expect(find.textContaining('CUSTOMER_ALREADY_OWNS'), findsOneWidget);
      },
    );

    testWidgets(
      'WorkerProofReadingsScreen syncs order proof, benchmarks, signature reset, and passes 360px + 1.3x Dark Mode',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final controller = WorkerPortalController();

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: WorkerProofReadingsScreen(
              jobId: 'ord-w05',
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('220V ± 10%'), findsOneWidget);
        expect(find.text('135 - 150 PSI'), findsOneWidget);

        final checkTile = find.byType(CheckboxListTile);
        await tester.scrollUntilVisible(
          checkTile,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(checkTile);
        await tester.pumpAndSettle();

        final signBox = find.byKey(const Key('proof_signature_box'));
        await tester.scrollUntilVisible(
          signBox,
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(signBox);
        await tester.pumpAndSettle();
        expect(find.text('Hapus & Tanda Tangani Ulang'), findsOneWidget);

        // Test signature reset & re-sign
        await tester.tap(find.text('Hapus & Tanda Tangani Ulang'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus & Tanda Tangani Ulang'), findsNothing);
        await tester.tap(signBox);
        await tester.pumpAndSettle();

        final saveBtn = find.text('Simpan Bukti & Hasil Uji');
        await tester.ensureVisible(saveBtn);
        await tester.pumpAndSettle();
        await tester.tap(saveBtn);
        await tester.pumpAndSettle();
        FloatingToast.dismiss();
        await tester.pumpAndSettle();

        final syncedOrder = controller.findJobById('ord-w05');
        expect(syncedOrder?.proof, isNotNull);
        expect(syncedOrder!.proof!.customerSignedName, isNotEmpty);
        expect(syncedOrder.proof!.benchmarkTable.length, 4);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
