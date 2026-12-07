import 'package:flutter/material.dart';

import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/category_domain_model.dart';
import '../models/discovery_filter_models.dart';
import '../models/service_model.dart';
import 'discovery_filter_pill.dart';
import 'discovery_filter_shared.dart';

export '../models/discovery_filter_models.dart'
    show ServiceFilterCriteria, ServiceSortOption;

/// Modal bottom sheet for Web-parity filtering of [ServicesCatalogScreen] (`CUST-04`).
class ServiceFilterSheet extends StatefulWidget {
  const ServiceFilterSheet({
    super.key,
    required this.initialCriteria,
    required this.onCriteriaChanged,
    this.locationController,
    this.initialLocationDraft,
    this.onLocationDraftChanged,
    this.categories,
  });

  final ServiceFilterCriteria initialCriteria;
  final ValueChanged<ServiceFilterCriteria> onCriteriaChanged;
  final LocationController? locationController;
  final FilterLocationDraft? initialLocationDraft;
  final ValueChanged<FilterLocationDraft>? onLocationDraftChanged;
  final List<ServiceCategoryModel>? categories;

  /// Shows the standardized [ServiceFilterSheet] via [ServioBottomSheet].
  static Future<ServiceFilterCriteria?> show(
    BuildContext context, {
    required ServiceFilterCriteria initialCriteria,
    LocationController? locationController,
    List<ServiceCategoryModel>? categories,
  }) async {
    var working = initialCriteria;
    var didApply = false;
    var locationDraft = locationController != null
        ? FilterLocationDraft.fromController(locationController)
        : const FilterLocationDraft();

    final result = await ServioBottomSheet.show<ServiceFilterCriteria>(
      context,
      title: 'Filter Katalog Jasa',
      subtitle: 'Lokasi, urutan, kategori & subkategori, mode layanan & harga',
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
              onPressed: () {
                didApply = true;
                Navigator.of(context).pop(working);
              },
            ),
          ),
        ],
      ),
      child: ServiceFilterSheet(
        initialCriteria: initialCriteria,
        onCriteriaChanged: (next) => working = next,
        locationController: locationController,
        initialLocationDraft: locationDraft,
        onLocationDraftChanged: (next) => locationDraft = next,
        categories: categories,
      ),
    );

    if (didApply && locationController != null) {
      locationDraft.applyTo(locationController);
    }
    return result;
  }

  @override
  State<ServiceFilterSheet> createState() => _ServiceFilterSheetState();
}

class _ServiceFilterSheetState extends State<ServiceFilterSheet> {
  late ServiceFilterCriteria _criteria;
  late FilterLocationDraft _locationDraft;

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
    _locationDraft = widget.initialLocationDraft ??
        (widget.locationController != null
            ? FilterLocationDraft.fromController(widget.locationController!)
            : const FilterLocationDraft());
  }

  void _update(ServiceFilterCriteria next) {
    setState(() => _criteria = next);
    widget.onCriteriaChanged(next);
  }

  void _updateLocation(FilterLocationDraft next) {
    setState(() => _locationDraft = next);
    widget.onLocationDraftChanged?.call(next);
  }

  void _toggleCategory(String categoryId) {
    if (_criteria.categoryIds.contains(categoryId)) {
      final subs = widget.categories != null
          ? widget.categories!
                .where((c) => c.id == categoryId)
                .expand((c) => c.subcategories)
                .toList(growable: false)
          : MockCategoriesDomains.subcategoriesForCategory(categoryId);
      _update(_criteria.withoutCategory(categoryId, subs.map((s) => s.id)));
      return;
    }
    final nextCats = Set<String>.from(_criteria.categoryIds)..add(categoryId);
    _update(_criteria.copyWith(categoryIds: nextCats));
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

  void _toggleAllSubcategories(
    String categoryId,
    List<String> subIds,
    bool selectAll,
  ) {
    final nextCats = Set<String>.from(_criteria.categoryIds);
    final nextSubs = Set<String>.from(_criteria.subcategoryIds);
    if (selectAll) {
      nextSubs.addAll(subIds);
      nextCats.add(categoryId);
    } else {
      nextSubs.removeAll(subIds);
    }
    _update(
      _criteria.copyWith(categoryIds: nextCats, subcategoryIds: nextSubs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final categories =
        widget.categories ?? MockCategoriesDomains.serviceCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.locationController != null) ...[
          DiscoveryFilterLocationSection(
            locationController: widget.locationController!,
            draft: _locationDraft,
            onChanged: _updateLocation,
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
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
                key: ValueKey('services_sort_${option.name}'),
                label: option.label,
                selected: _criteria.sortBy == option,
                onTap: () => _update(_criteria.copyWith(sortBy: option)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        DiscoveryTwoPaneCategoryPicker(
          categories: categories,
          selectedCategoryIds: _criteria.categoryIds,
          selectedSubcategoryIds: _criteria.subcategoryIds,
          subKeyPrefix: 'service_filter_sub',
          onToggleCategory: _toggleCategory,
          onToggleSubcategory: _toggleSubcategory,
          onToggleAllSubcategories: _toggleAllSubcategories,
          onClearAll: () => _update(
            _criteria.copyWith(
              categoryIds: const <String>{},
              subcategoryIds: const <String>{},
            ),
          ),
        ),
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
          value: _criteria.maxPrice
              .clamp(
                ServiceFilterCriteria.minPriceBound,
                ServiceFilterCriteria.defaultMaxPrice,
              )
              .toDouble(),
          min: ServiceFilterCriteria.minPriceBound,
          max: ServiceFilterCriteria.defaultMaxPrice,
          divisions: 19,
          onChanged: (value) => _update(_criteria.copyWith(maxPrice: value)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Rating Minimal',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final threshold in [0.0, 4.5, 4.8])
              DiscoveryFilterPill(
                label: threshold == 0.0 ? 'Semua Rating' : '$threshold★+',
                selected: _criteria.minRating == threshold,
                onTap: () =>
                    _update(_criteria.copyWith(minRating: threshold)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: SwitchListTile(
            key: const ValueKey('services_radius_toggle'),
            value: _criteria.withinRadiusOnly,
            onChanged: (value) =>
                _update(_criteria.copyWith(withinRadiusOnly: value)),
            activeThumbColor: colors.primaryBright,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            title: Text(
              'Dalam Radius 80 km',
              style: textTheme.bodyPrimary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Text(
              'Hanya tampilkan teknisi di sekitar lokasi Anda',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
        ),
      ],
    );
  }
}
