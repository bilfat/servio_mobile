import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../services/emsifa_region_service.dart';

/// Cascading Provinsi -> Kota/Kabupaten -> Kecamatan -> Kelurahan dropdowns with loading & retry UI.
class RegionCascadeDropdowns extends StatelessWidget {
  const RegionCascadeDropdowns({
    super.key,
    required this.provinces,
    required this.regencies,
    required this.districts,
    required this.villages,
    required this.selectedProvince,
    required this.selectedCity,
    required this.selectedDistrict,
    required this.selectedVillage,
    required this.postalCode,
    required this.loadingProvinces,
    required this.loadingRegencies,
    required this.loadingDistricts,
    required this.loadingVillages,
    required this.apiError,
    required this.onRetry,
    required this.onProvinceChanged,
    required this.onCityChanged,
    required this.onDistrictChanged,
    required this.onVillageChanged,
  });

  final List<EmsifaRegionItem> provinces;
  final List<EmsifaRegionItem> regencies;
  final List<EmsifaRegionItem> districts;
  final List<EmsifaRegionItem> villages;
  final String? selectedProvince;
  final String? selectedCity;
  final String? selectedDistrict;
  final String? selectedVillage;
  final String postalCode;
  final bool loadingProvinces;
  final bool loadingRegencies;
  final bool loadingDistricts;
  final bool loadingVillages;
  final String? apiError;
  final VoidCallback onRetry;
  final ValueChanged<String?> onProvinceChanged;
  final ValueChanged<String?> onCityChanged;
  final ValueChanged<String?> onDistrictChanged;
  final ValueChanged<String?> onVillageChanged;

  List<EmsifaRegionItem> _withSelected(
    List<EmsifaRegionItem> items,
    String? selected,
  ) {
    if (selected == null || selected.trim().isEmpty) return items;
    if (items.any((item) => item.name == selected)) return items;
    return [
      EmsifaRegionItem(id: 'initial:$selected', name: selected),
      ...items,
    ];
  }

  Widget _buildLabelWithSpinner(
    BuildContext context,
    String label,
    bool isLoading,
  ) {
    if (!isLoading) return Text(label);
    final colors = context.servioColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: colors.primaryBright,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final provinceOptions = _withSelected(provinces, selectedProvince);
    final cityOptions = _withSelected(regencies, selectedCity);
    final districtOptions = _withSelected(districts, selectedDistrict);
    final villageOptions = _withSelected(villages, selectedVillage);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (apiError != null) ...[
          Container(
            key: const ValueKey('emsifa_error_banner'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: colors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsFill.warningCircle,
                  size: 16,
                  color: colors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    apiError!,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                TextButton.icon(
                  key: const ValueKey('emsifa_retry_btn'),
                  onPressed: onRetry,
                  icon: const Icon(PhosphorIconsRegular.arrowClockwise, size: 14),
                  label: const Text('Ulangi'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        KeyedSubtree(
          key: ValueKey('province_scope_${selectedProvince ?? 'none'}'),
          child: DropdownButtonFormField<String>(
            key: const ValueKey('address_province_dropdown'),
            initialValue: selectedProvince,
            isExpanded: true,
            decoration: InputDecoration(
              label: _buildLabelWithSpinner(
                context,
                'Provinsi',
                loadingProvinces,
              ),
              hintText: loadingProvinces ? 'Memuat provinsi...' : 'Pilih provinsi',
            ),
            items: provinceOptions
                .map(
                  (item) => DropdownMenuItem<String>(
                    value: item.name,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            validator: (value) =>
                FormValidators.validateRequired(value, 'Provinsi'),
            onChanged: provinceOptions.isEmpty ? null : onProvinceChanged,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        KeyedSubtree(
          key: ValueKey(
            'city_scope_${selectedProvince ?? 'none'}_${selectedCity ?? 'none'}',
          ),
          child: DropdownButtonFormField<String>(
            key: const ValueKey('address_city_dropdown'),
            initialValue: selectedCity,
            isExpanded: true,
            decoration: InputDecoration(
              label: _buildLabelWithSpinner(
                context,
                'Kota / Kabupaten',
                loadingRegencies,
              ),
              hintText: loadingRegencies
                  ? 'Memuat kota/kabupaten...'
                  : 'Pilih kota/kabupaten',
            ),
            items: cityOptions
                .map(
                  (item) => DropdownMenuItem<String>(
                    value: item.name,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            validator: (value) =>
                FormValidators.validateRequired(value, 'Kota/Kabupaten'),
            onChanged: cityOptions.isEmpty ? null : onCityChanged,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        KeyedSubtree(
          key: ValueKey(
            'district_scope_${selectedCity ?? 'none'}_${selectedDistrict ?? 'none'}',
          ),
          child: DropdownButtonFormField<String>(
            key: const ValueKey('address_district_dropdown'),
            initialValue: selectedDistrict,
            isExpanded: true,
            decoration: InputDecoration(
              label: _buildLabelWithSpinner(
                context,
                'Kecamatan',
                loadingDistricts,
              ),
              hintText: loadingDistricts
                  ? 'Memuat kecamatan...'
                  : 'Pilih kecamatan',
            ),
            items: districtOptions
                .map(
                  (item) => DropdownMenuItem<String>(
                    value: item.name,
                    child: Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(growable: false),
            validator: (value) =>
                FormValidators.validateRequired(value, 'Kecamatan'),
            onChanged: districtOptions.isEmpty ? null : onDistrictChanged,
          ),
        ),
        if (villageOptions.isNotEmpty || loadingVillages) ...[
          const SizedBox(height: AppSpacing.md),
          KeyedSubtree(
            key: ValueKey(
              'village_scope_${selectedDistrict ?? 'none'}_${selectedVillage ?? 'none'}',
            ),
            child: DropdownButtonFormField<String>(
              key: const ValueKey('address_village_dropdown'),
              initialValue: selectedVillage,
              isExpanded: true,
              decoration: InputDecoration(
                label: _buildLabelWithSpinner(
                  context,
                  'Kelurahan (Opsional)',
                  loadingVillages,
                ),
                hintText: loadingVillages
                    ? 'Memuat kelurahan...'
                    : 'Pilih kelurahan',
                helperText: postalCode.isNotEmpty
                    ? 'Kode Pos otomatis: $postalCode'
                    : null,
              ),
              items: villageOptions
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item.name,
                      child: Text(
                        item.postalCode != null
                            ? '${item.name} (${item.postalCode})'
                            : item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: villageOptions.isEmpty ? null : onVillageChanged,
            ),
          ),
        ],
      ],
    );
  }
}
