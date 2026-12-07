import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/discovery/models/service_model.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/booking_wizard_state.dart';
import 'wizard_step1_dropzone.dart';
import 'wizard_step1_sheets.dart';

/// Step 1 of Booking Wizard: Service summary/switcher, unit brand, complaint, & UploadDropzone (`CUST-11`).
class WizardStep1Issue extends StatelessWidget {
  const WizardStep1Issue({
    super.key,
    required this.state,
    required this.brandController,
    required this.issueController,
    required this.onSelectService,
    required this.onBrandChanged,
    required this.onIssueChanged,
    required this.onAddAttachment,
    required this.onRemoveAttachment,
    this.attachmentError,
  });

  final BookingWizardState state;
  final TextEditingController brandController;
  final TextEditingController issueController;
  final ValueChanged<ServiceItemModel> onSelectService;
  final ValueChanged<String> onBrandChanged;
  final ValueChanged<String> onIssueChanged;
  final ValueChanged<BookingAttachment> onAddAttachment;
  final ValueChanged<String> onRemoveAttachment;
  final String? attachmentError;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ServiceSummaryCard(
          service: state.selectedService,
          onPickService: () => _openServicePicker(context),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioTextField(
          key: const ValueKey('wizard_brand_field'),
          controller: brandController,
          label: 'Merek / Tipe Unit *',
          hint: 'Contoh: Daikin Split 1 PK / LG Inverter',
          helperText: 'Minimal 2 karakter',
          prefixIcon: PhosphorIconsRegular.tag,
          textInputAction: TextInputAction.next,
          onChanged: onBrandChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const ValueKey('wizard_issue_field'),
          controller: issueController,
          label: 'Detail Keluhan *',
          hint: 'Jelaskan kendala unit, suara aneh, atau bagian yang perlu dicek...',
          helperText: 'Minimal 5 karakter agar teknisi siap membawa alat',
          maxLines: 3,
          textInputAction: TextInputAction.newline,
          onChanged: onIssueChanged,
        ),
        const SizedBox(height: AppSpacing.lg),
        SimulatedUploadDropzone(
          attachments: state.attachments,
          attachmentError: attachmentError,
          onAddQuickPhoto: () {
            final nextIdx = state.attachments.length + 1;
            final isPng = nextIdx.isEven;
            onAddAttachment(
              BookingAttachment(
                id: 'att-${DateTime.now().microsecondsSinceEpoch}-$nextIdx',
                fileName: isPng
                    ? 'foto_label_$nextIdx.png'
                    : 'foto_keluhan_$nextIdx.jpg',
                mimeType: isPng ? 'image/png' : 'image/jpeg',
                sizeBytes: 2400000,
              ),
            );
          },
          onAddQuickVideo: () {
            final nextIdx = state.attachments.length + 1;
            onAddAttachment(
              BookingAttachment(
                id: 'att-vid-${DateTime.now().microsecondsSinceEpoch}-$nextIdx',
                fileName: 'video_unit_$nextIdx.mp4',
                mimeType: 'video/mp4',
                sizeBytes: 6500000,
              ),
            );
          },
          onOpenPickerSheet: () => _openSimulatedMediaPicker(context),
          onRemoveAttachment: onRemoveAttachment,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Format didukung: JPEG, PNG, MP4 • Maksimal ${BookingWizardState.maxAttachments} file (10 MB/file).',
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }

  Future<void> _openServicePicker(BuildContext context) async {
    final picked = await ServioBottomSheet.show<ServiceItemModel>(
      context,
      title: 'Pilih Layanan Jasa',
      subtitle: 'Tentukan layanan teknisi yang Anda butuhkan',
      child: ServicePickerSheetContent(
        selectedServiceId: state.selectedServiceId,
        availableServices: state.catalogServices,
        onPicked: (item) => Navigator.of(context).pop(item),
      ),
    );
    if (picked != null) {
      onSelectService(picked);
    }
  }

  Future<void> _openSimulatedMediaPicker(BuildContext context) async {
    final picked = await ServioBottomSheet.show<BookingAttachment>(
      context,
      title: 'Pilih File Media (Simulasi)',
      subtitle: 'Maksimal 5 lampiran dengan ukuran maksimal 10 MB per file',
      child: MediaSampleSheetContent(
        onPicked: (file) => Navigator.of(context).pop(file),
      ),
    );
    if (picked != null) {
      onAddAttachment(picked);
    }
  }
}

class _ServiceSummaryCard extends StatelessWidget {
  const _ServiceSummaryCard({
    required this.service,
    required this.onPickService,
  });

  final ServiceItemModel? service;
  final VoidCallback onPickService;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: service == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Belum Ada Layanan Terpilih',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Pilih layanan teknisi terlebih dahulu untuk memulai pemesanan.',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  key: const ValueKey('wizard_pick_service_btn'),
                  label: 'Pilih Layanan',
                  icon: PhosphorIconsRegular.wrench,
                  onPressed: onPickService,
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: colors.skyLight,
                        borderRadius: AppRadius.inputAll,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        PhosphorIconsFill.wrench,
                        size: 20,
                        color: colors.primaryBright,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            service!.title,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${service!.providerName} • ${service!.providerCity}',
                            style: textTheme.bodySecondary.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: service!.surveyFee == 0
                          ? 'Gratis Survei'
                          : 'Survei ${CurrencyFormatter.formatIdr(service!.surveyFee)}',
                      tone: service!.surveyFee == 0
                          ? StatusBadgeTone.success
                          : StatusBadgeTone.info,
                      compact: true,
                    ),
                    Text(
                      'Estimasi ${CurrencyFormatter.formatIdr(service!.minPrice)} - ${CurrencyFormatter.formatIdr(service!.maxPrice)}',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.outline(
                  key: const ValueKey('wizard_change_service_btn'),
                  label: 'Ganti Layanan',
                  icon: PhosphorIconsRegular.arrowsLeftRight,
                  onPressed: onPickService,
                ),
              ],
            ),
    );
  }
}
