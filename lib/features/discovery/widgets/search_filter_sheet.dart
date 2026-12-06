import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/discovery_filter_models.dart';
import '../models/service_model.dart';
import 'discovery_filter_pill.dart';

export '../models/discovery_filter_models.dart'
    show SearchFilterCriteria, SearchSortOption;

/// Modal bottom sheet for filtering Unified Search (`CUST-09`).
class SearchFilterSheet extends StatefulWidget {
  const SearchFilterSheet({
    super.key,
    required this.initialCriteria,
    required this.onCriteriaChanged,
  });

  final SearchFilterCriteria initialCriteria;
  final ValueChanged<SearchFilterCriteria> onCriteriaChanged;

  /// Opens [SearchFilterSheet] inside [ServioBottomSheet].
  static Future<SearchFilterCriteria?> show(
    BuildContext context, {
    required SearchFilterCriteria initialCriteria,
  }) {
    var working = initialCriteria;
    return ServioBottomSheet.show<SearchFilterCriteria>(
      context,
      title: 'Filter Pencarian',
      subtitle:
          'Saring berdasarkan domain, mode layanan, rating & rentang harga',
      stickyFooter: Row(
        children: [
          Expanded(
            child: ServioButton.outline(
              label: 'Reset',
              onPressed: () {
                Navigator.of(context).pop(SearchFilterCriteria.empty);
              },
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: ServioButton.primary(
              label: 'Terapkan',
              onPressed: () => Navigator.of(context).pop(working),
            ),
          ),
        ],
      ),
      child: SearchFilterSheet(
        initialCriteria: initialCriteria,
        onCriteriaChanged: (next) => working = next,
      ),
    );
  }

  @override
  State<SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<SearchFilterSheet> {
  late SearchFilterCriteria _criteria;

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
  }

  void _update(SearchFilterCriteria next) {
    setState(() => _criteria = next);
    widget.onCriteriaChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final domains = MockCategoriesDomains.bigDomains;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Urutkan Hasil',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in SearchSortOption.values)
              DiscoveryFilterPill(
                label: option.label,
                selected: _criteria.sortBy == option,
                onTap: () => _update(_criteria.copyWith(sortBy: option)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Domain Layanan',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            DiscoveryFilterPill(
              label: 'Semua Domain',
              selected: _criteria.domainId == null,
              onTap: () => _update(_criteria.copyWith(clearDomain: true)),
            ),
            for (final domain in domains)
              DiscoveryFilterPill(
                label: domain.shortLabel,
                selected: _criteria.domainId == domain.id,
                onTap: () => _update(_criteria.copyWith(domainId: domain.id)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Mode Pelaksanaan Jasa',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            DiscoveryFilterPill(
              label: 'Semua Mode',
              selected: _criteria.executionMode == null,
              onTap: () =>
                  _update(_criteria.copyWith(clearExecutionMode: true)),
            ),
            DiscoveryFilterPill(
              label: ServiceExecutionModes.labelOf(
                ServiceExecutionModes.homeService,
              ),
              selected:
                  _criteria.executionMode == ServiceExecutionModes.homeService,
              onTap: () => _update(
                _criteria.copyWith(
                  executionMode: ServiceExecutionModes.homeService,
                ),
              ),
            ),
            DiscoveryFilterPill(
              label: ServiceExecutionModes.labelOf(
                ServiceExecutionModes.workshop,
              ),
              selected:
                  _criteria.executionMode == ServiceExecutionModes.workshop,
              onTap: () => _update(
                _criteria.copyWith(
                  executionMode: ServiceExecutionModes.workshop,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Rating Minimum',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final rating in const [0.0, 4.0, 4.5, 4.8])
              DiscoveryFilterPill(
                label: rating == 0.0
                    ? 'Semua Rating'
                    : '${rating.toStringAsFixed(1)}★+',
                selected: _criteria.minRating == rating,
                onTap: () => _update(_criteria.copyWith(minRating: rating)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Rentang Harga (Rp 50rb – Rp 3jt)',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              CurrencyFormatter.formatIdr(_criteria.priceRange.start),
              style: AppTypography.tabularStyle(
                textTheme.bodySecondary.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              CurrencyFormatter.formatIdr(_criteria.priceRange.end),
              style: AppTypography.tabularStyle(
                textTheme.bodySecondary.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        RangeSlider(
          values: _criteria.priceRange,
          min: SearchFilterCriteria.minPriceBound,
          max: SearchFilterCriteria.maxPriceBound,
          divisions: 59,
          onChanged: (values) =>
              _update(_criteria.copyWith(priceRange: values)),
        ),
      ],
    );
  }
}
