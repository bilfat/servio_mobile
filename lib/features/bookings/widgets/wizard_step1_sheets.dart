import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_services.dart';
import '../../../features/discovery/models/service_model.dart';
import '../models/booking_wizard_state.dart';

/// Service list body inside the fallback service picker bottom sheet.
class ServicePickerSheetContent extends StatelessWidget {
  const ServicePickerSheetContent({
    super.key,
    required this.selectedServiceId,
    required this.onPicked,
    this.availableServices,
  });

  final String? selectedServiceId;
  final ValueChanged<ServiceItemModel> onPicked;
  final List<ServiceItemModel>? availableServices;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final services = availableServices ?? MockServices.all;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in services) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              onTap: () => onPicked(item),
              borderRadius: AppRadius.cardAll,
              child: Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: item.id == selectedServiceId
                      ? colors.skyLight
                      : colors.surfaceCard,
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(
                    color: item.id == selectedServiceId
                        ? colors.primaryBright
                        : colors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.bodyPrimary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${item.providerName} • ${item.providerCity}',
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Icon(
                      item.id == selectedServiceId
                          ? PhosphorIconsFill.checkCircle
                          : PhosphorIconsRegular.caretRight,
                      size: 20,
                      color: item.id == selectedServiceId
                          ? colors.primaryBright
                          : colors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

/// Sample media options body inside the simulated file picker sheet.
class MediaSampleSheetContent extends StatelessWidget {
  const MediaSampleSheetContent({super.key, required this.onPicked});

  final ValueChanged<BookingAttachment> onPicked;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final ts = DateTime.now().microsecondsSinceEpoch;
    final samples = <({Key key, BookingAttachment file, String badge})>[
      (
        key: const ValueKey('wizard_sample_jpeg_item'),
        file: BookingAttachment(
          id: 'sample-jpg-$ts',
          fileName: 'foto_unit_indoor.jpg',
          mimeType: 'image/jpeg',
          sizeBytes: 2516582,
        ),
        badge: '2.4 MB • JPEG',
      ),
      (
        key: const ValueKey('wizard_sample_png_item'),
        file: BookingAttachment(
          id: 'sample-png-$ts',
          fileName: 'foto_kode_error.png',
          mimeType: 'image/png',
          sizeBytes: 1887436,
        ),
        badge: '1.8 MB • PNG',
      ),
      (
        key: const ValueKey('wizard_sample_mp4_item'),
        file: BookingAttachment(
          id: 'sample-mp4-$ts',
          fileName: 'video_suara_kompresor.mp4',
          mimeType: 'video/mp4',
          sizeBytes: 6815744,
        ),
        badge: '6.5 MB • MP4',
      ),
      (
        key: const ValueKey('wizard_sample_oversize_item'),
        file: BookingAttachment(
          id: 'sample-big-$ts',
          fileName: 'video_hd_besar.mp4',
          mimeType: 'video/mp4',
          sizeBytes: 12582912,
        ),
        badge: '12.0 MB • Melebihi 10 MB',
      ),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final sample in samples) ...[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              key: sample.key,
              onTap: () => onPicked(sample.file),
              borderRadius: AppRadius.cardAll,
              child: Container(
                width: double.infinity,
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color:
                      sample.file.sizeBytes >
                          BookingWizardState.maxAttachmentBytes
                      ? colors.errorSubtle
                      : colors.surfaceCard,
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(
                    color:
                        sample.file.sizeBytes >
                            BookingWizardState.maxAttachmentBytes
                        ? colors.error
                        : colors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      sample.file.isVideo
                          ? PhosphorIconsFill.videoCamera
                          : PhosphorIconsFill.image,
                      size: 20,
                      color:
                          sample.file.sizeBytes >
                              BookingWizardState.maxAttachmentBytes
                          ? colors.error
                          : colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sample.file.fileName,
                            style: textTheme.bodyPrimary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            sample.badge,
                            style: textTheme.caption.copyWith(
                              color:
                                  sample.file.sizeBytes >
                                      BookingWizardState.maxAttachmentBytes
                                  ? colors.error
                                  : colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
