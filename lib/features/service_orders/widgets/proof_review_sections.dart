import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_models.dart';
import 'work_proof_card.dart';

/// 48dp+ tall filter pill for `Semua | Before | After`.
class ProofFilterPill extends StatelessWidget {
  const ProofFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 80),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surfaceCard,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: selected ? colors.primary : colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: textTheme.bodySecondary.copyWith(
                  color: selected ? ServioColorTokens.onPrimary : colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Before/After visual comparison card list.
class ProofComparisonGalleryCard extends StatelessWidget {
  const ProofComparisonGalleryCard({
    super.key,
    required this.beforeLabels,
    required this.afterLabels,
  });

  final List<String> beforeLabels;
  final List<String> afterLabels;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Perbandingan Visual Before – After', style: textTheme.h3.copyWith(color: colors.textPrimary)),
          const SizedBox(height: AppSpacing.md),
          for (final label in beforeLabels)
            _VisualComparisonTile(stageTag: 'BEFORE', fileName: label, tone: StatusBadgeTone.warning),
          for (final label in afterLabels)
            _VisualComparisonTile(stageTag: 'AFTER', fileName: label, tone: StatusBadgeTone.success),
        ],
      ),
    );
  }
}

class _VisualComparisonTile extends StatelessWidget {
  const _VisualComparisonTile({
    required this.stageTag,
    required this.fileName,
    required this.tone,
  });

  final String stageTag;
  final String fileName;
  final StatusBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: () => showProofPhotoPreviewSheet(context, stageTag: stageTag, fileName: fileName),
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: ServioPhotoPreviewArt(
                      label: fileName,
                      kind: stageTag == 'AFTER'
                          ? ServioPhotoArtKind.after
                          : ServioPhotoArtKind.before,
                      height: 48,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusBadge(label: stageTag, tone: tone, compact: true),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          fileName,
                          style: textTheme.bodySecondary.copyWith(color: colors.textPrimary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  Icon(PhosphorIconsRegular.magnifyingGlassPlus, size: 18, color: colors.textMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tested parameters verification table (`parameter`, `value`, `standard`, `passed`).
class ProofTestedParametersCard extends StatelessWidget {
  const ProofTestedParametersCard({super.key, required this.parameters});

  final List<ProofTestedParameter> parameters;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tabel Parameter Hasil Uji',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final param in parameters)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: colors.border),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    param.passed
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsFill.warningCircle,
                    size: 18,
                    color: param.passed ? colors.success : colors.warning,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          param.parameter,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Standar: ${param.standard}',
                          style: textTheme.caption.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    param.value,
                    style: AppTypography.tabularStyle(
                      textTheme.bodySecondary.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Technician SOP K3 & quality checklist card.
class ProofSopChecklistCard extends StatelessWidget {
  const ProofSopChecklistCard({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Checklist SOP K3 & Kualitas',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    PhosphorIconsFill.checkSquare,
                    size: 18,
                    color: colors.success,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      item,
                      style: textTheme.bodySecondary.copyWith(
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
  }
}

/// Bottom sheet form validating bound `revisionNotes >= 5` characters.
class RevisionNotesSheet extends StatefulWidget {
  const RevisionNotesSheet({super.key, required this.initialText});

  final String initialText;

  @override
  State<RevisionNotesSheet> createState() => _RevisionNotesSheetState();
}

class _RevisionNotesSheetState extends State<RevisionNotesSheet> {
  late final TextEditingController _notesController;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _notesController.text.trim();
    if (trimmed.length < 5) {
      setState(() => _errorText = 'Catatan revisi minimal 5 karakter.');
      return;
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          controller: _notesController,
          label: 'Catatan Revisi Bukti',
          hint: 'Contoh: Mohon foto ulang tekanan freon setelah uji 15 menit.',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) {
              setState(() => _errorText = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Kirim Permintaan Revisi',
          icon: PhosphorIconsRegular.paperPlaneTilt,
          onPressed: _submit,
        ),
      ],
    );
  }
}
