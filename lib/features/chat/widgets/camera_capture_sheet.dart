import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Pure-Flutter simulated camera capture modal with front/back lens switch & retake (`CUST-23`).
class CameraCaptureSheet extends StatefulWidget {
  const CameraCaptureSheet({super.key});

  static Future<String?> show(BuildContext context) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Kamera Langsung',
      subtitle: 'Ambil foto unit, kode kerusakan, atau dokumen pendukung',
      child: const CameraCaptureSheet(),
    );
  }

  @override
  State<CameraCaptureSheet> createState() => _CameraCaptureSheetState();
}

class _CameraCaptureSheetState extends State<CameraCaptureSheet> {
  bool _isFrontCamera = false;
  String? _capturedLabel;

  void _capture() {
    final lens = _isFrontCamera ? 'depan' : 'belakang';
    final ts = DateTime.now().millisecondsSinceEpoch % 10000;
    setState(() {
      _capturedLabel = 'kamera_${lens}_$ts.jpg';
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final lensLabel = _isFrontCamera ? 'Kamera Depan' : 'Kamera Belakang';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 200,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(
                    label: lensLabel,
                    tone: StatusBadgeTone.info,
                    compact: true,
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      _isFrontCamera = !_isFrontCamera;
                      _capturedLabel = null;
                    }),
                    tooltip: 'Ganti Kamera',
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    icon: Icon(
                      PhosphorIconsRegular.cameraRotate,
                      size: 22,
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
              Icon(
                _capturedLabel != null
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsRegular.aperture,
                size: 56,
                color: _capturedLabel != null
                    ? colors.success
                    : colors.primaryBright,
              ),
              Text(
                _capturedLabel ?? 'Siap mengambil foto ($lensLabel)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_capturedLabel == null)
          ServioButton.primary(
            label: 'Ambil Foto',
            icon: PhosphorIconsBold.camera,
            onPressed: _capture,
          )
        else ...[
          ServioButton.primary(
            label: 'Gunakan Foto',
            icon: PhosphorIconsBold.paperPlaneRight,
            onPressed: () => Navigator.of(context).pop(_capturedLabel),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Foto Ulang',
            icon: PhosphorIconsRegular.arrowCounterClockwise,
            onPressed: () => setState(() => _capturedLabel = null),
          ),
        ],
      ],
    );
  }
}
