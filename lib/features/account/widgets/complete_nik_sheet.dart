import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';

/// Modal sheet content for write-once 16-digit Customer NIK submission (`POST /identity/customer/nik`).
class CompleteNikSheet extends StatefulWidget {
  const CompleteNikSheet({super.key, required this.session});

  final AppSessionController session;

  @override
  State<CompleteNikSheet> createState() => _CompleteNikSheetState();
}

class _CompleteNikSheetState extends State<CompleteNikSheet> {
  final TextEditingController _nikController = TextEditingController();
  String? _errorMsg;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nikController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMsg = null;
    });
    final res = await widget.session.completeNik(_nikController.text);
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (!res.isSuccess) {
      setState(() => _errorMsg = res.message);
      return;
    }
    FloatingToast.show(
      context,
      message: res.message ?? 'NIK tersimpan permanen.',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ServioTextField(
          key: const Key('complete_nik_field'),
          controller: _nikController,
          label: 'Nomor Induk Kependudukan (NIK)',
          hint: 'Masukkan 16 digit angka e-KTP',
          errorText: _errorMsg,
          maxLength: 16,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (_) {
            if (_errorMsg != null) setState(() => _errorMsg = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.primary(
          label: 'Simpan NIK Permanen',
          icon: PhosphorIconsBold.shieldCheck,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}
