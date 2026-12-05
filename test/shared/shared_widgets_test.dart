import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:servio_mobile/core/theme/app_colors.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/core/theme/theme_controller.dart';
import 'package:servio_mobile/shared/layouts/customer_shell_scaffold.dart';
import 'package:servio_mobile/shared/layouts/focused_page_scaffold.dart';
import 'package:servio_mobile/shared/layouts/worker_shell_scaffold.dart';
import 'package:servio_mobile/shared/widgets/countdown_timer_pill.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/glass_container.dart';
import 'package:servio_mobile/shared/widgets/servio_bottom_sheet.dart';
import 'package:servio_mobile/shared/widgets/servio_button.dart';
import 'package:servio_mobile/shared/widgets/servio_text_field.dart';
import 'package:servio_mobile/shared/widgets/shopee_top_header.dart';
import 'package:servio_mobile/shared/widgets/status_badge.dart';
import 'package:servio_mobile/shared/widgets/telegram_bottom_bar.dart';
import 'package:servio_mobile/shared/widgets/theme_switcher_tile.dart';
import 'package:servio_mobile/shared/widgets/worker_top_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ServioButton variants render and trigger callbacks', (
    tester,
  ) async {
    int taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              ServioButton.primary(
                label: 'Masuk',
                onPressed: () => taps++,
              ),
              ServioButton.secondary(
                label: 'Promo',
                onPressed: () => taps++,
              ),
              ServioButton.outline(
                label: 'Batal',
                onPressed: () => taps++,
              ),
              ServioButton.workerHighContrast(
                label: 'Terima Tugas',
                onPressed: () => taps++,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Masuk'));
    await tester.tap(find.text('Promo'));
    await tester.tap(find.text('Batal'));
    await tester.tap(find.text('Terima Tugas'));
    await tester.pumpAndSettle();

    expect(taps, 4);
  });

  testWidgets('ServioTextField toggles password obscurity', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ServioTextField(
              controller: controller,
              label: 'Password',
              hint: 'Masukkan password',
              obscureText: true,
              enableObscureToggle: true,
            ),
          ),
        ),
      ),
    );

    EditableText editable = tester.widget(find.byType(EditableText));
    expect(editable.obscureText, isTrue);

    await tester.tap(find.byIcon(PhosphorIconsRegular.eye));
    await tester.pumpAndSettle();

    editable = tester.widget(find.byType(EditableText));
    expect(editable.obscureText, isFalse);
  });

  testWidgets('StatusBadge, CountdownTimerPill, and GlassContainer render', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: Column(
            children: [
              GlassContainer(
                tier: GlassTier.frosted,
                child: Text('Frosted Card'),
              ),
              StatusBadge(
                label: 'Terverifikasi',
                tone: StatusBadgeTone.success,
              ),
              CountdownTimerPill(
                remainingSeconds: 125,
                prefixLabel: 'Batas bayar',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Frosted Card'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Batas bayar 02:05'), findsOneWidget);
  });

  testWidgets('FloatingToast and ServioBottomSheet show and dismiss cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () => FloatingToast.show(
                    context,
                    message: 'Berhasil disimpan',
                    type: ToastType.success,
                  ),
                  child: const Text('Toast'),
                ),
                ElevatedButton(
                  onPressed: () => ServioBottomSheet.show<void>(
                    context,
                    title: 'Pilih Lokasi',
                    child: const Text('Konten Sheet'),
                  ),
                  child: const Text('Sheet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Toast'));
    await tester.pump();
    expect(find.text('Berhasil disimpan'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Berhasil disimpan'), findsNothing);

    await tester.tap(find.text('Sheet'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih Lokasi'), findsOneWidget);
    expect(find.text('Konten Sheet'), findsOneWidget);
  });

  testWidgets('ThemeSwitcherTile updates ThemeController', (tester) async {
    final controller = ThemeController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ThemeSwitcherTile(controller: controller),
        ),
      ),
    );

    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();
    expect(controller.themeMode, ThemeMode.dark);
  });

  testWidgets(
    'ShopeeTopHeader and WorkerTopHeader render without overflow at 360px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                ShopeeTopHeader(
                  locationLabel:
                      'Jakarta Selatan, Kebayoran Baru (GPS Aktif)',
                  cartCount: 2,
                  chatUnreadCount: 3,
                  onSearchTap: () {},
                  onAiCameraTap: () {},
                  onCartTap: () {},
                  onChatTap: () {},
                  onLocationTap: () {},
                ),
                WorkerTopHeader(
                  workerName: 'Ahmad Teknisi Lapangan Senior',
                  orgName: 'PT Servio Mandiri Teknik Nusantara',
                  employeeId: 'WRK-001',
                  isOnline: true,
                  notifCount: 2,
                  onToggleOnline: () {},
                  onNotifTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Siap Bertugas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ShopeeTopHeader location button meets >= 48x48dp touch target without overflow at 360px and 1.3x scale',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: Scaffold(
            body: ShopeeTopHeader(
              locationLabel: 'Jakarta Selatan, Kebayoran Baru (GPS Aktif)',
              cartCount: 2,
              chatUnreadCount: 3,
              onSearchTap: () {},
              onAiCameraTap: () {},
              onCartTap: () {},
              onChatTap: () {},
              onLocationTap: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final locationInkWell = find.ancestor(
        of: find.text('Jakarta Selatan, Kebayoran Baru (GPS Aktif)'),
        matching: find.byType(InkWell),
      );
      expect(locationInkWell, findsOneWidget);
      final locationSize = tester.getSize(locationInkWell);
      expect(locationSize.width, greaterThanOrEqualTo(48));
      expect(locationSize.height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CustomerShellScaffold, WorkerShellScaffold, and FocusedPageScaffold render',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: CustomerShellScaffold(
            currentIndex: 0,
            onTabTap: (_) {},
            body: const Center(child: Text('Customer Body')),
          ),
        ),
      );
      expect(find.text('Customer Body'), findsOneWidget);
      expect(find.text('Beranda'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WorkerShellScaffold(
            currentIndex: 0,
            onTabTap: (_) {},
            body: const Center(child: Text('Worker Body')),
          ),
        ),
      );
      expect(find.text('Worker Body'), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const FocusedPageScaffold(
            title: 'Detail Pesanan',
            body: Center(child: Text('Focused Body')),
          ),
        ),
      );
      expect(find.text('Detail Pesanan'), findsOneWidget);
      expect(find.text('Focused Body'), findsOneWidget);
    },
  );

  testWidgets(
    'ServioButton.workerHighContrast selects high-contrast foreground for warning and dark success tones',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Column(
              children: [
                ServioButton.workerHighContrast(
                  label: 'Primary Worker',
                  workerTone: WorkerButtonTone.primary,
                  onPressed: () {},
                ),
                ServioButton.workerHighContrast(
                  label: 'Success Worker',
                  workerTone: WorkerButtonTone.success,
                  onPressed: () {},
                ),
                ServioButton.workerHighContrast(
                  label: 'Warning Worker',
                  workerTone: WorkerButtonTone.warning,
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      );

      final primaryText = tester.widget<Text>(find.text('Primary Worker'));
      final successText = tester.widget<Text>(find.text('Success Worker'));
      final warningText = tester.widget<Text>(find.text('Warning Worker'));

      expect(primaryText.style?.color, ServioColorTokens.onPrimary);
      expect(successText.style?.color, ServioColorTokens.light.textPrimary);
      expect(warningText.style?.color, ServioColorTokens.light.textPrimary);
    },
  );

  testWidgets(
    'FloatingToast guards against double-tap and cancels exit timer on dispose',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => FloatingToast.show(
                  context,
                  message: 'Tap twice test',
                  type: ToastType.info,
                ),
                child: const Text('Show Toast'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Tap twice test'), findsOneWidget);

      await tester.tap(find.text('Tap twice test'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Tap twice test'), warnIfMissed: false);

      // Unmount mid-exit animation; _exitTimer & _autoDismissTimer must be cancelled cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CustomerShellScaffold and WorkerShellScaffold clear FAB above TelegramBottomBar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: CustomerShellScaffold(
            currentIndex: 0,
            onTabTap: (_) {},
            floatingActionButton: FloatingActionButton(
              onPressed: () {},
              child: const Icon(PhosphorIconsRegular.plus),
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );

      final customerFabRect = tester.getRect(find.byType(FloatingActionButton));
      final customerBarRect = tester.getRect(find.byType(TelegramBottomBar));
      expect(customerFabRect.bottom, lessThanOrEqualTo(customerBarRect.top));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: WorkerShellScaffold(
            currentIndex: 0,
            onTabTap: (_) {},
            floatingActionButton: FloatingActionButton(
              onPressed: () {},
              child: const Icon(PhosphorIconsRegular.plus),
            ),
            body: const SizedBox.expand(),
          ),
        ),
      );

      final workerFabRect = tester.getRect(find.byType(FloatingActionButton));
      final workerBarRect = tester.getRect(find.byType(TelegramBottomBar));
      expect(workerFabRect.bottom, lessThanOrEqualTo(workerBarRect.top));
    },
  );
}
