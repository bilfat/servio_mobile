import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';

/// Pairs catalog cards into equal-height 2-column (`1|1`) rows without unbounded flex errors.
class DiscoveryTwoColumnGrid<T> extends StatelessWidget {
  const DiscoveryTwoColumnGrid({
    super.key,
    required this.entries,
    required this.itemBuilder,
    this.spacing = AppSpacing.md,
  });

  final List<T> entries;
  final Widget Function(T entry) itemBuilder;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final rowCount = (entries.length / 2).ceil();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < rowCount; r++) ...[
          if (r > 0) SizedBox(height: spacing),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: itemBuilder(entries[r * 2])),
                SizedBox(width: spacing),
                Expanded(
                  child: r * 2 + 1 < entries.length
                      ? itemBuilder(entries[r * 2 + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
