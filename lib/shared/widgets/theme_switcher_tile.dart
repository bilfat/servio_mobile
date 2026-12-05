import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/theme_controller.dart';
import 'glass_container.dart';

/// 3-mode theme switcher tile (`Ikuti Sistem`, `Terang`, `Gelap`) for Profile & Settings.
class ThemeSwitcherTile extends StatelessWidget {
  const ThemeSwitcherTile({
    super.key,
    required this.controller,
  });

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final mode = controller.themeMode;
        return GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.palette,
                    size: 20,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Tampilan Aplikasi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.servioText.h3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _ThemeOptionChip(
                    label: 'Ikuti Sistem',
                    icon: PhosphorIconsRegular.deviceMobile,
                    selected: mode == ThemeMode.system,
                    onTap: () => _selectMode(ThemeMode.system),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _ThemeOptionChip(
                    label: 'Terang',
                    icon: PhosphorIconsRegular.sun,
                    selected: mode == ThemeMode.light,
                    onTap: () => _selectMode(ThemeMode.light),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _ThemeOptionChip(
                    label: 'Gelap',
                    icon: PhosphorIconsRegular.moon,
                    selected: mode == ThemeMode.dark,
                    onTap: () => _selectMode(ThemeMode.dark),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  void _selectMode(ThemeMode mode) {
    AppMotion.selectionHaptic();
    controller.setThemeMode(mode);
  }
}

class _ThemeOptionChip extends StatelessWidget {
  const _ThemeOptionChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.easeFast,
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: selected ? colors.skyLight : colors.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(
                  color: selected ? colors.primaryBright : colors.border,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected
                        ? colors.primaryBright
                        : colors.textSecondary,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.servioText.microLabel.copyWith(
                      color: selected
                          ? colors.primaryBright
                          : colors.textSecondary,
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
