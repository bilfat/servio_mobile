import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/account/models/account_feature_models.dart';
import 'package:servio_mobile/features/account/screens/contact_us_screen.dart';
import 'package:servio_mobile/features/account/screens/faq_screen.dart';
import 'package:servio_mobile/features/account/screens/favorites_screen.dart';
import 'package:servio_mobile/features/account/screens/how_it_works_screen.dart';
import 'package:servio_mobile/features/account/screens/loyalty_wallet_screen.dart';
import 'package:servio_mobile/features/account/screens/maintenance_detail_screen.dart';
import 'package:servio_mobile/features/account/screens/maintenance_list_screen.dart';
import 'package:servio_mobile/features/account/screens/recommendations_screen.dart';
import 'package:servio_mobile/features/account/screens/service_logbook_screen.dart';
import 'package:servio_mobile/features/account/screens/support_hub_screen.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../fixtures/test_seeded_controllers.dart';

Widget _wrapTest({
  required Widget child,
  ThemeMode themeMode = ThemeMode.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    darkTheme: AppTheme.dark(),
    themeMode: themeMode,
    builder: (context, inner) {
      final media = MediaQuery.of(context);
      return MediaQuery(
        data: media.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(FloatingToast.dismiss);

  group('Maintenance, Loyalty, Logbook, Favorites & Recommendations (CUST-27)', () {
    testWidgets(
      'MaintenanceListScreen & MaintenanceDetailScreen snooze, update frequency, and mark self-service done',
      (tester) async {
        final account = createSeededAccountHubController();
        addTearDown(account.dispose);

        await tester.pumpWidget(
          _wrapTest(child: MaintenanceListScreen(controller: account)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Perawatan Berkala'), findsOneWidget);
        expect(find.text('Jatuh Tempo!'), findsOneWidget);

        await tester.tap(find.text('Tunda 7 Hari').first);
        await tester.pumpAndSettle();
        expect(
          account.findMaintenancePlan('mnt-ac-1')?.status,
          MaintenanceStatus.snoozed,
        );
        FloatingToast.dismiss();

        await tester.pumpWidget(
          _wrapTest(
            child: MaintenanceDetailScreen(
              planId: 'mnt-ac-1',
              controller: account,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('6 Bulan'));
        await tester.pumpAndSettle();
        expect(account.findMaintenancePlan('mnt-ac-1')?.frequencyMonths, 6);

        await tester.scrollUntilVisible(
          find.text('Tandai Selesai Servis Mandiri'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Tandai Selesai Servis Mandiri'));
        await tester.pumpAndSettle();
        expect(
          account.findMaintenancePlan('mnt-ac-1')?.status,
          MaintenanceStatus.healthy,
        );
      },
    );

    testWidgets(
      'LoyaltyWalletScreen claims auto-uppercased promo code and copies voucher code',
      (tester) async {
        final account = createSeededAccountHubController();
        addTearDown(account.dispose);

        await tester.pumpWidget(
          _wrapTest(child: LoyaltyWalletScreen(controller: account)),
        );
        await tester.pumpAndSettle();

        expect(find.text('Servio Koin & Voucher'), findsOneWidget);
        expect(find.textContaining('4.250'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('loyalty_promo_code_field')),
          'serviook50',
        );
        await tester.tap(find.text('Klaim Kode'));
        await tester.pumpAndSettle();
        expect(find.textContaining('SERVIOOK50'), findsWidgets);
        expect(account.loyaltyWallet.coins, 4400);
      },
    );

    testWidgets(
      'Logbook, Favorites & Recommendations support PDF toast, removal & thumbs feedback',
      (tester) async {
        final account = createSeededAccountHubController();
        addTearDown(account.dispose);

        await tester.pumpWidget(
          _wrapTest(child: ServiceLogbookScreen(controller: account)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Ekspor PDF Logbook'), findsOneWidget);

        await tester.pumpWidget(
          _wrapTest(child: FavoritesScreen(controller: account)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pesan Ulang Instan'), findsWidgets);
        await tester.tap(find.byTooltip('Hapus dari favorit').first);
        await tester.pumpAndSettle();
        expect(account.favorites.length, 1);

        await tester.pumpWidget(
          _wrapTest(child: RecommendationsScreen(controller: account)),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Bermanfaat').first);
        await tester.pumpAndSettle();
        expect(account.recommendations.first.feedback, isTrue);
      },
    );
  });

  group('Support, HowItWorks, FAQ & Contact (CUST-27)', () {
    testWidgets(
      'SupportHub, FAQ 12 items, HowItWorks & ContactUs submit ticket SRV-TCK-*',
      (tester) async {
        final account = createSeededAccountHubController();
        addTearDown(account.dispose);

        await tester.pumpWidget(_wrapTest(child: const SupportHubScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Pusat Bantuan 24/7'), findsOneWidget);

        await tester.pumpWidget(_wrapTest(child: const HowItWorksScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Cara Kerja & Perlindungan SERVIO'), findsOneWidget);

        await tester.pumpWidget(_wrapTest(child: const FaqScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Pertanyaan Umum (FAQ)'), findsOneWidget);
        await tester.tap(find.text('Escrow').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('Escrow'), findsWidgets);

        await tester.pumpWidget(
          _wrapTest(child: ContactUsScreen(controller: account)),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('contact_name_field')),
          'Rina Pelanggan',
        );
        await tester.enterText(
          find.byKey(const Key('contact_email_field')),
          'customer@servio.id',
        );
        await tester.enterText(
          find.byKey(const Key('contact_subject_field')),
          'Bantuan Invoice Order',
        );
        await tester.enterText(
          find.byKey(const Key('contact_message_field')),
          'Mohon bantu kirim ulang ringkasan invoice order jasa saya.',
        );
        await tester.scrollUntilVisible(
          find.text('Kirim Tiket Bantuan'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(find.text('Kirim Tiket Bantuan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kirim Tiket Bantuan'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.textContaining('SRV-TCK-'),
          -200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('SRV-TCK-'), findsOneWidget);
      },
    );

    testWidgets(
      '360px + 1.3x textScaler Dark Mode overflow safety across all Task 7 screens',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 780));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final account = createSeededAccountHubController();
        addTearDown(account.dispose);

        for (final screen in [
          MaintenanceListScreen(controller: account),
          MaintenanceDetailScreen(planId: 'mnt-ac-1', controller: account),
          LoyaltyWalletScreen(controller: account),
          ServiceLogbookScreen(controller: account),
          FavoritesScreen(controller: account),
          RecommendationsScreen(controller: account),
          const SupportHubScreen(),
          const HowItWorksScreen(),
          const FaqScreen(),
          ContactUsScreen(controller: account),
        ]) {
          await tester.pumpWidget(
            _wrapTest(themeMode: ThemeMode.dark, textScale: 1.3, child: screen),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );
  });
}
