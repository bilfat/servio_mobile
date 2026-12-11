import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_portal_controller.dart';
import 'package:servio_mobile/features/worker_portal/screens/worker_job_detail_screen.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_diagnosis_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_follow_up_draft_sheet.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_job_detail_cards.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_photo_gallery_field.dart';
import 'package:servio_mobile/features/worker_portal/widgets/worker_report_delay_sheet.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'WorkerJobDetailScreen runs Diagnosis (customerOwn Rp0 + IN_PERSON), Finish Work validation, Close Visit & Report Issue',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = WorkerPortalController();

      // Open ord-w05 (workerArrived) and run IN_PERSON diagnosis -> executing
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WorkerJobDetailScreen(
            jobId: 'ord-w05',
            controller: controller,
          ),
        ),
      );

      await tester.tap(find.text('Mulai Pemeriksaan Unit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('worker_diagnosis_findings_field')),
        'MCB dapur longgar dan perlu penggantian komponen milik pelanggan',
      );
      final modalScrollable = find
          .ancestor(
            of: find.byKey(const Key('diag_add_part_button')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.drag(modalScrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
      final ownPartChip = find.text('Milik Sendiri (Rp 0)');
      await tester.ensureVisible(ownPartChip);
      await tester.pumpAndSettle();
      await tester.tap(ownPartChip);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('diag_part_name_field')),
        'MCB Schneider Pelanggan',
      );
      final addPartBtn = find.byKey(const Key('diag_add_part_button'));
      await tester.drag(modalScrollable, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.ensureVisible(addPartBtn);
      await tester.pumpAndSettle();
      await tester.tap(addPartBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Rp 0'), findsWidgets);

      final agreeCheckbox = find.byType(CheckboxListTile);
      await tester.drag(modalScrollable, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(agreeCheckbox);
      await tester.pumpAndSettle();
      final cbWidget = tester.widget<CheckboxListTile>(agreeCheckbox);
      if (cbWidget.value != true) {
        await tester.tap(agreeCheckbox);
        await tester.pumpAndSettle();
      }

      final submitDiag = find.text('Simpan & Mulai Pengerjaan');
      await tester.drag(modalScrollable, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.ensureVisible(submitDiag);
      await tester.pumpAndSettle();
      await tester.tap(submitDiag);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Now in EXECUTING state -> Finish Work validates BEFORE & AFTER photos
      expect(
        controller.findJobById('ord-w05')?.diagnosis?.spareparts.first.source,
        SparepartSource.customerOwn,
      );
      expect(
        controller.findJobById('ord-w05')?.diagnosis?.spareparts.first.effectiveUnitPrice,
        0,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('worker_job_sticky_footer')),
          matching: find.text('Selesaikan Pengerjaan Fisik'),
        ),
        findsOneWidget,
      );
      expect(find.text('Kelola Sparepart & Material'), findsNothing);
      // Summary card displays labor + parts without platform fee deduction labels
      final summaryHeading = find.textContaining('Ringkasan Pekerjaan Teknisi');
      await tester.scrollUntilVisible(
        summaryHeading,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(summaryHeading, findsOneWidget);
      expect(find.textContaining('Potongan Platform'), findsNothing);

      // Sticky footer stays accessible even while scrolled down
      final finishBtn = find.descendant(
        of: find.byKey(const Key('worker_job_sticky_footer')),
        matching: find.text('Selesaikan Pengerjaan Fisik'),
      );
      await tester.tap(finishBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_finish_summary_field')),
        'Pemasangan MCB selesai rapi',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_test_results_field')),
        'Tegangan stabil 222V',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_voltage_field')),
        '222',
      );
      await tester.enterText(
        find.byKey(const Key('worker_finish_ampere_field')),
        '3.8',
      );
      final afterPhotoChip = find.text('after_unit_normal.jpg');
      await tester.scrollUntilVisible(
        afterPhotoChip,
        -150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(afterPhotoChip);
      await tester.pumpAndSettle();
      await tester.tap(afterPhotoChip);
      await tester.pumpAndSettle();
      final submitFinish = find.text('Kirim Bukti Selesai Pengerjaan');
      await tester.scrollUntilVisible(
        submitFinish,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(submitFinish);
      await tester.pumpAndSettle();
      await tester.tap(submitFinish);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      // Unified optional readings persisted to ServiceOrderModel.proof
      final orderProofParams =
          controller.findJobById('ord-w05')!.proof!.testedParameters;
      expect(orderProofParams.any((p) => p.value == '222 V'), isTrue);
      expect(orderProofParams.any((p) => p.value == '3.8 A'), isTrue);
      expect(find.text('Kelola Sparepart & Material'), findsNothing);

      // Now unpaid -> Laporkan Kendala Pembayaran visible in sticky footer
      final reportPayIssueBtn = find.descendant(
        of: find.byKey(const Key('worker_job_sticky_footer')),
        matching: find.text('Laporkan Kendala Pembayaran'),
      );
      expect(reportPayIssueBtn, findsOneWidget);
      await tester.tap(reportPayIssueBtn);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_issue_description_field')),
        'Pelanggan meminta penundaan QRIS karena koneksi bank gangguan',
      );
      final submitIssue = find.text('Kirim Laporan Kendala');
      await tester.ensureVisible(submitIssue);
      await tester.pumpAndSettle();
      await tester.tap(submitIssue);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      final closedHeadline = find.textContaining(
        'Kunjungan Ditutup — Menunggu Konfirmasi Pelanggan',
      );
      await tester.scrollUntilVisible(
        closedHeadline,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(closedHeadline, findsOneWidget);
    },
  );

  testWidgets(
    'WorkerJobDetailScreen closes paid visit (ord-w09) and renders cleanly at 360px + 1.3x Dark Mode',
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
          home: WorkerJobDetailScreen(jobId: 'ord-w09', controller: controller),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final closeBtn = find.text('Akhiri Kunjungan (Tutup Kunjungan)');
      await tester.ensureVisible(closeBtn);
      await tester.pumpAndSettle();
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();
      final closedHeadline = find.textContaining(
        'Kunjungan Ditutup — Menunggu Konfirmasi Pelanggan',
      );
      await tester.scrollUntilVisible(
        closedHeadline,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(closedHeadline, findsOneWidget);
    },
  );

  testWidgets(
    'WorkerJobDetailScreen supports Trip Delay sheet + banner, proposal-only Follow-Up with Chat CTA, url_launcher tel/wa, & image_picker upload',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final controller = WorkerPortalController();
      addTearDown(controller.dispose);
      addTearDown(() => WorkerPhotoGalleryField.debugImagePickerOverride = null);

      // 1. Report Delay on OTW order (ord-w04)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: WorkerJobDetailScreen(jobId: 'ord-w04', controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      final delayBtn = find.byKey(const Key('worker_report_delay_btn'));
      await tester.scrollUntilVisible(
        delayBtn,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(delayBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: delayBtn, matching: find.byType(InkWell)),
      );
      await tester.pumpAndSettle();
      expect(find.byType(WorkerReportDelaySheet), findsOneWidget);

      await tester.tap(find.byKey(const Key('worker_delay_chip_30')));
      await tester.tap(find.text('Macet parah'));
      await tester.pumpAndSettle();
      final submitDelay = find.byKey(const Key('worker_delay_submit_btn'));
      await tester.ensureVisible(submitDelay);
      await tester.tap(
        find.descendant(of: submitDelay, matching: find.byType(InkWell)),
      );
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      await tester.pumpAndSettle();

      expect(controller.findJobById('ord-w04')?.delayMinutes, 30);
      expect(controller.findJobById('ord-w04')?.delayReason, 'Macet parah');
      expect(find.byKey(const Key('worker_active_delay_banner')), findsOneWidget);
      expect(
        find.textContaining('Terlambat +30 menit — Alasan: Macet parah'),
        findsOneWidget,
      );

      // 2. Proposal-only Follow-Up Draft Sheet with custom part & Chat Pelanggan CTA
      var chatTriggered = false;
      WorkerFollowUpProposal? proposalResult;
      final ordW12 = controller.findJobById('ord-w12')!;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  proposalResult = await WorkerFollowUpDraftSheet.show(
                    ctx,
                    order: ordW12,
                    draft: ordW12.followUpDraft,
                    onChatCustomer: () => chatTriggered = true,
                  );
                },
                child: const Text('Open FollowUp'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open FollowUp'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('worker_followup_notes_field')),
        'Perlu ganti overload relay 3 phase',
      );
      final customPartField = find.byKey(
        const Key('worker_followup_custom_part_field'),
      );
      await tester.scrollUntilVisible(
        customPartField,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(customPartField);
      await tester.pumpAndSettle();
      await tester.enterText(customPartField, 'Kabel Kontrol 3x1.5');
      final addPartBtn = find.byKey(const Key('worker_followup_add_part_btn'));
      await tester.ensureVisible(addPartBtn);
      await tester.pumpAndSettle();
      await tester.tap(addPartBtn);
      await tester.pumpAndSettle();
      final submitFollowUp = find.byKey(const Key('worker_followup_submit_btn'));
      await tester.scrollUntilVisible(
        submitFollowUp,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(submitFollowUp);
      await tester.pumpAndSettle();
      await tester.tap(submitFollowUp);
      await tester.pumpAndSettle();

      expect(proposalResult, isNotNull);
      expect(proposalResult!.notes, 'Perlu ganti overload relay 3 phase');
      expect(proposalResult!.recommendedParts, contains('Kabel Kontrol 3x1.5'));

      await tester.tap(find.text('Open FollowUp'));
      await tester.pumpAndSettle();
      final chatFollowUpBtn = find.byKey(const Key('worker_followup_chat_btn'));
      await tester.scrollUntilVisible(
        chatFollowUpBtn,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(chatFollowUpBtn);
      await tester.pumpAndSettle();
      await tester.tap(chatFollowUpBtn);
      await tester.pumpAndSettle();
      expect(chatTriggered, isTrue);

      // 3. url_launcher tel: & https://wa.me/ in WorkerCustomerLocationCard
      final launchedUris = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: WorkerCustomerLocationCard(
                order: ordW12.copyWith(customerPhone: '0812-3456-7890'),
                urlLauncher: (uri) async {
                  launchedUris.add(uri);
                  return true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Hubungi Pelanggan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('worker_contact_tel_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();

      await tester.tap(find.text('Hubungi Pelanggan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('worker_contact_wa_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();

      expect(launchedUris.length, 2);
      expect(launchedUris[0].toString(), 'tel:081234567890');
      expect(launchedUris[1].toString(), 'https://wa.me/6281234567890');

      // 4. image_picker override upload inside WorkerDiagnosisSheet
      WorkerPhotoGalleryField.debugImagePickerOverride = (source) async => (
        bytes: const <int>[10, 20, 30],
        name: 'kompresor_rusak.jpg',
      );
      final uploadedUrls = <String>[];
      final ordW05 = controller.findJobById('ord-w05')!;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () => WorkerDiagnosisSheet.show(
                  ctx,
                  order: ordW05,
                  onUploadPhoto: (bytes, name, purpose) async {
                    uploadedUrls.add('$purpose:$name:${bytes.length}');
                    return 'https://cdn.servio.test/worker_media/$name';
                  },
                ),
                child: const Text('Open Diag Upload'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Diag Upload'));
      await tester.pumpAndSettle();
      final addPhotoBtn = find.byKey(const Key('diag_add_photo_button'));
      await tester.ensureVisible(addPhotoBtn);
      await tester.tap(addPhotoBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('photo_source_camera_btn')));
      await tester.pumpAndSettle();
      FloatingToast.dismiss();
      expect(uploadedUrls, ['DIAGNOSIS:kompresor_rusak.jpg:3']);
    },
  );
}
