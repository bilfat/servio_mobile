import 'package:flutter/material.dart';

import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/category_domain_model.dart';
import '../models/product_filter_models.dart';
import 'discovery_filter_pill.dart';
import 'discovery_filter_shared.dart';

export '../models/product_filter_models.dart'
    show ProductFilterCriteria, ProductSortOption;

/// Modal bottom sheet for Web-parity filtering of [ProductsCatalogScreen] (`CUST-06`).
class ProductFilterSheet extends StatefulWidget {
  const ProductFilterSheet({
    super.key,
    required this.initialCriteria,
    required this.onCriteriaChanged,
    this.locationController,
    this.initialLocationDraft,
    this.onLocationDraftChanged,
    this.categories,
    this.availableBrands,
  });

  final ProductFilterCriteria initialCriteria;
  final ValueChanged<ProductFilterCriteria> onCriteriaChanged;
  final LocationController? locationController;
  final FilterLocationDraft? initialLocationDraft;
  final ValueChanged<FilterLocationDraft>? onLocationDraftChanged;
  final List<ServiceCategoryModel>? categories;
  final List<String>? availableBrands;

  /// Opens the standardized [ProductFilterSheet] inside [ServioBottomSheet].
  static Future<ProductFilterCriteria?> show(
    BuildContext context, {
    required ProductFilterCriteria initialCriteria,
    ProductFilterCriteria resetCriteria = ProductFilterCriteria.empty,
    LocationController? locationController,
    List<ServiceCategoryModel>? categories,
    List<String>? availableBrands,
  }) async {
    var working = initialCriteria;
    var didApply = false;
    var locationDraft = locationController != null
        ? FilterLocationDraft.fromController(locationController)
        : const FilterLocationDraft();

    final result = await ServioBottomSheet.show<ProductFilterCriteria>(
      context,
      title: 'Filter Katalog Produk',
      subtitle: 'Lokasi, urutan, kategori & subkategori, merek, harga & stok',
      stickyFooter: Row(
        children: [
          Expanded(
            child: ServioButton.outline(
              label: 'Reset',
              onPressed: () => Navigator.of(context).pop(resetCriteria),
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
      child: ProductFilterSheet(
        initialCriteria: initialCriteria,
        onCriteriaChanged: (next) => working = next,
        locationController: locationController,
        initialLocationDraft: locationDraft,
        onLocationDraftChanged: (next) => locationDraft = next,
        categories: categories,
        availableBrands: availableBrands,
      ),
    );

    if (didApply && locationController != null) {
      locationDraft.applyTo(locationController);
    }
    return result;
  }

  @override
  State<ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<ProductFilterSheet> {
  late ProductFilterCriteria _criteria;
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

  void _update(ProductFilterCriteria next) {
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

  void _toggleBrand(String brand) {
    final next = Set<String>.from(_criteria.brands);
    if (!next.add(brand)) {
      next.remove(brand);
    }
    _update(_criteria.copyWith(brands: next));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final categories =
        widget.categories ?? MockCategoriesDomains.productCategories;
    final brands = widget.availableBrands ?? MockProducts.availableBrands;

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
            for (final option in ProductSortOption.values)
              DiscoveryFilterPill(
                key: ValueKey('products_sort_${option.name}'),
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
          subKeyPrefix: 'product_filter_sub',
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
          'Merek Resmi',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final brand in brands)
              DiscoveryFilterPill(
                label: brand,
                selected: _criteria.brands.contains(brand),
                onTap: () => _toggleBrand(brand),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              child: Text(
                'Batas Harga Maksimal',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            Text(
              _criteria.maxPrice >= ProductFilterCriteria.defaultMaxPrice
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
                ProductFilterCriteria.minPriceBound,
                ProductFilterCriteria.defaultMaxPrice,
              )
              .toDouble(),
          min: ProductFilterCriteria.minPriceBound,
          max: ProductFilterCriteria.defaultMaxPrice,
          divisions: 59,
          onChanged: (value) => _update(_criteria.copyWith(maxPrice: value)),
        ),
        const SizedBox(height: AppSpacing.md),
        _SwitchOptionRow(
          title: 'Stok Ready Saja',
          subtitle: 'Hanya tampilkan produk dengan stok tersedia',
          value: _criteria.readyStockOnly,
          onChanged: (value) =>
              _update(_criteria.copyWith(readyStockOnly: value)),
        ),
        const SizedBox(height: AppSpacing.sm),
        _SwitchOptionRow(
          switchKey: const ValueKey('products_radius_toggle'),
          title: 'Dalam Radius 80 km',
          subtitle: 'Saring toko dalam jangkauan layanan aktif Anda',
          value: _criteria.withinRadiusOnly,
          onChanged: (value) =>
              _update(_criteria.copyWith(withinRadiusOnly: value)),
        ),
      ],
    );
  }
}

class _SwitchOptionRow extends StatelessWidget {
  const _SwitchOptionRow({
    this.switchKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key? switchKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: SwitchListTile(
        key: switchKey,
        value: value,
        onChanged: onChanged,
        activeThumbColor: colors.primaryBright,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        title: Text(
          title,
          style: textTheme.bodyPrimary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: textTheme.caption.copyWith(color: colors.textSecondary),
        ),
      ),
    );
  }
}
