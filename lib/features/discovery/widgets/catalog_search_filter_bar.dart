import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Search field with the filter trigger inline on its trailing edge.
///
/// Used by the service and product catalogs so the filter button sits beside
/// the search bar (shrinking the field) instead of owning a row below it.
class CatalogSearchFilterBar extends StatelessWidget {
  const CatalogSearchFilterBar({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
    required this.onOpenFilter,
    required this.activeFilterCount,
    required this.filterSemanticLabel,
    this.filtersActive = false,
    this.filterButtonKey,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  /// Opens the catalog filter bottom sheet.
  final VoidCallback onOpenFilter;

  /// Number of currently active filter criteria (drives the badge).
  final int activeFilterCount;

  /// Whether any filter criterion is active (drives the accent state).
  final bool filtersActive;

  /// Accessibility label for the filter button.
  final String filterSemanticLabel;

  /// Optional key for the filter trigger (stable test/widget handle).
  final Key? filterButtonKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final accent = context.isDarkMode ? colors.primaryBright : colors.primary;

    return Row(
      children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            onChanged: onChanged,
            style: context.servioText.bodyPrimary.copyWith(
              color: colors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: context.servioText.bodySecondary.copyWith(
                color: colors.textMuted,
              ),
              prefixIcon: Icon(
                PhosphorIconsRegular.magnifyingGlass,
                size: 18,
                color: colors.textSecondary,
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 44,
                minHeight: 44,
              ),
              suffixIcon: controller.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: onClear,
                      tooltip: 'Hapus pencarian',
                      constraints: const BoxConstraints(
                        minWidth: 44,
                        minHeight: 44,
                      ),
                      icon: Icon(
                        PhosphorIconsRegular.x,
                        size: 16,
                        color: colors.textSecondary,
                      ),
                    ),
              filled: true,
              fillColor: colors.surfaceCard,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.input),
                borderSide: BorderSide(color: colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.input),
                borderSide: BorderSide(color: colors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.input),
                borderSide: BorderSide(color: accent, width: 1.4),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _FilterTrigger(
          key: filterButtonKey,
          onTap: onOpenFilter,
          active: filtersActive,
          count: activeFilterCount,
          semanticLabel: filterSemanticLabel,
        ),
      ],
    );
  }
}

/// Square icon button that opens the filter sheet, with an active count badge.
class _FilterTrigger extends StatelessWidget {
  const _FilterTrigger({
    super.key,
    required this.onTap,
    required this.active,
    required this.count,
    required this.semanticLabel,
  });

  final VoidCallback onTap;
  final bool active;
  final int count;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final accent = context.isDarkMode ? colors.primaryBright : colors.primary;
    final fill = active
        ? accent.withValues(alpha: context.isDarkMode ? 0.22 : 0.10)
        : colors.surfaceCard;
    final stroke = active ? accent.withValues(alpha: 0.55) : colors.border;

    return Semantics(
      button: true,
      label: semanticLabel,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Material(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.input),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.input),
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(color: stroke),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    PhosphorIconsRegular.slidersHorizontal,
                    size: 20,
                    color: active ? accent : colors.textPrimary,
                  ),
                  if (count > 0)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        constraints: const BoxConstraints(minWidth: 16),
                        decoration: BoxDecoration(
                          color: colors.secondary,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          count > 9 ? '9+' : '$count',
                          textAlign: TextAlign.center,
                          style: context.servioText.microLabel.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 9,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
