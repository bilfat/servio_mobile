import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';

/// City coverage selector across `AppConstants.officialCities` for a service (`CUST-05`).
class ServiceCityCoverageBox extends StatelessWidget {
  const ServiceCityCoverageBox({
    super.key,
    required this.service,
    required this.selectedCityCode,
    required this.onCityChanged,
    this.onApplyToActiveLocation,
    this.embeddedInUnifiedCard = false,
    this.isCoveredOverride,
  });

  final ServiceItemModel service;
  final String selectedCityCode;
  final ValueChanged<OfficialCity> onCityChanged;
  final ValueChanged<OfficialCity>? onApplyToActiveLocation;
  final bool embeddedInUnifiedCard;
  final bool? isCoveredOverride;

  OfficialCity _resolveSelectedCity() {
    return IndonesiaRegionsMock.findCityByCode(selectedCityCode) ??
        AppConstants.officialCities.first;
  }

  bool _resolveCoverage(OfficialCity selectedCity) {
    if (isCoveredOverride != null) return isCoveredOverride!;
    if (service.supportedCities.isNotEmpty) {
      return service.supportsCity(selectedCity.code);
    }
    return DistanceCalculator.calculateKm(
          selectedCity.latitude,
          selectedCity.longitude,
          service.latitude,
          service.longitude,
        ) <=
        AppConstants.maxCoverageRadiusKm;
  }

  String _supportedCitiesSummary() {
    if (service.supportedCities.isEmpty) {
      return 'Radius ${AppConstants.maxCoverageRadiusKm.round()} km dari ${service.providerCity}';
    }
    final labels = service.supportedCities
        .map((code) => IndonesiaRegionsMock.findCityByCode(code)?.label ?? code)
        .toList(growable: false);
    if (labels.length <= 3) return labels.join(', ');
    return '${labels.take(3).join(', ')} +${labels.length - 3} kota';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final selectedCity = _resolveSelectedCity();
    final isCovered = _resolveCoverage(selectedCity);

    final statusBg = isCovered ? colors.successSubtle : colors.warningSubtle;
    final statusFg = isCovered ? colors.success : colors.warning;
    final statusBorder = statusFg.withValues(alpha: 0.35);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIconsFill.mapPinArea,
              size: 18,
              color: colors.primaryBright,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Cek Cakupan Kota Layanan',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        KeyedSubtree(
          key: const ValueKey('city_coverage_dropdown'),
          child: DropdownButtonFormField<String>(
            key: ValueKey(selectedCity.code),
            initialValue: selectedCity.code,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Pilih Kota Layanan',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.md,
              ),
              border: OutlineInputBorder(
                borderRadius: AppRadius.inputAll,
                borderSide: BorderSide(color: colors.border),
              ),
            ),
            items: AppConstants.officialCities
                .map(
                  (city) => DropdownMenuItem<String>(
                    value: city.code,
                    child: Text(
                      city.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
            onChanged: (code) {
              if (code == null) return;
              final next = IndonesiaRegionsMock.findCityByCode(code);
              if (next != null) {
                onCityChanged(next);
              }
            },
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: statusBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                isCovered
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsFill.warningCircle,
                size: 18,
                color: statusFg,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isCovered
                          ? 'Tersedia di ${selectedCity.label}'
                          : 'Belum tersedia di kota ini',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isCovered
                          ? 'Mitra ${service.providerName} siap melayani wilayah ${selectedCity.label}.'
                          : 'Cakupan layanan saat ini: ${_supportedCitiesSummary()}.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              StatusBadge(
                label: isCovered ? 'Tersedia' : 'Di Luar Area',
                tone: isCovered
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
        ),
        if (onApplyToActiveLocation != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: () => onApplyToActiveLocation!(selectedCity),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
              ),
              icon: Icon(
                PhosphorIconsRegular.crosshair,
                size: 16,
                color: colors.primaryBright,
              ),
              label: Text(
                'Jadikan ${selectedCity.label} lokasi aktif',
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );

    if (embeddedInUnifiedCard) {
      return Padding(
        padding: AppSpacing.cardPadding,
        child: body,
      );
    }

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: body,
    );
  }
}
