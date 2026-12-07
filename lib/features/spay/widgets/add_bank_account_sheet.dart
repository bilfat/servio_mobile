import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/spay_wallet_controller.dart';
import '../models/spay_models.dart';

/// Modal sheet to register a customer bank destination across 7 supported banks (`CUST-21`).
class AddBankAccountSheet extends StatefulWidget {
  const AddBankAccountSheet({super.key, required this.controller});

  final SPayWalletController controller;

  static Future<BankDestinationModel?> show(
    BuildContext context, {
    required SPayWalletController controller,
  }) {
    return ServioBottomSheet.show<BankDestinationModel>(
      context,
      title: 'Tambah Rekening Bank',
      subtitle: 'Rekening baru berstatus Menunggu Verifikasi sebelum pencairan',
      child: AddBankAccountSheet(controller: controller),
    );
  }

  @override
  State<AddBankAccountSheet> createState() => _AddBankAccountSheetState();
}

class _AddBankAccountSheetState extends State<AddBankAccountSheet> {
  final TextEditingController _accountController = TextEditingController();
  final TextEditingController _holderController = TextEditingController();
  SupportedBank _selectedBank = SupportedBank.bca;
  String? _accountError;
  String? _holderError;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _accountController.dispose();
    _holderController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    final digits = _accountController.text.replaceAll(RegExp(r'\D'), '');
    final holder = _holderController.text.trim();

    setState(() {
      _accountError = digits.length < 6
          ? 'Nomor rekening minimal 6 digit angka'
          : null;
      _holderError = holder.isEmpty
          ? 'Nama pemilik rekening wajib diisi'
          : null;
    });

    if (_accountError != null || _holderError != null) return;

    final BankDestinationModel? created;
    if (widget.controller.hasRemoteSupport) {
      setState(() => _isSubmitting = true);
      created = await widget.controller.addBankAccountRemote(
        bank: _selectedBank,
        accountNumber: digits,
        accountHolderName: holder,
      );
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      if (created == null) {
        FloatingToast.show(
          context,
          message:
              widget.controller.syncError ?? 'Gagal menambahkan rekening bank.',
          type: ToastType.error,
        );
        return;
      }
    } else {
      created = widget.controller.addBankAccount(
        bank: _selectedBank,
        accountNumber: digits,
        accountHolderName: holder,
      );
      if (created == null) return;
    }

    FloatingToast.show(
      context,
      message: 'Rekening ${created.bank.shortName} berhasil ditambahkan.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Pilih Bank Tujuan',
          style: textTheme.caption.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final bank in SupportedBank.values)
              InkWell(
                onTap: () => setState(() => _selectedBank = bank),
                borderRadius: AppRadius.pillAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: _selectedBank == bank
                          ? colors.skyLight
                          : colors.surfaceSoft,
                      borderRadius: AppRadius.pillAll,
                      border: Border.all(
                        color: _selectedBank == bank
                            ? colors.primaryBright
                            : colors.border,
                      ),
                    ),
                    child: Text(
                      bank.shortName,
                      style: textTheme.caption.copyWith(
                        color: _selectedBank == bank
                            ? colors.primaryBright
                            : colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioTextField(
          key: const Key('spay_bank_account_number_field'),
          controller: _accountController,
          label: 'Nomor Rekening (${_selectedBank.shortName})',
          hint: 'Contoh: 5420817890',
          errorText: _accountError,
          prefixIcon: PhosphorIconsRegular.creditCard,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) {
            if (_accountError != null) {
              setState(() => _accountError = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('spay_bank_holder_field'),
          controller: _holderController,
          label: 'Nama Pemilik Rekening',
          hint: 'Sesuai buku tabungan',
          errorText: _holderError,
          prefixIcon: PhosphorIconsRegular.user,
          textInputAction: TextInputAction.done,
          onChanged: (_) {
            if (_holderError != null) {
              setState(() => _holderError = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Simpan Rekening',
          icon: PhosphorIconsBold.check,
          onPressed: _submit,
        ),
      ],
    );
  }
}
