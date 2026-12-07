import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/category_domain_model.dart';
import 'catalog_hero_visual.dart';
import 'discovery_filter_pill.dart';

/// Mutable-on-apply draft state representing an address, GPS, or city pick inside filter sheets.
class FilterLocationDraft {
  const FilterLocationDraft({
    this.useGps = false,
    this.addressId,
    this.cityCode,
    this.cityLabel,
  });

  factory FilterLocationDraft.fromController(LocationController controller) {
    final active = controller.activeLocation;
    return FilterLocationDraft(
      useGps: active.isGpsActive,
      addressId: active.selectedAddressId,
      cityCode: active.cityCode,
      cityLabel: active.label,
    );
  }

  final bool useGps;
  final String? addressId;
  final String? cityCode;
  final String? cityLabel;

  /// Commits this draft onto [controller] only when the user confirms `Terapkan`.
  void applyTo(LocationController controller) {
    if (useGps) {
      controller.detectMockGps();
      return;
    }
    if (addressId != null) {
      for (final addr in controller.savedAddresses) {
        if (addr.id == addressId) {
          controller.selectAddress(addr);
          return;
        }
      }
    }
    if (cityCode != null && cityLabel != null) {
      controller.selectCityCode(cityCode!, cityLabel!);
    }
  }
}

/// Address & city location selector section embedded inside Catalog Filter sheets.
class DiscoveryFilterLocationSection extends StatelessWidget {
  const DiscoveryFilterLocationSection({
    super.key,
    required this.locationController,
    required this.draft,
    required this.onChanged,
  });

  final LocationController locationController;
  final FilterLocationDraft draft;
  final ValueChanged<FilterLocationDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final saved = locationController.savedAddresses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIconsFill.mapPin,
              size: 16,
              color: colors.primaryBright,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Alamat & Kota Pencarian',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            if (draft.cityLabel != null)
              Flexible(
                child: Text(
                  draft.cityLabel!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              DiscoveryFilterPill(
                key: const ValueKey('filter_loc_gps'),
                label: 'GPS Saat Ini',
                icon: PhosphorIconsRegular.crosshair,
                selected: draft.useGps,
                onTap: () => onChanged(
                  const FilterLocationDraft(
                    useGps: true,
                    cityCode: 'JKT-SELATAN',
                    cityLabel: 'Jakarta Selatan (GPS)',
                  ),
                ),
              ),
              for (final addr in saved) ...[
                const SizedBox(width: AppSpacing.xs),
                DiscoveryFilterPill(
                  key: ValueKey('filter_loc_addr_${addr.id}'),
                  label: '${addr.label} · ${addr.city}',
                  icon: PhosphorIconsRegular.house,
                  selected: !draft.useGps && draft.addressId == addr.id,
                  onTap: () => onChanged(
                    FilterLocationDraft(
                      addressId: addr.id,
                      cityCode: addr.resolvedCityCode,
                      cityLabel: addr.shortLabel,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final city in IndonesiaRegionsMock.officialCities) ...[
                DiscoveryFilterPill(
                  key: ValueKey('filter_loc_city_${city.code}'),
                  label: city.label,
                  selected: !draft.useGps &&
                      draft.addressId == null &&
                      draft.cityCode == city.code,
                  onTap: () => onChanged(
                    FilterLocationDraft(
                      cityCode: city.code,
                      cityLabel: city.label,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Web-parity 2-pane Master–Detail picker for Category & Subcategory multi-selection.
class DiscoveryTwoPaneCategoryPicker extends StatefulWidget {
  const DiscoveryTwoPaneCategoryPicker({
    super.key,
    required this.categories,
    required this.selectedCategoryIds,
    required this.selectedSubcategoryIds,
    required this.subKeyPrefix,
    required this.onToggleCategory,
    required this.onToggleSubcategory,
    required this.onToggleAllSubcategories,
    required this.onClearAll,
  });

  final List<ServiceCategoryModel> categories;
  final Set<String> selectedCategoryIds;
  final Set<String> selectedSubcategoryIds;
  final String subKeyPrefix;
  final ValueChanged<String> onToggleCategory;
  final void Function(String categoryId, String subcategoryId)
      onToggleSubcategory;
  final void Function(
    String categoryId,
    List<String> subcategoryIds,
    bool selectAll,
  ) onToggleAllSubcategories;
  final VoidCallback onClearAll;

  @override
  State<DiscoveryTwoPaneCategoryPicker> createState() =>
      _DiscoveryTwoPaneCategoryPickerState();
}

class _DiscoveryTwoPaneCategoryPickerState
    extends State<DiscoveryTwoPaneCategoryPicker> {
  String? _previewCategoryId;

  @override
  void initState() {
    super.initState();
    _syncPreview();
  }

  @override
  void didUpdateWidget(covariant DiscoveryTwoPaneCategoryPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_previewCategoryId == null ||
        !widget.categories.any((c) => c.id == _previewCategoryId)) {
      _syncPreview();
    }
  }

  void _syncPreview() {
    if (widget.categories.isEmpty) {
      _previewCategoryId = null;
      return;
    }
    if (widget.selectedCategoryIds.isNotEmpty) {
      final firstSelected = widget.categories.where(
        (c) => widget.selectedCategoryIds.contains(c.id),
      );
      if (firstSelected.isNotEmpty) {
        _previewCategoryId = firstSelected.first.id;
        return;
      }
    }
    _previewCategoryId = widget.categories.first.id;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    if (widget.categories.isEmpty) return const SizedBox.shrink();

    final previewCat = widget.categories.firstWhere(
      (c) => c.id == _previewCategoryId,
      orElse: () => widget.categories.first,
    );
    final subs = previewCat.subcategories;
    final allSubsSelected = subs.isNotEmpty &&
        subs.every((s) => widget.selectedSubcategoryIds.contains(s.id));
    final hasAnySelection = widget.selectedCategoryIds.isNotEmpty ||
        widget.selectedSubcategoryIds.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Kategori & Subkategori',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
            if (hasAnySelection)
              TextButton(
                onPressed: widget.onClearAll,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                child: Text(
                  'Reset Kategori',
                  style: textTheme.caption.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          height: 244,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Pane: Categories
              Expanded(
                flex: 44,
                child: Container(
                  decoration: BoxDecoration(
                    color: colors.surfaceCard,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(AppRadius.card - 1),
                    ),
                    border: Border(right: BorderSide(color: colors.border)),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CategoryPaneTile(
                          label: 'Semua Kategori',
                          icon: PhosphorIconsRegular.squaresFour,
                          isSelected: !hasAnySelection,
                          isPreviewed: false,
                          onTap: widget.onClearAll,
                        ),
                        for (final cat in widget.categories)
                          _CategoryPaneTile(
                            key: ValueKey('filter_cat_${cat.id}'),
                            checkKey: ValueKey('filter_cat_check_${cat.id}'),
                            label: cat.name,
                            icon: CatalogHeroVisual.resolveIcon(cat.iconKey),
                            isSelected:
                                widget.selectedCategoryIds.contains(cat.id),
                            isPreviewed: previewCat.id == cat.id,
                            onTap: () {
                              final alreadySelected =
                                  widget.selectedCategoryIds.contains(cat.id);
                              final alreadyPreviewed = previewCat.id == cat.id;
                              setState(() => _previewCategoryId = cat.id);
                              // If switching back to an already-selected category, preview it without wiping its subcategories.
                              if (alreadySelected && !alreadyPreviewed) return;
                              widget.onToggleCategory(cat.id);
                            },
                            onCheckboxTap: () {
                              setState(() => _previewCategoryId = cat.id);
                              widget.onToggleCategory(cat.id);
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              // Right Pane: Subcategories for active preview category
              Expanded(
                flex: 56,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Sub: ${previewCat.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (subs.isNotEmpty)
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              child: InkWell(
                                onTap: () => widget.onToggleAllSubcategories(
                                  previewCat.id,
                                  subs
                                      .map((s) => s.id)
                                      .toList(growable: false),
                                  !allSubsSelected,
                                ),
                                borderRadius: AppRadius.xsAll,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                    child: Text(
                                      allSubsSelected
                                          ? 'Batal Semua'
                                          : 'Pilih Semua',
                                      style: AppTypography.tabularStyle(
                                        textTheme.microLabel.copyWith(
                                          color: colors.primaryBright,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const Divider(height: 12),
                      Expanded(
                        child: subs.isEmpty
                            ? Center(
                                child: Text(
                                  'Tidak ada subkategori',
                                  style: textTheme.caption.copyWith(
                                    color: colors.textMuted,
                                  ),
                                ),
                              )
                            : SingleChildScrollView(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (var i = 0; i < subs.length; i++) ...[
                                      if (i > 0) const SizedBox(height: 6),
                                      _SubcategoryCheckTile(
                                        key: ValueKey(
                                          '${widget.subKeyPrefix}_${subs[i].id}',
                                        ),
                                        label: subs[i].name,
                                        checked: widget.selectedSubcategoryIds
                                            .contains(subs[i].id),
                                        onTap: () => widget.onToggleSubcategory(
                                          previewCat.id,
                                          subs[i].id,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryPaneTile extends StatelessWidget {
  const _CategoryPaneTile({
    super.key,
    this.checkKey,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.isPreviewed,
    required this.onTap,
    this.onCheckboxTap,
  });

  final Key? checkKey;
  final String label;
  final IconData icon;
  final bool isSelected;
  final bool isPreviewed;
  final VoidCallback onTap;
  final VoidCallback? onCheckboxTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final active = isSelected || isPreviewed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.inputAll,
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.skyLight
                  : (isPreviewed ? colors.surfaceSubtle : Colors.transparent),
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: isSelected
                    ? colors.primaryBright.withValues(alpha: 0.45)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: active ? colors.primaryBright : colors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.caption.copyWith(
                      color: active ? colors.primaryBright : colors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                if (onCheckboxTap != null)
                  GestureDetector(
                    key: checkKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: onCheckboxTap,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        isSelected
                            ? PhosphorIconsFill.checkSquare
                            : (isPreviewed
                                  ? PhosphorIconsBold.caretRight
                                  : PhosphorIconsRegular.square),
                        size: isSelected ? 15 : 13,
                        color: isSelected
                            ? colors.primaryBright
                            : colors.textMuted,
                      ),
                    ),
                  )
                else if (isSelected)
                  Icon(
                    PhosphorIconsBold.check,
                    size: 12,
                    color: colors.primaryBright,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SubcategoryCheckTile extends StatelessWidget {
  const _SubcategoryCheckTile({
    super.key,
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.inputAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.inputAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: checked ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: checked ? colors.primaryBright : colors.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 16,
                height: 16,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: checked ? colors.primaryBright : colors.surfaceCard,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: checked ? colors.primaryBright : colors.textMuted,
                  ),
                ),
                child: checked
                    ? Icon(
                        PhosphorIconsBold.check,
                        size: 11,
                        color: colors.surfaceCard,
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: checked ? colors.primaryBright : colors.textPrimary,
                    fontWeight: checked ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
