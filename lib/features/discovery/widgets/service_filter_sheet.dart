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
    show ServiceFilterCriteria, ServiceSortOption;

/// Modal bottom sheet for multi-select filtering of [ServicesCatalogScreen] (`CUST-04`).
class ServiceFilterSheet extends StatefulWidget {
  const ServiceFilterSheet({
    super.key,
    required this.initialCriteria,
    required this.onCriteriaChanged,
  });

  final ServiceFilterCriteria initialCriteria;
  final ValueChanged<ServiceFilterCriteria> onCriteriaChanged;

  /// Shows the standardized [ServiceFilterSheet] via [ServioBottomSheet].
  static Future<ServiceFilterCriteria?> show(
    BuildContext context, {
    required ServiceFilterCriteria initialCriteria,
  }) {
    var working = initialCriteria;
    return ServioBottomSheet.show<ServiceFilterCriteria>(
      context,
      title: 'Filter Katalog Jasa',
      subtitle: 'Sesuaikan kategori, mode layanan, survei, harga & rating',
      stickyFooter: Row(
        children: [
          Expanded(
            child: ServioButton.outline(
              label: 'Reset',
              onPressed: () {
                Navigator.of(context).pop(ServiceFilterCriteria.empty);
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
      child: ServiceFilterSheet(
        initialCriteria: initialCriteria,
        onCriteriaChanged: (next) => working = next,
      ),
    );
  }

  @override
  State<ServiceFilterSheet> createState() => _ServiceFilterSheetState();
}

class _ServiceFilterSheetState extends State<ServiceFilterSheet> {
  late ServiceFilterCriteria _criteria;

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
  }

  void _update(ServiceFilterCriteria next) {
    setState(() => _criteria = next);
    widget.onCriteriaChanged(next);
  }

  void _toggleCategory(String categoryId) {
    final nextCats = Set<String>.from(_criteria.categoryIds);
    final nextSubs = Set<String>.from(_criteria.subcategoryIds);
    if (nextCats.contains(categoryId)) {
      nextCats.remove(categoryId);
      final subs = MockCategoriesDomains.subcategoriesForCategory(categoryId);
      for (final sub in subs) {
        nextSubs.remove(sub.id);
      }
    } else {
      nextCats.add(categoryId);
    }
    _update(
      _criteria.copyWith(categoryIds: nextCats, subcategoryIds: nextSubs),
    );
  }

  void _toggleSubcategory(String categoryId, String subcategoryId) {
    final nextCats = Set<String>.from(_criteria.categoryIds);
    final nextSubs = Set<String>.from(_criteria.subcategoryIds);
    if (nextSubs.contains(subcategoryId)) {
      nextSubs.remove(subcategoryId);
    } else {
      nextSubs.add(subcategoryId);
      nextCats.add(categoryId);
    }
    _update(
      _criteria.copyWith(categoryIds: nextCats, subcategoryIds: nextSubs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final categories = MockCategoriesDomains.serviceCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Urutkan',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final option in ServiceSortOption.values)
              DiscoveryFilterPill(
                label: option.label,
                selected: _criteria.sortBy == option,
                onTap: () => _update(_criteria.copyWith(sortBy: option)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'Kategori Jasa',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            TextButton(
              onPressed: () {
                final allSelected =
                    _criteria.categoryIds.length == categories.length;
                if (allSelected) {
                  _update(
                    _criteria.copyWith(
                      categoryIds: const <String>{},
                      subcategoryIds: const <String>{},
                    ),
                  );
                } else {
                  _update(
                    _criteria.copyWith(
                      categoryIds: categories.map((c) => c.id).toSet(),
                    ),
                  );
                }
              },
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                _criteria.categoryIds.length == categories.length
                    ? 'Batalkan Semua'
                    : 'Pilih Semua',
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final cat in categories)
              DiscoveryFilterPill(
                label: cat.name,
                selected: _criteria.categoryIds.contains(cat.id),
                onTap: () => _toggleCategory(cat.id),
              ),
          ],
        ),
        if (_criteria.categoryIds.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Subkategori',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final cat in categories.where(
                (c) => _criteria.categoryIds.contains(c.id),
              ))
                for (final sub in cat.subcategories)
                  DiscoveryFilterPill(
                    label: sub.name,
                    selected: _criteria.subcategoryIds.contains(sub.id),
                    onTap: () => _toggleSubcategory(cat.id, sub.id),
                  ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Mode Pelaksanaan',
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
          'Ketentuan Survei',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            DiscoveryFilterPill(
              label: 'Semua',
              selected: _criteria.surveyRequirement == null,
              onTap: () =>
                  _update(_criteria.copyWith(clearSurveyRequirement: true)),
            ),
            for (final req in SurveyRequirement.values)
              DiscoveryFilterPill(
                label: req.badgeLabel,
                selected: _criteria.surveyRequirement == req,
                onTap: () =>
                    _update(_criteria.copyWith(surveyRequirement: req)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'Batas Harga Mulai',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            Text(
              _criteria.maxPrice >= ServiceFilterCriteria.defaultMaxPrice
                  ? 'Semua Harga'
                  : 'Maks ${CurrencyFormatter.formatIdr(_criteria.maxPrice)}',
              style: AppTypography.tabularStyle(
                textTheme.bodySecondary.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        Slider(
          value: _criteria.maxPrice,
          min: ServiceFilterCriteria.minPriceBound,
          max: ServiceFilterCriteria.defaultMaxPrice,
          divisions: 19,
          onChanged: (value) => _update(_criteria.copyWith(maxPrice: value)),
        ),
        const SizedBox(height: AppSpacing.md),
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
      ],
    );
  }
}
