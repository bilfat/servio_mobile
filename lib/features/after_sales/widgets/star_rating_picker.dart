import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Interactive 1–5 star rating row with 48dp+ touch targets (`CUST-26`).
class StarRatingPicker extends StatelessWidget {
  const StarRatingPicker({
    super.key,
    required this.label,
    required this.rating,
    this.onChanged,
    this.readOnly = false,
  });

  final String label;
  final int rating;
  final ValueChanged<int>? onChanged;
  final bool readOnly;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: 0,
          children: [
            for (var star = 1; star <= 5; star++)
              IconButton(
                onPressed: readOnly || onChanged == null
                    ? null
                    : () => onChanged!(star),
                tooltip: '$star bintang untuk $label',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: Icon(
                  star <= rating
                      ? PhosphorIconsFill.star
                      : PhosphorIconsRegular.star,
                  size: 26,
                  color: star <= rating ? colors.warning : colors.textDisabled,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
