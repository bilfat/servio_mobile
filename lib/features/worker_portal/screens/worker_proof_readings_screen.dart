import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_portal_controller.dart';
import '../widgets/worker_photo_gallery_field.dart';

/// Technical Proof & Quality Test Readings screen (`/worker/jobs/:id/proof`).
class WorkerProofReadingsScreen extends StatefulWidget {
  const WorkerProofReadingsScreen({
    super.key,
    required this.jobId,
    required this.controller,
  });

  final String jobId;
  final WorkerPortalController controller;

  @override
  State<WorkerProofReadingsScreen> createState() =>
      _WorkerProofReadingsScreenState();
}

class _WorkerProofReadingsScreenState extends State<WorkerProofReadingsScreen> {
  late final TextEditingController _voltageController;
  late final TextEditingController _ampereController;
  late final TextEditingController _psiController;
  late final TextEditingController _tempController;
  late final TextEditingController _notesController;
  late final List<String> _beforePhotos;
  late final List<String> _afterPhotos;
  late bool _confirmedChecks;
  late bool _isSigned;
  String? _error;

  static const _benchmarks = <({String param, String std})>[
    (param: 'Tegangan Listrik', std: '220V ± 10%'),
    (param: 'Arus Operasional', std: '3.5 - 4.2 A'),
    (param: 'Tekanan Freon', std: '135 - 150 PSI'),
    (param: 'Suhu Evaporator', std: '< 18°C'),
  ];

  @override
  void initState() {
    super.initState();
    final initial = widget.controller.proofForJob(widget.jobId);
    _voltageController = TextEditingController(text: initial.voltage);
    _ampereController = TextEditingController(text: initial.currentAmpere);
    _psiController = TextEditingController(text: initial.freonPsi);
    _tempController = TextEditingController(text: initial.outputTemp);
    _notesController = TextEditingController(text: initial.technicianNotes);
    _beforePhotos = List<String>.from(initial.beforePhotos);
    _afterPhotos = List<String>.from(initial.afterPhotos);
    _confirmedChecks = initial.confirmedAllChecks;
    _isSigned = initial.isSigned;
  }

  @override
  void dispose() {
    _voltageController.dispose();
    _ampereController.dispose();
    _psiController.dispose();
    _tempController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_beforePhotos.isEmpty || _afterPhotos.isEmpty) {
      setState(() => _error = 'Foto Before dan After minimal masing-masing 1.');
      return;
    }
    if (_notesController.text.trim().length < 10 ||
        !_confirmedChecks ||
        !_isSigned) {
      setState(() {
        _error =
            'Lengkapi catatan (>=10 karakter), checklist konfirmasi, dan tanda tangan pelanggan.';
      });
      return;
    }
    final job = widget.controller.findJobById(widget.jobId);
    widget.controller.saveProofWithOrderSync(
      jobId: widget.jobId,
      voltage: _voltageController.text,
      currentAmpere: _ampereController.text,
      freonPsi: _psiController.text,
      outputTemp: _tempController.text,
      technicianNotes: _notesController.text,
      confirmedAllChecks: _confirmedChecks,
      isSigned: _isSigned,
      beforePhotos: _beforePhotos,
      afterPhotos: _afterPhotos,
      customerSignedName: job?.customerName,
    );
    setState(() => _error = null);
    FloatingToast.show(
      context,
      message: 'Bukti kerja dan parameter teknis berhasil disimpan ke order!',
      type: ToastType.success,
    );
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final labelStyle = textTheme.bodySecondary.copyWith(
      fontWeight: FontWeight.w700,
      color: colors.textPrimary,
    );
    final job = widget.controller.findJobById(widget.jobId);
    final customerName = job?.customerName ?? 'Pelanggan Servio';

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: const Text('Bukti Kerja & Parameter Uji')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WorkerPhotoGalleryField(
                  title: 'Foto Kondisi Awal (Before)',
                  photos: _beforePhotos,
                  kind: ServioPhotoArtKind.before,
                  addPrefix: 'proof_before_',
                  addButtonKey: const Key('proof_add_before_photo_btn'),
                  addButtonLabel: 'Tambah Foto Before',
                  onAddPhoto: (name) =>
                      setState(() => _beforePhotos.add(name)),
                  onRemoveAt: (idx) =>
                      setState(() => _beforePhotos.removeAt(idx)),
                ),
                const SizedBox(height: AppSpacing.md),
                WorkerPhotoGalleryField(
                  title: 'Foto Hasil Akhir (After)',
                  photos: _afterPhotos,
                  kind: ServioPhotoArtKind.after,
                  addPrefix: 'proof_after_',
                  addButtonKey: const Key('proof_add_after_photo_btn'),
                  addButtonLabel: 'Tambah Foto After',
                  onAddPhoto: (name) => setState(() => _afterPhotos.add(name)),
                  onRemoveAt: (idx) =>
                      setState(() => _afterPhotos.removeAt(idx)),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Parameter Uji Teknis', style: textTheme.h3),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_voltage_field'),
                        controller: _voltageController,
                        label: 'Tegangan (V)',
                        hint: '224 V',
                        suffix: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: Text('V', style: labelStyle),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_ampere_field'),
                        controller: _ampereController,
                        label: 'Arus (A)',
                        hint: '3.8 A',
                        suffix: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: Text('A', style: labelStyle),
                        ),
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
                        label: 'Freon (PSI)',
                        hint: '140 PSI',
                        suffix: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: Text('PSI', style: labelStyle),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: ServioTextField(
                        key: const Key('proof_temp_field'),
                        controller: _tempController,
                        label: 'Suhu Output (°C)',
                        hint: '16.2 °C',
                        suffix: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.xs),
                          child: Text('°C', style: labelStyle),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tabel Acuan Standar Layanan Servio',
                        style: labelStyle,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      for (final b in _benchmarks)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text(b.param, style: textTheme.caption)),
                            const SizedBox(width: AppSpacing.xs),
                            Text(
                              b.std,
                              style: textTheme.caption.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.success,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ServioTextField(
                  key: const Key('proof_notes_field'),
                  controller: _notesController,
                  label: 'Catatan Teknis & Hasil Inspeksi *',
                  maxLines: 3,
                ),
                const SizedBox(height: AppSpacing.xs),
                CheckboxListTile(
                  value: _confirmedChecks,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    'Seluruh pengujian keselamatan & fungsi unit lulus SOP',
                    style: textTheme.bodySecondary,
                  ),
                  onChanged: (v) =>
                      setState(() => _confirmedChecks = v ?? false),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Tanda Tangan Serah Terima ($customerName)',
                  style: textTheme.h3,
                ),
                if (_isSigned)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => setState(() => _isSigned = false),
                      icon: const Icon(
                        PhosphorIconsRegular.arrowCounterClockwise,
                        size: 14,
                      ),
                      label: const Text('Hapus & Tanda Tangani Ulang'),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                InkWell(
                  key: const Key('proof_signature_box'),
                  onTap: () => setState(() => _isSigned = true),
                  borderRadius: AppRadius.inputAll,
                  child: Container(
                    height: 92,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: colors.surfaceSoft,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(
                        color: _isSigned ? colors.success : colors.border,
                      ),
                    ),
                    child: Center(
                      child: _isSigned
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  PhosphorIconsFill.checkCircle,
                                  color: colors.success,
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Flexible(
                                  child: Text(
                                    'Ditandatangani $customerName (Tervalidasi)',
                                    style: labelStyle.copyWith(
                                      color: colors.success,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Text(
                              'Ketuk kotak ini untuk simulasi tanda tangan $customerName',
                              style: textTheme.caption.copyWith(
                                color: colors.textMuted,
                              ),
                              textAlign: TextAlign.center,
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(_error!, style: textTheme.caption.copyWith(color: colors.error)),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioButton.workerHighContrast(
            label: 'Simpan Bukti & Hasil Uji',
            icon: PhosphorIconsRegular.floppyDisk,
            onPressed: _submit,
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.center,
            child: StatusBadge(
              label: _isSigned ? 'Siap Disinkronkan ke Order' : 'Menunggu TTD',
              tone: _isSigned ? StatusBadgeTone.success : StatusBadgeTone.warning,
              compact: true,
            ),
          ),
        ],
        ),
      ),
    );
  }
}
