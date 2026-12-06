import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../features/location/models/saved_address.dart';
import '../../../features/location/widgets/location_picker_sheet.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/booking_wizard_state.dart';

/// Step 2 of Booking Wizard: Address Book sheet, street/notes fields, read-only city, & live coverage check (`CUST-11`).
class WizardStep2Location extends StatelessWidget {
  const WizardStep2Location({
    super.key,
    required this.state,
    required this.streetController,
    required this.notesController,
    required this.savedAddresses,
    required this.onSelectAddress,
    required this.onStreetChanged,
    required this.onNotesChanged,
    this.onServiceModeChanged,
    this.locationController,
    this.onLocationSynced,
  });

  final BookingWizardState state;
  final TextEditingController streetController;
  final TextEditingController notesController;
  final List<SavedAddress> savedAddresses;
  final ValueChanged<SavedAddress> onSelectAddress;
  final ValueChanged<String> onStreetChanged;
  final ValueChanged<String> onNotesChanged;
  final ValueChanged<String>? onServiceModeChanged;
  final LocationController? locationController;
  final VoidCallback? onLocationSynced;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final coverage = state.evaluateCoverage();
    final isCompactWidth = MediaQuery.sizeOf(context).width <= 420;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CoverageEvaluationCard(
          coverage: coverage,
          cityLabel: state.cityLabel,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Mode Layanan *',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: [
            Expanded(
              child: _ServiceModeOptionCard(
                cardKey: const ValueKey('wizard_service_mode_home'),
                title: 'Kunjungan Rumah',
                subtitle: 'Teknisi datang ke lokasi Anda',
                icon: PhosphorIconsFill.houseLine,
                selected: state.serviceMode != 'WORKSHOP',
                onTap: () => onServiceModeChanged?.call('HOME_VISIT'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ServiceModeOptionCard(
                cardKey: const ValueKey('wizard_service_mode_workshop'),
                title: 'Datang ke Bengkel',
                subtitle: 'Bawa unit ke bengkel mitra',
                icon: PhosphorIconsFill.storefront,
                selected: state.serviceMode == 'WORKSHOP',
                onTap: () => onServiceModeChanged?.call('WORKSHOP'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (isCompactWidth) ...[
          ServioButton.outline(
            key: const ValueKey('wizard_address_book_btn'),
            label: 'Pilih dari Buku Alamat',
            icon: PhosphorIconsRegular.addressBook,
            onPressed: () => _openAddressBookSheet(context),
          ),
          if (locationController != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              key: const ValueKey('wizard_change_city_gps_btn'),
              label: 'Ubah Kota / GPS',
              icon: PhosphorIconsRegular.compass,
              onPressed: () => _openLocationPickerSheet(context),
            ),
          ],
        ] else
          Row(
            children: [
              Expanded(
                child: ServioButton.outline(
                  key: const ValueKey('wizard_address_book_btn'),
                  label: 'Pilih dari Buku Alamat',
                  icon: PhosphorIconsRegular.addressBook,
                  onPressed: () => _openAddressBookSheet(context),
                ),
              ),
              if (locationController != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ServioButton.outline(
                    key: const ValueKey('wizard_change_city_gps_btn'),
                    label: 'Ubah Kota / GPS',
                    icon: PhosphorIconsRegular.compass,
                    onPressed: () => _openLocationPickerSheet(context),
                  ),
                ),
              ],
            ],
          ),
        const SizedBox(height: AppSpacing.lg),
        ServioTextField(
          key: const ValueKey('wizard_street_field'),
          controller: streetController,
          label: 'Alamat Jalan Lengkap *',
          hint: 'Contoh: Jl. Dharmawangsa Raya No. 18',
          helperText: 'Minimal 5 karakter',
          prefixIcon: PhosphorIconsRegular.mapPin,
          maxLines: 2,
          onChanged: onStreetChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const ValueKey('wizard_notes_field'),
          controller: notesController,
          label: 'Patokan / Catatan Lokasi (Opsional)',
          hint: 'Contoh: Rumah pagar hitam sebelah apotek',
          prefixIcon: PhosphorIconsRegular.notePencil,
          onChanged: onNotesChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Kota Layanan',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs + 2),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Row(
            children: [
              Icon(
                PhosphorIconsRegular.buildings,
                size: 18,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  state.cityLabel,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                state.cityCode,
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openAddressBookSheet(BuildContext context) async {
    final picked = await ServioBottomSheet.show<SavedAddress>(
      context,
      title: 'Buku Alamat',
      subtitle: 'Pilih alamat kunjungan teknisi tersimpan',
      child: savedAddresses.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'Belum ada alamat tersimpan. Isi alamat jalan secara manual.',
                style: context.servioText.bodySecondary.copyWith(
                  color: context.servioColors.textSecondary,
                ),
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final addr in savedAddresses) ...[
                  Builder(
                    builder: (_) {
                      final eval = state
                          .copyWith(
                            cityCode: addr.resolvedCityCode,
                            cityLabel: addr.city,
                            latitude: addr.latitude,
                            longitude: addr.longitude,
                          )
                          .evaluateCoverage();
                      return _AddressBookItemCard(
                        address: addr,
                        selected: addr.id == state.selectedAddressId,
                        coverage: eval,
                        onTap: () => Navigator.of(context).pop(addr),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            ),
    );
    if (picked != null) {
      onSelectAddress(picked);
    }
  }

  Future<void> _openLocationPickerSheet(BuildContext context) async {
    final ctrl = locationController;
    if (ctrl == null) return;
    final before = ctrl.activeLocation;
    await LocationPickerSheet.show(
      context,
      locationController: ctrl,
      isCustomer: true,
    );
    final after = ctrl.activeLocation;
    final changed =
        before.cityCode != after.cityCode ||
        before.latitude != after.latitude ||
        before.longitude != after.longitude ||
        before.selectedAddressId != after.selectedAddressId ||
        before.isGpsActive != after.isGpsActive ||
        before.label != after.label;
    if (changed) {
      onLocationSynced?.call();
    }
  }
}

class _CoverageEvaluationCard extends StatelessWidget {
  const _CoverageEvaluationCard({
    required this.coverage,
    required this.cityLabel,
  });

  final BookingCoverageEvaluation coverage;
  final String cityLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final accentColor = coverage.isCovered ? colors.success : colors.error;
    final bgColor =
        coverage.isCovered ? colors.successSubtle : colors.errorSubtle;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: accentColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: coverage.badgeLabel,
                tone: coverage.isCovered
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.error,
                icon: coverage.isCovered
                    ? PhosphorIconsFill.checkCircle
                    : PhosphorIconsFill.warningCircle,
              ),
              Text(
                '${coverage.code} • ${DistanceCalculator.formatDistance(coverage.distanceKm)}',
                style: AppTypography.tabularStyle(
                  textTheme.caption.copyWith(
                    color: accentColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            coverage.isCovered
                ? 'Lokasi Anda di $cityLabel berada dalam jangkauan layanan.'
                : 'Lokasi $cityLabel di luar area jangkauan layanan ini.',
            style: textTheme.bodyPrimary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            coverage.reason,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _AddressBookItemCard extends StatelessWidget {
  const _AddressBookItemCard({
    required this.address,
    required this.selected,
    required this.onTap,
    this.coverage,
  });

  final SavedAddress address;
  final bool selected;
  final VoidCallback onTap;
  final BookingCoverageEvaluation? coverage;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final eval = coverage;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardAll,
        child: Container(
          width: double.infinity,
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      address.label,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                  if (address.isDefault)
                    const StatusBadge(
                      label: 'Utama',
                      tone: StatusBadgeTone.primary,
                      compact: true,
                    ),
                ],
              ),
              if (eval != null) ...[
                const SizedBox(height: AppSpacing.xs),
                StatusBadge(
                  label: eval.isCovered
                      ? 'Dalam Jangkauan (±${DistanceCalculator.formatDistance(eval.distanceKm)})'
                      : 'Di Luar Jangkauan (±${DistanceCalculator.formatDistance(eval.distanceKm)})',
                  tone: eval.isCovered
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.error,
                  compact: true,
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${address.recipientName} • ${address.phone}',
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                address.fullAddress,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceModeOptionCard extends StatelessWidget {
  const _ServiceModeOptionCard({
    required this.cardKey,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final Key cardKey;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 72),
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: AppRadius.cardAll,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: selected ? colors.skyLight : colors.surfaceCard,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: selected ? colors.primaryBright : colors.border,
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: selected ? colors.primaryBright : colors.textSecondary,
                  ),
                  const Spacer(),
                  Icon(
                    selected
                        ? PhosphorIconsFill.radioButton
                        : PhosphorIconsRegular.circle,
                    size: 16,
                    color: selected ? colors.primaryBright : colors.textMuted,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
