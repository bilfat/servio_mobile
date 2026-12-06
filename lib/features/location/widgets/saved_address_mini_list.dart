import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/indonesia_regions_mock.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/saved_address.dart';

/// Saved address selector for signed-in customers or quick official-city picker for guests (`CUST-02`).
class SavedAddressMiniList extends StatelessWidget {
  const SavedAddressMiniList({
    super.key,
    required this.isCustomer,
    required this.addresses,
    required this.activeCityCode,
    required this.selectedAddressId,
    required this.isGpsActive,
    required this.onSelectAddress,
    required this.onSelectCity,
  });

  final bool isCustomer;
  final List<SavedAddress> addresses;
  final String activeCityCode;
  final String? selectedAddressId;
  final bool isGpsActive;
  final ValueChanged<SavedAddress> onSelectAddress;
  final ValueChanged<OfficialCity> onSelectCity;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    if (!isCustomer) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.ivoryLight,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsFill.info,
                  size: 18,
                  color: colors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Mode Tamu: Masuk untuk menyimpan daftar alamat pribadi, atau pilih cepat kota cakupan resmi di bawah ini.',
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Pilih Kota Cakupan Cepat',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: AppConstants.officialCities
                .map((city) {
                  final selected =
                      !isGpsActive && activeCityCode == city.code;
                  return _CityChoiceChip(
                    city: city,
                    selected: selected,
                    onTap: () => onSelectCity(city),
                  );
                })
                .toList(growable: false),
          ),
        ],
      );
    }

    if (addresses.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surfaceSubtle,
          borderRadius: AppRadius.cardAll,
          border: Border.all(color: colors.border),
        ),
        child: Text(
          'Belum ada alamat tersimpan. Gunakan tombol Tambah Alamat Baru di bawah.',
          style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Alamat Tersimpan',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (var i = 0; i < addresses.length; i++) ...[
          _SavedAddressTile(
            address: addresses[i],
            isSelected:
                !isGpsActive && selectedAddressId == addresses[i].id,
            onTap: () => onSelectAddress(addresses[i]),
          ),
          if (i < addresses.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _CityChoiceChip extends StatelessWidget {
  const _CityChoiceChip({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  final OfficialCity city;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.sky : colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    selected
                        ? PhosphorIconsFill.mapPin
                        : PhosphorIconsRegular.mapPin,
                    size: 16,
                    color: selected
                        ? colors.primaryBright
                        : colors.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    city.label,
                    style: textTheme.caption.copyWith(
                      color: selected
                          ? colors.primaryBright
                          : colors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SavedAddressTile extends StatelessWidget {
  const _SavedAddressTile({
    required this.address,
    required this.isSelected,
    required this.onTap,
  });

  final SavedAddress address;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      type: MaterialType.transparency,
      borderRadius: AppRadius.cardAll,
      child: Ink(
        decoration: BoxDecoration(
          color: isSelected ? colors.skyLight : colors.surfaceCard,
          borderRadius: AppRadius.cardAll,
          border: Border.all(
            color: isSelected ? colors.primaryBright : colors.border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardAll,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isSelected
                          ? PhosphorIconsFill.checkCircle
                          : PhosphorIconsRegular.mapPin,
                      size: 18,
                      color: isSelected
                          ? colors.primaryBright
                          : colors.textSecondary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        address.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                    if (address.isDefault) ...[
                      const SizedBox(width: AppSpacing.sm),
                      const StatusBadge(
                        label: 'Utama',
                        tone: StatusBadgeTone.primary,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${address.recipientName} · ${address.phone}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  address.fullAddress,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
