import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'status_badge.dart';

/// Semantic scene variant for [ServioPhotoPreviewArt].
enum ServioPhotoArtKind {
  pod,
  product,
  before,
  after,
  damage,
  work,
}

/// Stylized vector illustration photo card driven purely by [ServioColorTokens],
/// automatically rendering `Image.network` when [label] is an HTTP(S) or `/storage/` URL.
class ServioPhotoPreviewArt extends StatelessWidget {
  const ServioPhotoPreviewArt({
    super.key,
    required this.label,
    required this.kind,
    this.badgeText,
    this.height = 96,
    this.showFooterLabel = false,
    this.baseUrlOverride,
  });

  final String label;
  final ServioPhotoArtKind kind;
  final String? badgeText;
  final double height;
  final bool showFooterLabel;
  final String? baseUrlOverride;

  /// Resolves [rawLabel] to an absolute HTTP(S) URL if it represents remote media, else `null`.
  static String? resolveNetworkUrl(
    String rawLabel, {
    String? baseUrlOverride,
  }) {
    final trimmed = rawLabel.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/storage/') || trimmed.startsWith('/api/')) {
      final base =
          baseUrlOverride ??
          ((lower.contains('/avatars/') || lower.contains('/profile'))
              ? ApiConfig.identityBaseUrl
              : (lower.contains('/chat/') ||
                    lower.contains('chat-media') ||
                    lower.contains('chat_media'))
              ? ApiConfig.chatBaseUrl
              : ApiConfig.orderJasaBaseUrl);
      return ApiConfig.resolveMediaUrl(trimmed, baseUrl: base);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (kind) {
      ServioPhotoArtKind.pod => StatusBadgeTone.success,
      ServioPhotoArtKind.product => StatusBadgeTone.primary,
      ServioPhotoArtKind.after => StatusBadgeTone.success,
      ServioPhotoArtKind.before => StatusBadgeTone.warning,
      ServioPhotoArtKind.damage => StatusBadgeTone.error,
      ServioPhotoArtKind.work => StatusBadgeTone.primary,
    };
    final palette = StatusBadge.resolveToneColors(colors, tone);
    final seed = label.codeUnits.fold<int>(0, (sum, c) => sum + c);
    final networkUrl = resolveNetworkUrl(
      label,
      baseUrlOverride: baseUrlOverride,
    );

    final vectorBackdrop = CustomPaint(
      painter: _PhotoScenePainter(
        accent: palette.foreground,
        surfaceTint: colors.surfaceCard,
        border: colors.border,
        kind: kind,
        seed: seed,
      ),
      child: const SizedBox.expand(),
    );

    final overlayContent = Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (badgeText != null)
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceCard.withValues(alpha: 0.92),
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: palette.foreground.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                badgeText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.tabularStyle(
                  textTheme.microLabel.copyWith(
                    color: palette.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            )
          else
            const SizedBox.shrink(),
          if (showFooterLabel)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceCard.withValues(alpha: 0.9),
                borderRadius: AppRadius.xsAll,
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    _iconForKind(kind),
                    size: 13,
                    color: palette.foreground,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.microLabel.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: AppRadius.inputAll,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              palette.background,
              colors.surfaceSoft,
            ],
          ),
          borderRadius: AppRadius.inputAll,
          border: Border.all(
            color: palette.foreground.withValues(alpha: 0.28),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (networkUrl != null)
              Image.network(
                networkUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                height: height,
                errorBuilder: (_, _, _) => vectorBackdrop,
              )
            else
              vectorBackdrop,
            overlayContent,
          ],
        ),
      ),
    );
  }

  static IconData _iconForKind(ServioPhotoArtKind kind) => switch (kind) {
    ServioPhotoArtKind.pod => PhosphorIconsFill.package,
    ServioPhotoArtKind.product => PhosphorIconsFill.package,
    ServioPhotoArtKind.before => PhosphorIconsFill.wrench,
    ServioPhotoArtKind.after => PhosphorIconsFill.sparkle,
    ServioPhotoArtKind.damage => PhosphorIconsFill.warningCircle,
    ServioPhotoArtKind.work => PhosphorIconsFill.toolbox,
  };
}

class _PhotoScenePainter extends CustomPainter {
  const _PhotoScenePainter({
    required this.accent,
    required this.surfaceTint,
    required this.border,
    required this.kind,
    required this.seed,
  });

  final Color accent;
  final Color surfaceTint;
  final Color border;
  final ServioPhotoArtKind kind;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final gridPaint = Paint()
      ..color = border.withValues(alpha: 0.4)
      ..strokeWidth = 0.9;
    for (var i = 1; i < 4; i++) {
      final y = size.height * (i / 4);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = 1; i < 5; i++) {
      final x = size.width * (i / 5);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    // Soft ambient backdrop circles
    final shift = (seed % 3) * 0.08;
    canvas.drawCircle(
      Offset(size.width * (0.76 - shift), size.height * 0.34),
      size.shortestSide * 0.34,
      Paint()..color = accent.withValues(alpha: 0.12),
    );
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.72),
      size.shortestSide * 0.22,
      Paint()..color = surfaceTint.withValues(alpha: 0.55),
    );

    // Stylized subject silhouette in center
    final cx = size.width * 0.52;
    final cy = size.height * 0.50;
    final boxW = size.shortestSide * 0.44;
    final boxH = size.shortestSide * 0.32;
    final subjectRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy), width: boxW, height: boxH),
      const Radius.circular(8),
    );
    canvas.drawRRect(
      subjectRect,
      Paint()..color = surfaceTint.withValues(alpha: 0.85),
    );
    canvas.drawRRect(
      subjectRect,
      Paint()
        ..color = accent.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    if (kind == ServioPhotoArtKind.pod || kind == ServioPhotoArtKind.product) {
      // Package tape & seal ribbon
      canvas.drawLine(
        Offset(cx - boxW * 0.45, cy - boxH * 0.08),
        Offset(cx + boxW * 0.45, cy - boxH * 0.08),
        Paint()
          ..color = accent.withValues(alpha: 0.5)
          ..strokeWidth = 2.0,
      );
      canvas.drawCircle(
        Offset(cx + boxW * 0.24, cy + boxH * 0.16),
        boxH * 0.18,
        Paint()..color = accent.withValues(alpha: 0.8),
      );
    } else if (kind == ServioPhotoArtKind.after) {
      // Cooling airflow arcs
      final wavePaint = Paint()
        ..color = accent.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (var i = -1; i <= 1; i++) {
        final offsetX = cx + i * (boxW * 0.22);
        final path = Path()
          ..moveTo(offsetX, cy + boxH * 0.05)
          ..quadraticBezierTo(
            offsetX + 5,
            cy + boxH * 0.22,
            offsetX,
            cy + boxH * 0.36,
          );
        canvas.drawPath(path, wavePaint);
      }
    } else {
      // Diagnostic / inspection gauge bar
      canvas.drawLine(
        Offset(cx - boxW * 0.28, cy + boxH * 0.12),
        Offset(cx + boxW * 0.28, cy - boxH * 0.12),
        Paint()
          ..color = accent.withValues(alpha: 0.7)
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        Offset(cx, cy),
        boxH * 0.12,
        Paint()..color = accent.withValues(alpha: 0.7),
      );
    }

    // Viewfinder corner reticle brackets
    final reticlePaint = Paint()
      ..color = accent.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const inset = 10.0;
    const arm = 8.0;
    // Top-right bracket
    canvas.drawPath(
      Path()
        ..moveTo(size.width - inset - arm, inset)
        ..lineTo(size.width - inset, inset)
        ..lineTo(size.width - inset, inset + arm),
      reticlePaint,
    );
    // Bottom-left bracket
    canvas.drawPath(
      Path()
        ..moveTo(inset, size.height - inset - arm)
        ..lineTo(inset, size.height - inset)
        ..lineTo(inset + arm, size.height - inset),
      reticlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _PhotoScenePainter oldDelegate) {
    return oldDelegate.accent != accent ||
        oldDelegate.kind != kind ||
        oldDelegate.seed != seed;
  }
}
