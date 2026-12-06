import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../models/product_filter_models.dart';
import 'discovery_filter_pill.dart';

export '../models/product_filter_models.dart'
    show ProductFilterCriteria, ProductSortOption;

/// Modal bottom sheet for filtering [ProductsCatalogScreen] (`CUST-06`).
class ProductFilterSheet extends StatefulWidget {
  const ProductFilterSheet({
    super.key,
    required this.initialCriteria,
    required this.onCriteriaChanged,
  });

  final ProductFilterCriteria initialCriteria;
  final ValueChanged<ProductFilterCriteria> onCriteriaChanged;

  /// Opens the standardized [ProductFilterSheet] inside [ServioBottomSheet].
  static Future<ProductFilterCriteria?> show(
    BuildContext context, {
    required ProductFilterCriteria initialCriteria,
  }) {
    var working = initialCriteria;
    return ServioBottomSheet.show<ProductFilterCriteria>(
      context,
      title: 'Filter Katalog Produk',
      subtitle: 'Sesuaikan kategori, merek, harga, stok & radius 80 km',
      stickyFooter: Row(
        children: [
          Expanded(
            child: ServioButton.outline(
              label: 'Reset',
              onPressed: () =>
                  Navigator.of(context).pop(ProductFilterCriteria.empty),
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
      child: ProductFilterSheet(
        initialCriteria: initialCriteria,
        onCriteriaChanged: (next) => working = next,
      ),
    );
  }

  @override
  State<ProductFilterSheet> createState() => _ProductFilterSheetState();
}

class _ProductFilterSheetState extends State<ProductFilterSheet> {
  late ProductFilterCriteria _criteria;

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
  }

  void _update(ProductFilterCriteria next) {
    setState(() => _criteria = next);
    widget.onCriteriaChanged(next);
  }

  void _toggleCategory(String categoryId) {
    final next = Set<String>.from(_criteria.categoryIds);
    if (!next.add(categoryId)) {
      next.remove(categoryId);
    }
    _update(_criteria.copyWith(categoryIds: next));
  }

  void _toggleSubcategory(String subcategoryId) {
    final next = Set<String>.from(_criteria.subcategoryIds);
    if (!next.add(subcategoryId)) {
      next.remove(subcategoryId);
    }
    _update(_criteria.copyWith(subcategoryIds: next));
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
    final categories = MockCategoriesDomains.productCategories;
    final brands = MockProducts.availableBrands;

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
            for (final option in ProductSortOption.values)
              DiscoveryFilterPill(
                label: option.label,
                selected: _criteria.sortBy == option,
                onTap: () => _update(_criteria.copyWith(sortBy: option)),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Kategori Produk',
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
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
        const SizedBox(height: AppSpacing.md),
        Text(
          'Subkategori Spesifik',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final cat in categories)
              if (_criteria.categoryIds.isEmpty ||
                  _criteria.categoryIds.contains(cat.id))
                for (final sub in cat.subcategories)
                  DiscoveryFilterPill(
                    key: ValueKey('product_filter_sub_${sub.id}'),
                    label: sub.name,
                    selected: _criteria.subcategoryIds.contains(sub.id),
                    onTap: () => _toggleSubcategory(sub.id),
                  ),
          ],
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
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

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
