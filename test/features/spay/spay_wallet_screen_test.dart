import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/shared/widgets/servio_button.dart';
import 'package:servio_mobile/features/spay/controllers/spay_wallet_controller.dart';
import 'package:servio_mobile/features/spay/models/spay_models.dart';
import 'package:servio_mobile/features/spay/screens/spay_wallet_screen.dart';
import 'package:servio_mobile/features/spay/widgets/add_bank_account_sheet.dart';
import 'package:servio_mobile/features/spay/widgets/refund_detail_sheet.dart';
import 'package:servio_mobile/features/spay/widgets/spay_withdraw_sheet.dart';
import '../../fixtures/test_seeded_controllers.dart';

Widget _buildTestApp({
  required SPayWalletController controller,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, child) {
      final data = MediaQuery.of(context);
      return MediaQuery(
        data: data.copyWith(textScaler: TextScaler.linear(textScale)),
        child: child ?? const SizedBox.shrink(),
      );
    },
    home: SPayWalletScreen(controller: controller),
  );
}

void main() {
  group('SPayWalletScreen (CUST-21)', () {
    testWidgets(
      'displays REFUND_ONLY disclaimer, logo, 3 KPIs, eye mask, and zero Top-Up UI',
      (tester) async {
        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(_buildTestApp(controller: controller));
        await tester.pumpAndSettle();

        expect(find.textContaining('hanya menerima'), findsOneWidget);
        expect(find.text('REFUND ONLY'), findsOneWidget);
        expect(find.bySemanticsLabel('Logo S-Pay'), findsOneWidget);

        // Zero Top-Up or Checkout Pay capability
        expect(find.textContaining('Top Up'), findsNothing);
        expect(find.textContaining('Top-Up'), findsNothing);
        expect(find.textContaining('Isi Saldo'), findsNothing);
        expect(find.textContaining('Bayar Checkout'), findsNothing);

        // Hero & 3 KPIs
        expect(find.text('Rp 285.000'), findsWidgets);
        expect(find.text('Saldo Tersedia'), findsOneWidget);
        expect(find.text('Refund Diproses'), findsOneWidget);
        expect(find.text('Rp 150.000'), findsOneWidget);
        expect(find.text('Sedang Ditarik'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsWidgets);

        // Eye mask toggles visibility
        await tester.tap(find.byTooltip('Sembunyikan saldo'));
        await tester.pumpAndSettle();
        expect(find.text('Rp ••••••'), findsOneWidget);
        expect(find.byTooltip('Tampilkan saldo'), findsOneWidget);

        await tester.tap(find.byTooltip('Tampilkan saldo'));
        await tester.pumpAndSettle();
        expect(find.text('Rp 285.000'), findsWidgets);
      },
    );

    testWidgets(
      'disables Tarik ke Rekening Bank when available balance is below Rp 20.000',
      (tester) async {
        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);
        // Bring available balance down to Rp 15.000 (< Rp 20.000 minimum)
        controller.submitWithdrawal(amount: 270000, bankId: 'bnk-bca-1');

        await tester.pumpWidget(_buildTestApp(controller: controller));
        await tester.pumpAndSettle();

        expect(find.text('Rp 15.000'), findsWidgets);
        expect(find.textContaining('Minimal penarikan Rp 20.000'), findsOneWidget);

        final buttonFinder = find.widgetWithText(
          ServioButton,
          'Tarik ke Rekening Bank',
        );
        expect(buttonFinder, findsOneWidget);
        expect(tester.widget<ServioButton>(buttonFinder).onPressed, isNull);
      },
    );

    testWidgets(
      'switches across 4 tabs, opens RefundDetailSheet, adds digits-only bank, and verifies demo bank',
      (tester) async {
        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(_buildTestApp(controller: controller));
        await tester.pumpAndSettle();

        // Tab 0: Riwayat Refund -> tap item -> RefundDetailSheet
        expect(find.textContaining('RFN-2026-0102'), findsOneWidget);
        final firstRefundFinder = find.text('Pembatalan Order #PRD-2026-206');
        await tester.ensureVisible(firstRefundFinder);
        await tester.tap(firstRefundFinder);
        await tester.pumpAndSettle();

        expect(find.byType(RefundDetailSheet), findsOneWidget);
        expect(
          find.text('Dana Rp 130.000 dikreditkan penuh ke saldo S-Pay Refund'),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Tab 1: Riwayat Mutasi Saldo
        await tester.ensureVisible(find.textContaining('Riwayat Mutasi'));
        await tester.tap(find.textContaining('Riwayat Mutasi'));
        await tester.pumpAndSettle();
        expect(find.text('+Rp 130.000'), findsOneWidget);
        expect(find.text('-Rp 50.000'), findsOneWidget);

        // Tab 2: Rekening Bank -> add bank + verify demo
        await tester.ensureVisible(find.textContaining('Rekening Bank ('));
        await tester.tap(find.textContaining('Rekening Bank ('));
        await tester.pumpAndSettle();
        expect(find.textContaining('5420817890'.substring(6)), findsWidgets);

        await tester.ensureVisible(find.text('Tambah Rekening'));
        await tester.tap(find.text('Tambah Rekening'));
        await tester.pumpAndSettle();
        expect(find.byType(AddBankAccountSheet), findsOneWidget);

        // Verify all 7 supported banks are selectable chips
        for (final bank in SupportedBank.values) {
          expect(find.text(bank.shortName), findsWidgets);
        }
        await tester.tap(find.text(SupportedBank.bri.shortName).last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('spay_bank_account_number_field')),
          '1234abc56789',
        );
        await tester.enterText(
          find.byKey(const Key('spay_bank_holder_field')),
          'Siti Aminah',
        );
        await tester.pumpAndSettle();

        // DigitsOnly strips 'abc'
        final accountField = tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const Key('spay_bank_account_number_field')),
            matching: find.byType(TextField),
          ),
        );
        expect(accountField.controller?.text, '123456789');

        await tester.tap(find.text('Simpan Rekening'));
        await tester.pumpAndSettle();
        expect(find.byType(AddBankAccountSheet), findsNothing);
        expect(find.text('Siti Aminah'), findsOneWidget);

        // Let FloatingToast auto-dismiss
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Verify newly added pending BRI account
        await tester.ensureVisible(find.text('Verifikasi (Demo)').first);
        await tester.tap(find.text('Verifikasi (Demo)').first);
        await tester.pumpAndSettle();
        expect(controller.verifiedBanks.length, 2);

        // Let FloatingToast auto-dismiss
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();

        // Tab 3: Riwayat Pencairan
        await tester.ensureVisible(find.textContaining('Pencairan ('));
        await tester.tap(find.textContaining('Pencairan ('));
        await tester.pumpAndSettle();
        expect(find.text('WDL-2026-0102'), findsOneWidget);
        expect(find.text('WDL-2026-0101'), findsOneWidget);
      },
    );

    testWidgets(
      'executes 2-stage SPayWithdrawSheet (50rb chip -> BI-FAST quote -> submit) and updates ledger',
      (tester) async {
        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(_buildTestApp(controller: controller));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Tarik ke Rekening Bank'));
        await tester.pumpAndSettle();
        expect(find.byType(SPayWithdrawSheet), findsOneWidget);

        // Select 50rb quick preset
        await tester.ensureVisible(find.text('50rb'));
        await tester.tap(find.text('50rb'));
        await tester.pumpAndSettle();
        expect(find.text('Gratis (Rp 0)'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsWidgets);

        // Stage 1 -> Stage 2 confirmation
        await tester.ensureVisible(find.text('Lanjut Konfirmasi'));
        await tester.tap(find.text('Lanjut Konfirmasi'));
        await tester.pumpAndSettle();
        expect(find.text('Konfirmasi Penarikan'), findsOneWidget);
        expect(find.text('BI-FAST Instant'), findsOneWidget);

        // Stage 2 submit -> Processing -> Struk Resmi -> Done
        await tester.ensureVisible(find.text('Ajukan Pencairan'));
        await tester.tap(find.text('Ajukan Pencairan'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();
        expect(find.text('Struk Resmi Pencairan Dana'), findsOneWidget);

        await tester.ensureVisible(find.text('Selesai & Kembali'));
        await tester.tap(find.text('Selesai & Kembali'));
        await tester.pumpAndSettle();
        expect(find.byType(SPayWithdrawSheet), findsNothing);

        expect(controller.availableBalance, 235000);
        expect(controller.withdrawalLocked, 100000);
        expect(find.text('Rp 235.000'), findsWidgets);
        expect(find.text('Rp 100.000'), findsWidgets);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across screen and all sheets',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final controller = createSeededSPayWalletController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          _buildTestApp(
            controller: controller,
            themeMode: ThemeMode.dark,
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        // Open RefundDetailSheet
        final refundFinder = find.text('Pembatalan Order #PRD-2026-206');
        await tester.ensureVisible(refundFinder);
        await tester.tap(refundFinder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Open SPayWithdrawSheet Stage 1 & Stage 2
        await tester.ensureVisible(find.text('Tarik ke Rekening Bank'));
        await tester.tap(find.text('Tarik ke Rekening Bank'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.ensureVisible(find.text('Tarik Semua'));
        await tester.tap(find.text('Tarik Semua'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Lanjut Konfirmasi'));
        await tester.tap(find.text('Lanjut Konfirmasi'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip('Tutup'));
        await tester.pumpAndSettle();

        // Open AddBankAccountSheet
        await tester.ensureVisible(find.textContaining('Rekening Bank ('));
        await tester.tap(find.textContaining('Rekening Bank ('));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Tambah Rekening'));
        await tester.tap(find.text('Tambah Rekening'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
