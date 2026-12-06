import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// 24-hour unit dropdown (`Jam 00-23` / `Menit 00-59`) for Booking Step 3.
class WizardTimeUnitDropdown extends StatelessWidget {
  const WizardTimeUnitDropdown({
    super.key,
    required this.dropdownKey,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final Key dropdownKey;
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return DropdownButtonFormField<String>(
      key: dropdownKey,
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: AppRadius.inputAll),
      ),
      items: options
          .map(
            (opt) => DropdownMenuItem<String>(
              value: opt,
              child: Text(
                opt,
                style: AppTypography.tabularStyle(
                  textTheme.bodyPrimary.copyWith(color: colors.textPrimary),
                ),
              ),
            ),
          )
          .toList(growable: false),
      onChanged: (picked) {
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Selectable `SEKARANG` / `NANTI` mode card for Booking Step 3.
class WizardScheduleModeCard extends StatelessWidget {
  const WizardScheduleModeCard({
    super.key,
    required this.cardKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Key cardKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: AppRadius.cardAll,
        child: Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? colors.primary : colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? ServioColorTokens.onPrimary
                      : colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                selected
                    ? PhosphorIconsFill.radioButton
                    : PhosphorIconsRegular.circle,
                size: 20,
                color: selected ? colors.primaryBright : colors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 48dp+ quick time slot pill (`08:00`..`20:00`) for Booking Step 3.
class WizardTimeSlotChip extends StatelessWidget {
  const WizardTimeSlotChip({
    super.key,
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 72),
      child: Material(
        color: selected ? colors.primary : colors.surfaceCard,
        borderRadius: AppRadius.inputAll,
        child: InkWell(
          key: chipKey,
          onTap: onTap,
          borderRadius: AppRadius.inputAll,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: selected ? colors.primary : colors.border,
              ),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.tabularStyle(
                textTheme.bodySecondary.copyWith(
                  color: selected
                      ? ServioColorTokens.onPrimary
                      : colors.textPrimary,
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
