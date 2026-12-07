import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import 'address_cascading_form.dart';
import 'saved_address_mini_list.dart';

/// Modal Bottom Sheet for picking GPS, saved address, or manual cascading address (`CUST-02`).
class LocationPickerSheet extends StatefulWidget {
  const LocationPickerSheet({
    super.key,
    required this.locationController,
    required this.isCustomer,
  });

  final LocationController locationController;
  final bool isCustomer;

  /// Opens the standardized Servio location picker bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required LocationController locationController,
    required bool isCustomer,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Pilih Lokasi Layanan',
      subtitle: 'Atur titik lokasi untuk cek teknisi & pengiriman terdekat',
      child: LocationPickerSheet(
        locationController: locationController,
        isCustomer: isCustomer,
      ),
    );
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  bool _showCascadingForm = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final maxRadiusKm = AppConstants.maxCoverageRadiusKm.round();

    return AnimatedBuilder(
      animation: widget.locationController,
      builder: (context, _) {
        final active = widget.locationController.activeLocation;
        final isGps = widget.locationController.isGpsActive;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.cardAll,
                border: Border.all(
                  color: colors.primaryBright.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    PhosphorIconsFill.compass,
                    size: 20,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Jangkauan layanan & pengiriman maksimal $maxRadiusKm km dari titik lokasi terpilih.',
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                borderRadius: AppRadius.cardAll,
                border: Border.all(color: colors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.mapPin,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Lokasi Aktif Saat Ini',
                          style: textTheme.caption.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          active.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyPrimary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isGps) ...[
                    const SizedBox(width: AppSpacing.sm),
                    const StatusBadge(
                      label: 'GPS Aktif',
                      tone: StatusBadgeTone.success,
                      compact: true,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ServioButton.outline(
              label: 'Gunakan GPS Saat Ini',
              icon: PhosphorIconsRegular.crosshair,
              onPressed: () {
                widget.locationController.detectMockGps();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SavedAddressMiniList(
              isCustomer: widget.isCustomer,
              addresses: widget.locationController.savedAddresses,
              activeCityCode: active.cityCode,
              selectedAddressId: active.selectedAddressId,
              isGpsActive: isGps,
              onSelectAddress: (address) {
                widget.locationController.selectAddress(address);
                Navigator.of(context).pop();
              },
              onSelectCity: (city) {
                widget.locationController.selectCityCode(city.code, city.label);
                Navigator.of(context).pop();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            ServioButton.outline(
              label: _showCascadingForm
                  ? 'Tutup Form Alamat Baru'
                  : 'Tambah Alamat Baru',
              icon: _showCascadingForm
                  ? PhosphorIconsRegular.caretUp
                  : PhosphorIconsRegular.plusCircle,
              onPressed: () {
                setState(() => _showCascadingForm = !_showCascadingForm);
              },
            ),
            if (_showCascadingForm) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: colors.surfaceSubtle,
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(color: colors.border),
                ),
                child: AddressCascadingForm(
                  isCustomer: widget.isCustomer,
                  onSubmit: (address) async {
                    final res = await widget.locationController
                        .createAddressRemote(address);
                    if (!context.mounted) return;
                    if (!res.isSuccess) {
                      FloatingToast.show(
                        context,
                        message: res.message ?? 'Gagal menyimpan alamat.',
                        type: ToastType.error,
                      );
                      return;
                    }
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
