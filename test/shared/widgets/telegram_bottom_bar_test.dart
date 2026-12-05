import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/shared/widgets/telegram_bottom_bar.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets(
    'TelegramBottomBar renders 5 Customer tabs with badges and switches index',
    (tester) async {
      int selected = 0;
      final items = [
        TelegramNavItem(
          label: 'Beranda',
          icon: PhosphorIconsRegular.house,
          activeIcon: PhosphorIconsFill.house,
        ),
        TelegramNavItem(
          label: 'Tanya AI',
          icon: PhosphorIconsRegular.sparkle,
          activeIcon: PhosphorIconsFill.sparkle,
        ),
        TelegramNavItem(
          label: 'Pesanan',
          icon: PhosphorIconsRegular.receipt,
          activeIcon: PhosphorIconsFill.receipt,
          badgeCount: 2,
        ),
        TelegramNavItem(
          label: 'Notif',
          icon: PhosphorIconsRegular.bell,
          activeIcon: PhosphorIconsFill.bell,
          badgeCount: 12,
        ),
        TelegramNavItem(
          label: 'Akun',
          icon: PhosphorIconsRegular.userCircle,
          activeIcon: PhosphorIconsFill.userCircle,
          showDot: true,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Align(
                alignment: Alignment.bottomCenter,
                child: TelegramBottomBar(
                  items: items,
                  currentIndex: selected,
                  onTap: (i) => setState(() => selected = i),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Tanya AI'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);

      await tester.tap(find.text('Pesanan'));
      await tester.pumpAndSettle();
      expect(selected, 2);
    },
  );

  testWidgets(
    'TelegramBottomBar renders cleanly in Dark Mode with 4 Worker tabs',
    (tester) async {
      final items = [
        TelegramNavItem(
          label: 'Dashboard',
          icon: PhosphorIconsRegular.house,
          activeIcon: PhosphorIconsFill.house,
        ),
        TelegramNavItem(
          label: 'Pekerjaan',
          icon: PhosphorIconsRegular.wrench,
          activeIcon: PhosphorIconsFill.wrench,
          badgeCount: 3,
        ),
        TelegramNavItem(
          label: 'Chat',
          icon: PhosphorIconsRegular.chatCircleText,
          activeIcon: PhosphorIconsFill.chatCircleText,
          badgeCount: 1,
        ),
        TelegramNavItem(
          label: 'Profil',
          icon: PhosphorIconsRegular.userCircle,
          activeIcon: PhosphorIconsFill.userCircle,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: TelegramBottomBar(
                items: items,
                currentIndex: 0,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Pekerjaan'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'TelegramBottomBar fits 5 Customer tabs at 360px width without overflow',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final items = [
        TelegramNavItem(
          label: 'Beranda',
          icon: PhosphorIconsRegular.house,
          activeIcon: PhosphorIconsFill.house,
        ),
        TelegramNavItem(
          label: 'Tanya AI',
          icon: PhosphorIconsRegular.sparkle,
          activeIcon: PhosphorIconsFill.sparkle,
        ),
        TelegramNavItem(
          label: 'Pesanan',
          icon: PhosphorIconsRegular.receipt,
          activeIcon: PhosphorIconsFill.receipt,
          badgeCount: 105,
        ),
        TelegramNavItem(
          label: 'Notif',
          icon: PhosphorIconsRegular.bell,
          activeIcon: PhosphorIconsFill.bell,
          badgeCount: 4,
        ),
        TelegramNavItem(
          label: 'Akun',
          icon: PhosphorIconsRegular.userCircle,
          activeIcon: PhosphorIconsFill.userCircle,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: TelegramBottomBar(
                items: items,
                currentIndex: 1,
                onTap: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('99+'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
