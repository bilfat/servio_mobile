import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';

/// Resolved recipient & street payload returned by [CheckoutRecipientSheet].
class CheckoutRecipientDetails {
  const CheckoutRecipientDetails({
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
  });

  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
}

/// Mandatory shipping address card for [ProductCheckoutScreen] (`CUST-17`).
class CheckoutAddressCard extends StatelessWidget {
  const CheckoutAddressCard({
    super.key,
    required this.recipientName,
    required this.recipientPhone,
    required this.addressStreet,
    required this.cityLabel,
    required this.onChangeLocation,
    this.onEditRecipient,
    this.isGpsActive = false,
  });

  final String recipientName;
  final String recipientPhone;
  final String addressStreet;
  final String cityLabel;
  final VoidCallback onChangeLocation;
  final VoidCallback? onEditRecipient;
  final bool isGpsActive;

  /// Opens a modal bottom sheet to edit recipient name, phone, and street detail.
  static Future<CheckoutRecipientDetails?> showRecipientEditor(
    BuildContext context, {
    required String recipientName,
    required String recipientPhone,
    required String addressStreet,
  }) {
    return ServioBottomSheet.show<CheckoutRecipientDetails>(
      context,
      title: 'Detail Penerima',
      subtitle: 'Pastikan nama, nomor telepon, dan alamat jalan akurat',
      child: _RecipientEditorForm(
        initialName: recipientName,
        initialPhone: recipientPhone,
        initialStreet: addressStreet,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsFill.mapPin,
                      size: 20,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        'Alamat Pengiriman',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  key: const ValueKey('checkout_change_address_button'),
                  onPressed: onChangeLocation,
                  child: const Text('Ubah'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  recipientName,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  recipientPhone,
                  style: AppTypography.tabularStyle(
                    textTheme.bodySecondary.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (isGpsActive)
                  const StatusBadge(
                    label: 'GPS Aktif',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            addressStreet,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            cityLabel,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          if (onEditRecipient != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Edit Penerima',
              icon: PhosphorIconsRegular.pencilSimple,
              isExpanded: false,
              onPressed: onEditRecipient,
            ),
          ],
        ],
      ),
    );
  }
}

class _RecipientEditorForm extends StatefulWidget {
  const _RecipientEditorForm({
    required this.initialName,
    required this.initialPhone,
    required this.initialStreet,
  });

  final String initialName;
  final String initialPhone;
  final String initialStreet;

  @override
  State<_RecipientEditorForm> createState() => _RecipientEditorFormState();
}

class _RecipientEditorFormState extends State<_RecipientEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _streetController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _phoneController = TextEditingController(text: widget.initialPhone);
    _streetController = TextEditingController(text: widget.initialStreet);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _streetController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      CheckoutRecipientDetails(
        recipientName: _nameController.text.trim(),
        recipientPhone: _phoneController.text.trim(),
        addressStreet: _streetController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ServioTextField(
            controller: _nameController,
            label: 'Nama Penerima',
            hint: 'Masukkan nama lengkap penerima',
            prefixIcon: PhosphorIconsRegular.user,
            validator: (v) => FormValidators.validateRequired(v, 'Nama penerima'),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _phoneController,
            label: 'Nomor Telepon',
            hint: '08xxxxxxxxxx',
            prefixIcon: PhosphorIconsRegular.phone,
            keyboardType: TextInputType.phone,
            validator: FormValidators.validatePhone,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioTextField(
            controller: _streetController,
            label: 'Alamat Jalan & Patokan',
            hint: 'Nama jalan, nomor rumah, RT/RW',
            prefixIcon: PhosphorIconsRegular.house,
            maxLines: 2,
            validator: (v) =>
                FormValidators.validateRequired(v, 'Alamat jalan'),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Simpan Detail Penerima',
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
