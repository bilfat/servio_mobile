import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../location/models/saved_address.dart';
import '../../location/widgets/address_cascading_form.dart';

/// Address Book CRUD section on `ProfileDetailScreen` (`CUST-27`).
class AddressBookSection extends StatelessWidget {
  const AddressBookSection({
    super.key,
    required this.locationController,
  });

  final LocationController locationController;

  void _openAddEditSheet(BuildContext context, {SavedAddress? editing}) {
    ServioBottomSheet.show<void>(
      context,
      title: editing == null
          ? 'Tambah Alamat Baru'
          : 'Ubah Alamat (${editing.label})',
      subtitle: 'Pilih wilayah lengkap Indonesia hingga kelurahan & pin peta',
      child: AddressCascadingForm(
        isCustomer: true,
        initialAddress: editing,
        requireRecipientFields: true,
        onSubmit: (created) {
          final merged = editing == null
              ? created
              : created.copyWith(id: editing.id);
          locationController.addAddress(merged);
          if (merged.isDefault) {
            locationController.setDefaultAddress(merged.id);
          }
          FloatingToast.show(
            context,
            message: editing == null
                ? 'Alamat baru ditambahkan.'
                : 'Alamat ${merged.label} diperbarui.',
            type: ToastType.success,
          );
          Navigator.of(context).pop();
        },
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, SavedAddress address) async {
    if (locationController.savedAddresses.length <= 1) {
      FloatingToast.show(
        context,
        message: 'Minimal satu alamat tersimpan harus dipertahankan.',
        type: ToastType.warning,
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Hapus Alamat?'),
        content: Text('Yakin ingin menghapus alamat "${address.label}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      locationController.removeAddress(address.id);
      FloatingToast.show(
        context,
        message: 'Alamat "${address.label}" dihapus.',
        type: ToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final addresses = locationController.savedAddresses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Text(
                'Buku Alamat Saya (${addresses.length})',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              ServioButton.outline(
                label: 'Tambah Alamat',
                icon: PhosphorIconsBold.plus,
                isExpanded: false,
                onPressed: () => _openAddEditSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final address in addresses) ...[
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            address.label,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          if (address.isDefault)
                            const StatusBadge(
                              label: 'Alamat Utama',
                              tone: StatusBadgeTone.success,
                              compact: true,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _confirmDelete(context, address),
                      tooltip: 'Hapus alamat',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        PhosphorIconsRegular.trash,
                        size: 20,
                        color: colors.error,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${address.recipientName} · ${address.phone}',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  address.fullAddress,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Koordinat: ${address.latitude.toStringAsFixed(4)}, ${address.longitude.toStringAsFixed(4)}',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textMuted),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (!address.isDefault)
                      ServioButton.secondary(
                        label: 'Jadikan Utama',
                        isExpanded: false,
                        onPressed: () {
                          locationController.setDefaultAddress(address.id);
                          FloatingToast.show(
                            context,
                            message:
                                '"${address.label}" ditetapkan sebagai Alamat Utama.',
                            type: ToastType.success,
                          );
                        },
                      ),
                    ServioButton.outline(
                      label: 'Ubah',
                      isExpanded: false,
                      onPressed: () =>
                          _openAddEditSheet(context, editing: address),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
