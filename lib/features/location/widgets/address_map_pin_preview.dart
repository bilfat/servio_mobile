import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Interactive simulated map pin preview allowing customers to nudge address coordinates.
class AddressMapPinPreview extends StatelessWidget {
  const AddressMapPinPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.cityLabel,
    required this.onAdjustPin,
  });

  final double latitude;
  final double longitude;
  final String cityLabel;
  final void Function(double nextLat, double nextLng) onAdjustPin;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      key: const ValueKey('address_map_pin_preview'),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            key: const ValueKey('address_map_pin_canvas'),
            onTapDown: (details) {
              // Deterministic small local offset from tap inside 240x88 preview
              final dx = ((details.localPosition.dx - 120) / 120).clamp(-1.0, 1.0);
              final dy = ((details.localPosition.dy - 44) / 44).clamp(-1.0, 1.0);
              final nextLat = double.parse((latitude - dy * 0.004).toStringAsFixed(4));
              final nextLng = double.parse((longitude + dx * 0.004).toStringAsFixed(4));
              onAdjustPin(nextLat, nextLng);
            },
            child: ClipRRect(
              borderRadius: AppRadius.inputAll,
              child: Container(
                height: 88,
                color: colors.skyLight,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MapGridPainter(
                          gridColor: colors.border,
                          roadColor: colors.primaryBright.withValues(alpha: 0.18),
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: colors.surfaceCard,
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.primaryBright, width: 1.5),
                        ),
                        child: Icon(
                          PhosphorIconsFill.mapPin,
                          size: 20,
                          color: colors.primaryBright,
                        ),
                      ),
                    ),
                    Positioned(
                      right: AppSpacing.xs,
                      bottom: AppSpacing.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceCard.withValues(alpha: 0.9),
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          'Ketuk peta untuk geser pin',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.crosshair,
                size: 14,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  cityLabel.isEmpty ? 'Titik Pin Koordinat' : 'Pin di $cityLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}',
                style: AppTypography.tabularStyle(
                  textTheme.microLabel.copyWith(color: colors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  const _MapGridPainter({
    required this.gridColor,
    required this.roadColor,
  });

  final Color gridColor;
  final Color roadColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.45)
      ..strokeWidth = 1;
    final roadPaint = Paint()
      ..color = roadColor
      ..strokeWidth = 5;

    for (var x = 24.0; x < size.width; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var y = 18.0; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    canvas.drawLine(
      Offset(0, size.height * 0.65),
      Offset(size.width, size.height * 0.25),
      roadPaint,
    );
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.65, size.height),
      roadPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _MapGridPainter oldDelegate) {
    return oldDelegate.gridColor != gridColor || oldDelegate.roadColor != roadColor;
  }
}
