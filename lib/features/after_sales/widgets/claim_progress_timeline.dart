import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/after_sales_models.dart';

/// Interactive horizontal timeline where tapping a node shows actor, timestamp, and notes (`CUST-24`).
class ClaimProgressTimeline extends StatefulWidget {
  const ClaimProgressTimeline({super.key, required this.steps});

  final List<ClaimTimelineStep> steps;

  @override
  State<ClaimProgressTimeline> createState() => _ClaimProgressTimelineState();
}

class _ClaimProgressTimelineState extends State<ClaimProgressTimeline> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    final activeIdx = widget.steps.indexWhere((s) => s.isCurrent);
    _selectedIndex = activeIdx >= 0 ? activeIdx : 0;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) return const SizedBox.shrink();
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final clampedIndex = _selectedIndex.clamp(0, widget.steps.length - 1);
    final selected = widget.steps[clampedIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < widget.steps.length; i++) ...[
                _TimelineStepPill(
                  index: i + 1,
                  step: widget.steps[i],
                  isSelected: i == clampedIndex,
                  onTap: () => setState(() => _selectedIndex = i),
                ),
                if (i < widget.steps.length - 1)
                  Container(
                    width: 20,
                    height: 2,
                    color: widget.steps[i].isCompleted
                        ? colors.success
                        : colors.border,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.sky.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Text(
                      selected.title,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      selected.timestampLabel,
                      style: textTheme.microLabel.copyWith(
                        color: colors.primaryBright,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Aktor: ${selected.actorLabel}',
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                selected.note,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TimelineStepPill extends StatelessWidget {
  const _TimelineStepPill({
    required this.index,
    required this.step,
    required this.isSelected,
    required this.onTap,
  });

  final int index;
  final ClaimTimelineStep step;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final bg = isSelected
        ? colors.primary
        : (step.isCompleted ? colors.successSubtle : colors.surfaceSoft);
    final fg = isSelected
        ? ServioColorTokens.onPrimary
        : (step.isCompleted ? colors.success : colors.textSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isSelected
                ? colors.primary
                : (step.isCurrent ? colors.primaryBright : colors.border),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              step.isCompleted
                  ? PhosphorIconsFill.checkCircle
                  : PhosphorIconsRegular.circle,
              size: 16,
              color: fg,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$index. ${step.title}',
              style: textTheme.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
