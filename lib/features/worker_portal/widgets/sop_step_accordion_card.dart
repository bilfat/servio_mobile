import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_models.dart';

/// Expandable SOP Step Accordion Card inside `/worker/guide` (`WORK-05`).
class SopStepAccordionCard extends StatelessWidget {
  const SopStepAccordionCard({
    super.key,
    required this.step,
    required this.expanded,
    required this.onToggle,
  });

  final WorkerSopStepModel step;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: AppRadius.cardAll,
            child: Row(
              children: [
                StatusBadge(
                  label: '${step.stepNumber}',
                  tone: StatusBadgeTone.primary,
                  compact: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      Text(
                        step.stageCode,
                        style: textTheme.microLabel.copyWith(
                          color: colors.primaryBright,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded
                      ? PhosphorIconsRegular.caretUp
                      : PhosphorIconsRegular.caretDown,
                  size: 18,
                  color: colors.textMuted,
                ),
              ],
            ),
          ),
          if (expanded) ...[
            Divider(height: AppSpacing.md, color: colors.border),
            _DetailRow(label: 'Tujuan', value: step.purpose),
            _DetailRow(label: 'Konteks Wajib', value: step.requiredContext),
            if (step.exampleContext.isNotEmpty) ...[
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Simulasi Konteks Order Nyata',
                      style: textTheme.microLabel.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    for (final entry in step.exampleContext.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '${entry.key}: ${entry.value}',
                          style: textTheme.caption.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            _DetailRow(label: 'Contoh Nyata', value: step.realExample),
            _DetailRow(
              label: 'Aturan Mutlak SOP',
              value: step.absoluteRule,
              highlightWarning: true,
            ),
            if (step.specialSopRules.isNotEmpty)
              _DetailRow(
                label: 'Aturan Khusus',
                value: step.specialSopRules.map((r) => '• $r').join('\n'),
                highlightWarning: true,
              ),
            _DetailRow(
              label: 'Tindakan Teknisi',
              value: step.actions.map((a) => '• $a').join('\n'),
            ),
            _DetailRow(
              label: 'Larangan Khusus',
              value: step.prohibitions.map((p) => '• $p').join('\n'),
            ),
            _DetailRow(
              label: 'Tombol Dashboard',
              value: step.dashboardActionLabel,
            ),
            _DetailRow(label: 'Langkah Berikutnya', value: step.nextStepHint),
            if (step.aftermath.isNotEmpty)
              _DetailRow(label: 'Dampak Sistem (Aftermath)', value: step.aftermath),
            _DetailRow(label: 'Tips Teknisi Ahli', value: step.expertTip),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlightWarning = false,
  });

  final String label;
  final String value;
  final bool highlightWarning;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.microLabel.copyWith(
              color: highlightWarning ? colors.warning : colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}

