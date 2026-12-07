import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_portal_models.dart';
import 'worker_photo_gallery_field.dart';

/// Dedicated read/execute detail scaffold when a worker opens a Warranty Rework item (`rwk-*`).
class WorkerReworkDetailView extends StatelessWidget {
  const WorkerReworkDetailView({
    super.key,
    required this.rework,
    required this.onAdvanceStatus,
    required this.onOpenCompleteModal,
    required this.onChatCustomer,
  });

  final WorkerWarrantyReworkModel rework;
  final VoidCallback onAdvanceStatus;
  final VoidCallback onOpenCompleteModal;
  final VoidCallback onChatCustomer;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (rework.status) {
      WorkerReworkStatus.assigned => StatusBadgeTone.warning,
      WorkerReworkStatus.accepted => StatusBadgeTone.info,
      WorkerReworkStatus.otw ||
      WorkerReworkStatus.inProgress => StatusBadgeTone.primary,
      WorkerReworkStatus.done => StatusBadgeTone.success,
    };

    return FocusedPageScaffold(
      title: 'Perbaikan Garansi ${rework.caseNumber}',
      subtitle: rework.serviceTitle,
      actions: [
        IconButton(
          onPressed: onChatCustomer,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          tooltip: 'Chat Pelanggan',
          icon: Icon(
            PhosphorIconsRegular.chatCircleText,
            color: colors.primaryBright,
          ),
        ),
      ],
      bottomBar: KeyedSubtree(
        key: const Key('worker_job_sticky_footer'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: _buildStickyAction(),
        ),
      ),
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
            borderRadius: AppRadius.heroAll,
            padding: AppSpacing.heroPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const StatusBadge(
                      label: 'Garansi Rp 0',
                      tone: StatusBadgeTone.warning,
                      compact: true,
                    ),
                    StatusBadge(
                      label: rework.status.labelId,
                      tone: tone,
                      compact: true,
                    ),
                    if (rework.slaDeadlineAtLabel != null &&
                        rework.slaDeadlineAtLabel!.trim().isNotEmpty)
                      StatusBadge(
                        label: rework.slaDeadlineAtLabel!.trim(),
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  rework.serviceTitle,
                  style: textTheme.h2.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Referensi Order: ${rework.orderNumber} · ${rework.providerName}',
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keluhan & Foto Pelanggan',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  rework.complaintText,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Solusi Diminta: ${rework.requestedSolution.trim().toUpperCase() == 'REWORK' ? 'Perbaikan Ulang (Rp 0)' : rework.requestedSolution}',
                  style: textTheme.caption.copyWith(
                    color: colors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (rework.evidencePhotos.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (var i = 0; i < rework.evidencePhotos.length; i++)
                        SizedBox(
                          width: 112,
                          child: InkWell(
                            onTap: () => showServioPhotoLightbox(
                              context,
                              label: rework.evidencePhotos[i],
                              kind: ServioPhotoArtKind.damage,
                              badgeText: 'Bukti #${i + 1}',
                            ),
                            borderRadius: AppRadius.inputAll,
                            child: ServioPhotoPreviewArt(
                              label: rework.evidencePhotos[i],
                              kind: ServioPhotoArtKind.damage,
                              badgeText: '#${i + 1}',
                              height: 76,
                              showFooterLabel: true,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jadwal, Alamat & Instruksi Bengkel',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                _DetailLine(
                  icon: PhosphorIconsRegular.user,
                  label: '${rework.customerName} · ${rework.customerPhone}',
                ),
                const SizedBox(height: AppSpacing.xs),
                _DetailLine(
                  icon: PhosphorIconsRegular.mapPin,
                  label: '${rework.addressStreet}, ${rework.cityLabel}',
                ),
                const SizedBox(height: AppSpacing.xs),
                _DetailLine(
                  icon: PhosphorIconsRegular.calendar,
                  label:
                      '${rework.scheduleDateLabel} · ${rework.scheduleTimeLabel}',
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: colors.surfaceSoft,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Text(
                    rework.providerInstructions,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (rework.status == WorkerReworkStatus.done) ...[
            const SizedBox(height: AppSpacing.md),
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hasil Perbaikan Garansi',
                    style: textTheme.h3.copyWith(color: colors.success),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    rework.completionNote ?? 'Perbaikan garansi selesai.',
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (rework.completionPhoto != null &&
                      rework.completionPhoto!.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: 120,
                      child: InkWell(
                        onTap: () => showServioPhotoLightbox(
                          context,
                          label: rework.completionPhoto!,
                          kind: ServioPhotoArtKind.work,
                          badgeText: 'Selesai',
                        ),
                        borderRadius: AppRadius.inputAll,
                        child: ServioPhotoPreviewArt(
                          label: rework.completionPhoto!,
                          kind: ServioPhotoArtKind.work,
                          badgeText: 'Selesai',
                          height: 80,
                          showFooterLabel: true,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStickyAction() {
    return switch (rework.status) {
      WorkerReworkStatus.assigned => ServioButton.workerHighContrast(
        label: 'Terima Tugas Garansi',
        icon: PhosphorIconsBold.check,
        workerTone: WorkerButtonTone.success,
        onPressed: onAdvanceStatus,
      ),
      WorkerReworkStatus.accepted => ServioButton.workerHighContrast(
        label: 'Berangkat ke Lokasi',
        icon: PhosphorIconsBold.navigationArrow,
        onPressed: onAdvanceStatus,
      ),
      WorkerReworkStatus.otw => ServioButton.workerHighContrast(
        label: 'Tiba & Mulai Perbaikan',
        icon: PhosphorIconsBold.mapPin,
        workerTone: WorkerButtonTone.warning,
        onPressed: onAdvanceStatus,
      ),
      WorkerReworkStatus.inProgress => ServioButton.workerHighContrast(
        label: 'Selesaikan Perbaikan Garansi',
        icon: PhosphorIconsBold.checkCircle,
        workerTone: WorkerButtonTone.success,
        onPressed: onOpenCompleteModal,
      ),
      WorkerReworkStatus.done => const ServioButton.outline(
        label: 'Perbaikan Garansi Selesai (Rp 0)',
        icon: PhosphorIconsRegular.sealCheck,
        onPressed: null,
      ),
    };
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: colors.primaryBright),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            label,
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
