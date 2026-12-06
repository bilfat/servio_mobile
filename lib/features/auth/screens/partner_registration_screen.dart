import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/state/app_session_controller.dart';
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

/// Public partner onboarding & application status screen (`/registration` & `/registration/status`).
class PartnerRegistrationScreen extends StatefulWidget {
  const PartnerRegistrationScreen({
    super.key,
    required this.session,
    this.initialTab = 0,
  });

  final AppSessionController session;
  final int initialTab;

  @override
  State<PartnerRegistrationScreen> createState() =>
      _PartnerRegistrationScreenState();
}

class _PartnerRegistrationScreenState extends State<PartnerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _businessController = TextEditingController();
  final _cityController = TextEditingController(text: 'Jakarta Selatan');
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _lookupController = TextEditingController(text: 'REG-2026-881');

  late int _tabIndex;
  String _partnerType = 'PROVIDER';
  bool _hasNibDoc = false;
  String _lastSubmittedId = 'REG-2026-881';
  String _lastSubmittedBusiness = 'Bengkel AC Sejahtera';
  int _lookupStage = 1;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab.clamp(0, 1);
    final user = widget.session.currentUser;
    if (user != null) {
      _emailController.text = user.email;
      _phoneController.text = user.phone;
    }
  }

  @override
  void dispose() {
    _businessController.dispose();
    _cityController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _lookupController.dispose();
    super.dispose();
  }

  void _submitApplication() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final generatedId =
        'REG-2026-${(DateTime.now().millisecond % 900 + 100)}';
    setState(() {
      _lastSubmittedId = generatedId;
      _lastSubmittedBusiness = _businessController.text.trim();
      _lookupController.text = generatedId;
      _lookupStage = 1;
      _tabIndex = 1;
    });
    FloatingToast.show(
      context,
      message: 'Pengajuan mitra $generatedId diterima untuk verifikasi.',
      type: ToastType.success,
    );
  }

  void _checkStatus() {
    final code = _lookupController.text.trim().toUpperCase();
    setState(() {
      if (code.contains('APPROVED') || code.endsWith('0')) {
        _lookupStage = 3;
      } else if (code.contains('DOC') || code.endsWith('2')) {
        _lookupStage = 2;
      } else {
        _lookupStage = 1;
      }
    });
    FloatingToast.show(
      context,
      message: 'Status pengajuan $code diperbarui.',
      type: ToastType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Kemitraan SERVIO',
      subtitle: 'Pendaftaran Bengkel Jasa & Toko Sparepart',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const ValueKey('partner_tab_apply'),
                  label: const Text('Ajukan Kemitraan'),
                  selected: _tabIndex == 0,
                  onSelected: (_) => setState(() => _tabIndex = 0),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ChoiceChip(
                  key: const ValueKey('partner_tab_status'),
                  label: const Text('Cek Status'),
                  selected: _tabIndex == 1,
                  onSelected: (_) => setState(() => _tabIndex = 1),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_tabIndex == 0)
            Form(
              key: _formKey,
              child: GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Formulir Mitra Baru',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Bergabung menjadi penyedia jasa teknisi resmi atau toko sparepart di kota Anda.',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      children: [
                        ChoiceChip(
                          label: const Text('Provider Jasa'),
                          selected: _partnerType == 'PROVIDER',
                          onSelected: (_) =>
                              setState(() => _partnerType = 'PROVIDER'),
                        ),
                        ChoiceChip(
                          label: const Text('Merchant Sparepart'),
                          selected: _partnerType == 'MERCHANT',
                          onSelected: (_) =>
                              setState(() => _partnerType = 'MERCHANT'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      key: const ValueKey('partner_business_field'),
                      controller: _businessController,
                      label: 'Nama Bengkel / Toko *',
                      hint: 'Contoh: Bengkel Dingin Sentosa',
                      prefixIcon: PhosphorIconsRegular.storefront,
                      validator: (v) =>
                          FormValidators.validateRequired(v, 'Nama usaha'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      controller: _cityController,
                      label: 'Kota Operasional *',
                      prefixIcon: PhosphorIconsRegular.mapPin,
                      validator: (v) =>
                          FormValidators.validateRequired(v, 'Kota operasional'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      controller: _emailController,
                      label: 'Email Bisnis *',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: PhosphorIconsRegular.envelope,
                      validator: FormValidators.validateEmail,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioTextField(
                      controller: _phoneController,
                      label: 'Nomor WhatsApp Aktif *',
                      keyboardType: TextInputType.phone,
                      prefixIcon: PhosphorIconsRegular.phone,
                      validator: FormValidators.validatePhone,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _hasNibDoc = true);
                        FloatingToast.show(
                          context,
                          message: 'Dokumen KTP & NIB usaha dilampirkan.',
                          type: ToastType.info,
                        );
                      },
                      icon: Icon(
                        _hasNibDoc
                            ? PhosphorIconsFill.checkCircle
                            : PhosphorIconsRegular.fileArrowUp,
                      ),
                      label: Text(
                        _hasNibDoc
                            ? 'KTP & NIB Usaha Terlampir ✓'
                            : 'Lampirkan KTP & NIB (Simulasi)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    ServioButton.primary(
                      key: const ValueKey('partner_submit_btn'),
                      label: 'Kirim Pengajuan Kemitraan',
                      useBrandGradient: true,
                      onPressed: _submitApplication,
                    ),
                  ],
                ),
              ),
            )
          else
            GlassContainer(
              key: const ValueKey('partner_status_card'),
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Lacak Status Pengajuan Mitra',
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ServioTextField(
                    key: const ValueKey('partner_lookup_field'),
                    controller: _lookupController,
                    label: 'Nomor Registrasi',
                    hint: 'Contoh: REG-2026-881',
                    prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ServioButton.outline(
                    label: 'Periksa Status',
                    onPressed: _checkStatus,
                  ),
                  Divider(height: AppSpacing.xl, color: colors.border),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        '$_lastSubmittedBusiness ($_lastSubmittedId)',
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      StatusBadge(
                        label: _lookupStage >= 3
                            ? 'Disetujui'
                            : _lookupStage == 2
                            ? 'Verifikasi Lapangan'
                            : 'Sedang Ditinjau',
                        tone: _lookupStage >= 3
                            ? StatusBadgeTone.success
                            : StatusBadgeTone.info,
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _StatusStepRow(
                    title: '1. Berkas Diterima Sistem',
                    done: _lookupStage >= 1,
                  ),
                  _StatusStepRow(
                    title: '2. Verifikasi Dokumen KTP & NIB',
                    done: _lookupStage >= 2,
                  ),
                  _StatusStepRow(
                    title: '3. Aktivasi Akun Bengkel / Merchant',
                    done: _lookupStage >= 3,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusStepRow extends StatelessWidget {
  const _StatusStepRow({required this.title, required this.done});

  final String title;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Icon(
            done
                ? PhosphorIconsFill.checkCircle
                : PhosphorIconsRegular.clock,
            size: 18,
            color: done ? colors.success : colors.textMuted,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: textTheme.bodySecondary.copyWith(
                color: done ? colors.textPrimary : colors.textSecondary,
                fontWeight: done ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
