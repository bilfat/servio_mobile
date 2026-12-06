import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_button.dart';

/// Sticky bottom bar for [CartScreen] with `Pilih Semua`, grand subtotal, and Checkout CTA.
class CartStickySummaryBar extends StatelessWidget {
  const CartStickySummaryBar({
    super.key,
    required this.isAllSelected,
    required this.selectedCount,
    required this.selectedSubtotal,
    required this.onToggleSelectAll,
    required this.onCheckout,
  });

  final bool isAllSelected;
  final int selectedCount;
  final int selectedSubtotal;
  final ValueChanged<bool> onToggleSelectAll;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final canCheckout = selectedCount > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Material(
                  type: MaterialType.transparency,
                  borderRadius: AppRadius.inputAll,
                  child: InkWell(
                    onTap: () => onToggleSelectAll(!isAllSelected),
                    borderRadius: AppRadius.inputAll,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: Checkbox(
                              key: const ValueKey('cart_select_all_checkbox'),
                              value: isAllSelected,
                              onChanged: (value) =>
                                  onToggleSelectAll(value ?? false),
                              activeColor: colors.primaryBright,
                              checkColor: ServioColorTokens.onPrimary,
                              side: BorderSide(color: colors.border, width: 1.5),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.padded,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(right: AppSpacing.sm),
                            child: Text(
                              'Pilih Semua',
                              style: textTheme.bodyPrimary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$selectedCount item dipilih',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: colors.textSecondary),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.formatIdr(selectedSubtotal),
                      style: AppTypography.tabularStyle(
                        textTheme.h3.copyWith(color: colors.primaryBright),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.primary(
            label: 'Checkout ($selectedCount)',
            useBrandGradient: canCheckout,
            onPressed: canCheckout ? onCheckout : null,
          ),
        ],
      ),
    );
  }
}
