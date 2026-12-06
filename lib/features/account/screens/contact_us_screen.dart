import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/form_validators.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';
import '../models/account_feature_models.dart';

/// Quick contacts & support ticket submission generating simulated `SRV-TCK-XXXXXX` (`/contact`, `CUST-27`).
class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  AccountHubController? _ownedController;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _orderController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  String _category = 'Garansi';
  SupportTicketModel? _lastTicket;
  String? _nameErr;
  String? _emailErr;
  String? _subjectErr;
  String? _messageErr;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _orderController.dispose();
    _subjectController.dispose();
    _messageController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() {
      _nameErr = FormValidators.validateRequired(_nameController.text, 'Nama');
      _emailErr = FormValidators.validateEmail(_emailController.text);
      _subjectErr = FormValidators.validateRequired(
        _subjectController.text,
        'Subjek',
      );
      _messageErr = FormValidators.validateRequired(
        _messageController.text,
        'Pesan',
      );
    });
    if (_nameErr != null ||
        _emailErr != null ||
        _subjectErr != null ||
        _messageErr != null) {
      return;
    }

    final ticket = _controller.submitSupportTicket(
      name: _nameController.text,
      email: _emailController.text,
      category: _category,
      subject: _subjectController.text,
      message: _messageController.text,
    );
    if (ticket == null) return;

    setState(() => _lastTicket = ticket);
    FloatingToast.show(
      context,
      message: 'Tiket ${ticket.ticketNumber} berhasil dikirim.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Hubungi Kami',
      subtitle: 'Kirim tiket bantuan atau hubungi kanal resmi SERVIO',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: const [
              StatusBadge(
                label: 'Call Center 1500-789',
                tone: StatusBadgeTone.info,
                icon: PhosphorIconsRegular.phone,
                compact: true,
              ),
              StatusBadge(
                label: 'support@servio.id',
                tone: StatusBadgeTone.info,
                icon: PhosphorIconsRegular.envelope,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (_lastTicket != null) ...[
            Container(
              padding: AppSpacing.cardPadding,
              decoration: BoxDecoration(
                color: colors.successSubtle,
                borderRadius: AppRadius.cardAll,
                border: Border.all(color: colors.success.withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tiket Berhasil Dibuat: ${_lastTicket!.ticketNumber}',
                    style: textTheme.h3.copyWith(color: colors.success),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Kategori: ${_lastTicket!.category} · Subjek: ${_lastTicket!.subject}',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ServioTextField(
                  key: const Key('contact_name_field'),
                  controller: _nameController,
                  label: 'Nama Lengkap',
                  errorText: _nameErr,
                ),
                const SizedBox(height: AppSpacing.md),
                ServioTextField(
                  key: const Key('contact_email_field'),
                  controller: _emailController,
                  label: 'Email Aktif',
                  keyboardType: TextInputType.emailAddress,
                  errorText: _emailErr,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Kategori Bantuan',
                    border: OutlineInputBorder(
                      borderRadius: AppRadius.inputAll,
                      borderSide: BorderSide(color: colors.border),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'Garansi', child: Text('Garansi')),
                    DropdownMenuItem(
                      value: 'Pembayaran',
                      child: Text('Pembayaran & S-Pay'),
                    ),
                    DropdownMenuItem(value: 'Teknisi', child: Text('Teknisi')),
                    DropdownMenuItem(value: 'Lainnya', child: Text('Lainnya')),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _category = val);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ServioTextField(
                  controller: _orderController,
                  label: 'ID Order Terkait (Opsional)',
                ),
                const SizedBox(height: AppSpacing.md),
                ServioTextField(
                  key: const Key('contact_subject_field'),
                  controller: _subjectController,
                  label: 'Subjek Tiket',
                  errorText: _subjectErr,
                ),
                const SizedBox(height: AppSpacing.md),
                ServioTextField(
                  key: const Key('contact_message_field'),
                  controller: _messageController,
                  label: 'Pesan Kendala',
                  maxLines: 3,
                  errorText: _messageErr,
                ),
                const SizedBox(height: AppSpacing.lg),
                ServioButton.primary(
                  label: 'Kirim Tiket Bantuan',
                  icon: PhosphorIconsBold.paperPlaneRight,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
