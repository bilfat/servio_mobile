import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_ai_diagnosis.dart';
import '../../../features/ai_diagnosis/models/ai_diagnosis_models.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

/// Mini interactive AI symptom sandbox & promo highlight card (`CUST-01`).
class AiPromoSandboxCard extends StatefulWidget {
  const AiPromoSandboxCard({
    super.key,
    required this.onOpenFullAi,
    this.onViewMatchingServices,
  });

  final ValueChanged<String?> onOpenFullAi;
  final ValueChanged<AiStructuredDiagnosis>? onViewMatchingServices;

  @override
  State<AiPromoSandboxCard> createState() => _AiPromoSandboxCardState();
}

class _AiPromoSandboxCardState extends State<AiPromoSandboxCard> {
  final TextEditingController _queryController = TextEditingController();
  String? _selectedChip;
  AiStructuredDiagnosis? _diagnosis;

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _analyzeText(String rawQuery) {
    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _diagnosis = MockAiDiagnosis.analyzeSymptom(trimmed);
    });
  }

  void _onChipTap(String chip) {
    _queryController.text = chip;
    setState(() {
      _selectedChip = chip;
      _diagnosis = MockAiDiagnosis.analyzeSymptom(chip);
    });
  }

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
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: const [
              StatusBadge(
                label: 'Smart Discovery AI',
                icon: PhosphorIconsFill.sparkle,
                tone: StatusBadgeTone.secondary,
                compact: true,
              ),
              StatusBadge(
                label: 'Promo Uji AI · Diskon Rp 25rb',
                icon: PhosphorIconsFill.tag,
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Bingung rusaknya apa? Cek keluhan sekarang',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Ketik gejala atau pilih keluhan cepat untuk estimasi analisa awal sebelum ke Tanya AI.',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: MockAiDiagnosis.quickSymptomChips
                .map(
                  (chip) => _QuickSymptomPill(
                    label: chip,
                    selected: _selectedChip == chip,
                    onTap: () => _onChipTap(chip),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ServioTextField(
                  controller: _queryController,
                  hint: 'Tulis keluhan perangkat...',
                  textInputAction: TextInputAction.search,
                  onChanged: (_) {
                    if (_selectedChip != null) {
                      setState(() => _selectedChip = null);
                    }
                  },
                  onFieldSubmitted: _analyzeText,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ServioButton.primary(
                label: 'Analisa',
                isExpanded: false,
                onPressed: () => _analyzeText(_queryController.text),
              ),
            ],
          ),
          if (_diagnosis != null) ...[
            const SizedBox(height: AppSpacing.md),
            _InlineDiagnosisPreview(
              diagnosis: _diagnosis!,
              onViewMatchingServices: widget.onViewMatchingServices != null
                  ? () => widget.onViewMatchingServices!(_diagnosis!)
                  : null,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioButton.outline(
            label: 'Buka Tanya AI',
            icon: PhosphorIconsRegular.sparkle,
            onPressed: () {
              final text = _queryController.text.trim();
              widget.onOpenFullAi(text.isEmpty ? null : text);
            },
          ),
        ],
      ),
    );
  }
}

class _QuickSymptomPill extends StatelessWidget {
  const _QuickSymptomPill({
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
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.sky : colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.caption.copyWith(
                  color: selected ? colors.primaryBright : colors.textPrimary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InlineDiagnosisPreview extends StatelessWidget {
  const _InlineDiagnosisPreview({
    required this.diagnosis,
    this.onViewMatchingServices,
  });

  final AiStructuredDiagnosis diagnosis;
  final VoidCallback? onViewMatchingServices;

  StatusBadgeTone _urgencyTone(AiDiagnosisUrgency urgency) => switch (urgency) {
        AiDiagnosisUrgency.high => StatusBadgeTone.error,
        AiDiagnosisUrgency.medium => StatusBadgeTone.warning,
        AiDiagnosisUrgency.routine => StatusBadgeTone.info,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: diagnosis.urgency.label,
                tone: _urgencyTone(diagnosis.urgency),
                compact: true,
              ),
              Text(
                diagnosis.deviceCategory,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            diagnosis.summary,
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          if (diagnosis.estimatedPriceLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Estimasi biaya: ${diagnosis.estimatedPriceLabel}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (diagnosis.safetyWarning != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              diagnosis.safetyWarning!,
              style: textTheme.caption.copyWith(
                color: colors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (onViewMatchingServices != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              key: const ValueKey('ai_sandbox_matching_services_btn'),
              label: 'Lihat Jasa Cocok',
              icon: PhosphorIconsRegular.wrench,
              isExpanded: false,
              onPressed: onViewMatchingServices,
            ),
          ],
        ],
      ),
    );
  }
}
