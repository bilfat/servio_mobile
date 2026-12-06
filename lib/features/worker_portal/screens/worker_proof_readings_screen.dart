import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';

/// Technical Gauge Readings & Digital Signature Proof Sub-Page (`WORK-03`, `/worker/jobs/:jobId/proof`).
class WorkerProofReadingsScreen extends StatefulWidget {
  const WorkerProofReadingsScreen({
    super.key,
    required this.jobId,
    this.controller,
  });

  final String jobId;
  final WorkerPortalController? controller;

  @override
  State<WorkerProofReadingsScreen> createState() =>
      _WorkerProofReadingsScreenState();
}

class _WorkerProofReadingsScreenState extends State<WorkerProofReadingsScreen> {
  WorkerPortalController? _ownedController;
  late final TextEditingController _voltageController;
  late final TextEditingController _ampereController;
  late final TextEditingController _psiController;
  late final TextEditingController _tempController;
  late final TextEditingController _notesController;
  bool _confirmedAllChecks = false;
  bool _isSigned = false;
  String? _error;

  WorkerPortalController get _controller =>
      widget.controller ?? (_ownedController ??= WorkerPortalController());

  @override
  void initState() {
    super.initState();
    final initial = _controller.proofForJob(widget.jobId);
    _voltageController = TextEditingController(text: initial.voltage);
    _ampereController = TextEditingController(text: initial.currentAmpere);
    _psiController = TextEditingController(text: initial.freonPsi);
    _tempController = TextEditingController(text: initial.outputTemp);
    _notesController = TextEditingController(text: initial.technicianNotes);
    _confirmedAllChecks = initial.confirmedAllChecks;
    _isSigned = initial.isSigned;
  }

  @override
  void dispose() {
    _voltageController.dispose();
    _ampereController.dispose();
    _psiController.dispose();
    _tempController.dispose();
    _notesController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _saveProof() {
    if (_notesController.text.trim().length < 10) {
      setState(() => _error = 'Catatan teknisi minimal 10 karakter.');
      return;
    }
    if (!_confirmedAllChecks) {
      setState(
        () => _error = 'Centang konfirmasi semua poin uji telah diperiksa.',
      );
      return;
    }
    if (!_isSigned) {
      setState(
        () => _error = 'Ketuk kotak Tanda Tangan Digital pelanggan terlebih dahulu.',
      );
      return;
    }
    final current = _controller.proofForJob(widget.jobId);
    _controller.submitProofReadings(
      jobId: widget.jobId,
      voltage: _voltageController.text,
      currentAmpere: _ampereController.text,
      freonPsi: _psiController.text,
      outputTemp: _tempController.text,
      technicianNotes: _notesController.text,
      confirmedAllChecks: _confirmedAllChecks,
      isSigned: _isSigned,
      beforePhotos: current.beforePhotos,
      afterPhotos: current.afterPhotos,
    );
    setState(() => _error = null);
    FloatingToast.show(
      context,
      message: 'Bukti pembacaan alat uji & tanda tangan tersimpan.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final current = _controller.proofForJob(widget.jobId);

    return FocusedPageScaffold(
      title: 'Pembacaan Alat Uji & TTD',
      subtitle: 'Order ${widget.jobId}',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '1. Foto Before & After',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final b in current.beforePhotos)
                      StatusBadge(
                        label: 'BEFORE: $b',
                        tone: StatusBadgeTone.warning,
                        compact: true,
                      ),
                    for (final a in current.afterPhotos)
                      StatusBadge(
                        label: 'AFTER: $a',
                        tone: StatusBadgeTone.success,
                        compact: true,
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '2. Parameter Hasil Uji Alat Ukur',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_voltage_field'),
                        controller: _voltageController,
                        label: 'Tegangan (V)',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_ampere_field'),
                        controller: _ampereController,
                        label: 'Arus (A)',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_psi_field'),
                        controller: _psiController,
                        label: 'Tekanan Freon',
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_temp_field'),
                        controller: _tempController,
                        label: 'Suhu Output',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioTextField(
                  key: const Key('proof_notes_field'),
                  controller: _notesController,
                  label: 'Catatan Pengujian Teknisi (Min. 10 karakter) *',
                  maxLines: 3,
                  onChanged: (_) => setState(() => _error = null),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _confirmedAllChecks,
                  onChanged: (v) => setState(() {
                    _confirmedAllChecks = v ?? false;
                    _error = null;
                  }),
                  title: Text(
                    'Saya konfirmasi semua parameter keamanan dan uji jalan normal.',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '3. Tanda Tangan Digital Serah Terima Pelanggan',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  key: const Key('proof_signature_box'),
                  onTap: () => setState(() {
                    _isSigned = !_isSigned;
                    _error = null;
                  }),
                  borderRadius: AppRadius.cardAll,
                  child: Container(
                    height: 96,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _isSigned ? colors.successSubtle : colors.surfaceSoft,
                      borderRadius: AppRadius.cardAll,
                      border: Border.all(
                        color: _isSigned ? colors.success : colors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isSigned
                              ? PhosphorIconsFill.signature
                              : PhosphorIconsRegular.pencilSimpleLine,
                          size: 28,
                          color: _isSigned ? colors.success : colors.primaryBright,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _isSigned
                              ? 'Ditandatangani Pelanggan di Layar (Terverifikasi)'
                              : 'Ketuk area ini untuk tanda tangan serah terima',
                          style: textTheme.caption.copyWith(
                            color: _isSigned ? colors.success : colors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_error!, style: textTheme.caption.copyWith(color: colors.error)),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioButton.workerHighContrast(
            label: 'Simpan Bukti & Hasil Uji',
            icon: PhosphorIconsBold.checkCircle,
            workerTone: WorkerButtonTone.success,
            onPressed: _saveProof,
          ),
        ],
      ),
    );
  }
}

