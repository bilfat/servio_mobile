import 'package:flutter/material.dart';

import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Deterministic vector QR matrix rendered via [CustomPaint] using only theme tokens (`CUST-13`/`CUST-18`).
class QrMatrixPreview extends StatelessWidget {
  const QrMatrixPreview({
    super.key,
    required this.seed,
    this.size = 132,
    this.caption,
  });

  final String seed;
  final double size;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.primaryBright, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _QrMatrixPainter(
              seed: seed,
              darkColor: colors.textPrimary,
              lightColor: colors.surfaceCard,
              accentColor: colors.primaryBright,
            ),
          ),
          if (caption != null && caption!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              caption!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabularStyle(
                textTheme.microLabel.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter({
    required this.seed,
    required this.darkColor,
    required this.lightColor,
    required this.accentColor,
  });

  final String seed;
  final Color darkColor;
  final Color lightColor;
  final Color accentColor;

  static const int _gridSize = 21;

  bool _inFinder(int r, int c) {
    final topLeft = r < 7 && c < 7;
    final topRight = r < 7 && c >= _gridSize - 7;
    final bottomLeft = r >= _gridSize - 7 && c < 7;
    return topLeft || topRight || bottomLeft;
  }

  bool _isFinderDark(int r, int c) {
    final localR = r >= _gridSize - 7 ? r - (_gridSize - 7) : r;
    final localC = c >= _gridSize - 7 ? c - (_gridSize - 7) : c;
    if (localR == 0 || localR == 6 || localC == 0 || localC == 6) {
      return true;
    }
    if (localR >= 2 && localR <= 4 && localC >= 2 && localC <= 4) {
      return true;
    }
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _gridSize;
    final lightPaint = Paint()..color = lightColor;
    final darkPaint = Paint()..color = darkColor;
    final accentPaint = Paint()..color = accentColor;

    canvas.drawRect(Offset.zero & size, lightPaint);

    final units = seed.codeUnits.isEmpty ? const [83, 69, 82, 86] : seed.codeUnits;
    var hash = 2166136261;
    for (final unit in units) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (var r = 0; r < _gridSize; r++) {
      for (var c = 0; c < _gridSize; c++) {
        final rect = Rect.fromLTWH(
          c * cell,
          r * cell,
          cell * 0.96,
          cell * 0.96,
        );

        if (_inFinder(r, c)) {
          if (_isFinderDark(r, c)) {
            final isCenterDot =
                ((r >= 2 && r <= 4) || (r >= _gridSize - 5 && r <= _gridSize - 3)) &&
                ((c >= 2 && c <= 4) || (c >= _gridSize - 5 && c <= _gridSize - 3));
            canvas.drawRect(rect, isCenterDot ? accentPaint : darkPaint);
          }
          continue;
        }

        // Reserve 1-cell separator border around finders
        final nearTopLeft = r < 8 && c < 8;
        final nearTopRight = r < 8 && c >= _gridSize - 8;
        final nearBottomLeft = r >= _gridSize - 8 && c < 8;
        if (nearTopLeft || nearTopRight || nearBottomLeft) {
          continue;
        }

        // Timing patterns on row 6 and col 6
        if (r == 6 || c == 6) {
          if ((r + c).isEven) {
            canvas.drawRect(rect, darkPaint);
          }
          continue;
        }

        final cellHash =
            (hash ^ ((r + 1) * 73856093) ^ ((c + 1) * 19349663) ^ units[(r + c) % units.length]) &
            0x7fffffff;
        if (cellHash.isEven) {
          canvas.drawRect(rect, darkPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) {
    return oldDelegate.seed != seed ||
        oldDelegate.darkColor != darkColor ||
        oldDelegate.lightColor != lightColor ||
        oldDelegate.accentColor != accentColor;
  }
}
