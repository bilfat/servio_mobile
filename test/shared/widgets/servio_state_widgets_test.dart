import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:servio_mobile/core/theme/app_radius.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/shared/widgets/empty_state_view.dart';
import 'package:servio_mobile/shared/widgets/error_state_view.dart';
import 'package:servio_mobile/shared/widgets/servio_count_badge.dart';
import 'package:servio_mobile/shared/widgets/shimmer_skeleton.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('ServioCountBadge handles zero, numeric, 99+ cap, and dot mode', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Row(
            children: [
              ServioCountBadge(count: 0),
              ServioCountBadge(count: 0, showDot: true),
              ServioCountBadge(count: 7),
              ServioCountBadge(count: 120),
            ],
          ),
        ),
      ),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('99+'), findsOneWidget);
    expect(find.byType(ServioCountBadge), findsNWidgets(4));
  });

  testWidgets('EmptyStateView renders title, message, icon, and optional action', (
    tester,
  ) async {
    var tapped = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: EmptyStateView(
            title: 'Layanan Tidak Ditemukan',
            message: 'Coba ubah kata kunci atau pilih lokasi lain.',
            icon: PhosphorIconsRegular.magnifyingGlass,
            actionLabel: 'Reset Filter',
            onAction: () => tapped++,
          ),
        ),
      ),
    );

    expect(find.text('Layanan Tidak Ditemukan'), findsOneWidget);
    expect(find.text('Coba ubah kata kunci atau pilih lokasi lain.'), findsOneWidget);
    await tester.tap(find.text('Reset Filter'));
    await tester.pumpAndSettle();
    expect(tapped, 1);
  });

  testWidgets('ErrorStateView renders in Dark Mode and invokes onRetry', (
    tester,
  ) async {
    var retried = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ErrorStateView(
            title: 'Gagal Memuat Data',
            message: 'Terjadi gangguan sementara pada jaringan.',
            onRetry: () => retried++,
          ),
        ),
      ),
    );

    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(retried, 1);
  });

  testWidgets('ShimmerSkeleton renders cleanly with custom size and radius', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: ShimmerSkeleton(
            width: 160,
            height: 24,
            borderRadius: AppRadius.card,
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 250));
    final size = tester.getSize(find.byType(ShimmerSkeleton));
    expect(size.width, 160);
    expect(size.height, 24);
    expect(tester.takeException(), isNull);
  });
}
