import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'work_proof_card.dart';

/// Shopee-style Card 3 displaying selected service, warranty, device unit, complaint, photos & review (`05B`).
class ServiceSelectedDetailCard extends StatelessWidget {
  const ServiceSelectedDetailCard({
    super.key,
    required this.order,
    this.onOpenSummary,
    this.onOpenFullReview,
  });

  final ServiceOrderModel order;
  final VoidCallback? onOpenSummary;
  final VoidCallback? onOpenFullReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isCompleted = order.mainStatus == ServiceOrderMainStatus.completed;
    final categoryLabel =
        order.subcategoryName ?? order.categoryName ?? 'Layanan Jasa';
    final serviceModeLabel = order.serviceMode == 'WORKSHOP'
        ? 'Bengkel / Workshop'
        : 'Kunjungan ke Rumah';
    final domainPalette = ServioDomainPalette.resolve(
      colors,
      order.categoryName ?? order.serviceTitle,
    );

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsFill.wrench,
                size: 18,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Layanan yang Dipilih',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              if (onOpenSummary != null)
                _SummaryChipButton(onTap: onOpenSummary!),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 64,
                child: ServioPhotoPreviewArt(
                  label: order.serviceThumbnailLabel ?? order.serviceTitle,
                  kind: ServioPhotoArtKind.work,
                  height: 64,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: domainPalette.background,
                            borderRadius: AppRadius.xsAll,
                            border: Border.all(color: domainPalette.border),
                          ),
                          child: Text(
                            categoryLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.microLabel.copyWith(
                              color: domainPalette.foreground,
                            ),
                          ),
                        ),
                        Text(
                          serviceModeLabel,
                          style: textTheme.caption.copyWith(
                            color: colors.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      order.serviceTitle,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsBold.buildings,
                          size: 13,
                          color: colors.primaryBright,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            order.providerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (order.warrantyDays > 0) ...[
            StatusBadge(
              label:
                  'Garansi ${order.warrantyDays} Hari Servio${isCompleted ? ' (Aktif)' : ''}',
              icon: PhosphorIconsFill.shieldCheck,
              tone: isCompleted
                  ? StatusBadgeTone.success
                  : StatusBadgeTone.info,
              compact: true,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              isCompleted
                  ? 'Garansi purnajual aktif selama ${order.warrantyDays} hari kalender untuk kendala komponen yang sama.'
                  : 'Terproteksi garansi purnajual ${order.warrantyDays} hari setelah pekerjaan dikonfirmasi selesai.',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ] else
            const StatusBadge(
              label: 'Tanpa Garansi Tambahan',
              tone: StatusBadgeTone.neutral,
              compact: true,
            ),
          Divider(height: AppSpacing.xl, color: colors.border),
          _UnitComplaintRow(
            icon: PhosphorIconsRegular.devices,
            label: 'Unit / Perangkat',
            value: order.brand,
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keluhan Awal Pelanggan',
                  style: textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  order.issueDetails,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                if (order.symptoms.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final symptom in order.symptoms)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceCard,
                            borderRadius: AppRadius.xsAll,
                            border: Border.all(color: colors.border),
                          ),
                          child: Text(
                            symptom,
                            style: textTheme.microLabel.copyWith(
                              color: colors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
                if (order.attachmentNames.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Foto Keluhan (Ketuk untuk Perbesar)',
                    style: textTheme.microLabel.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final fileName in order.attachmentNames)
                        SizedBox(
                          width: 120,
                          child: Material(
                            type: MaterialType.transparency,
                            borderRadius: AppRadius.inputAll,
                            child: InkWell(
                              onTap: () {
                                AppMotion.lightHaptic();
                                showProofPhotoPreviewSheet(
                                  context,
                                  stageTag: 'KELUHAN',
                                  fileName: fileName,
                                );
                              },
                              borderRadius: AppRadius.inputAll,
                              child: ServioPhotoPreviewArt(
                                label: fileName,
                                kind: ServioPhotoArtKind.before,
                                badgeText: 'KELUHAN',
                                height: 72,
                                showFooterLabel: true,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (order.customerRating != null) ...[
            const SizedBox(height: AppSpacing.md),
            _CustomerReviewBox(
              order: order,
              onOpenFullReview: onOpenFullReview,
            ),
          ] else if (isCompleted && onOpenFullReview != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onOpenFullReview,
                icon: const Icon(PhosphorIconsRegular.starHalf, size: 16),
                label: const Text('Lihat Halaman Ulasan Lengkap'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryChipButton extends StatelessWidget {
  const _SummaryChipButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: InkWell(
          onTap: () {
            AppMotion.lightHaptic();
            onTap();
          },
          borderRadius: AppRadius.pillAll,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs + 2,
              ),
              decoration: BoxDecoration(
                color: colors.skyLight,
                borderRadius: AppRadius.pillAll,
                border: Border.all(
                  color: colors.primaryBright.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsRegular.fileText,
                    size: 14,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Ringkasan A–I',
                    style: textTheme.microLabel.copyWith(
                      color: colors.primaryBright,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UnitComplaintRow extends StatelessWidget {
  const _UnitComplaintRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: colors.textMuted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.microLabel.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CustomerReviewBox extends StatelessWidget {
  const _CustomerReviewBox({required this.order, this.onOpenFullReview});

  final ServiceOrderModel order;
  final VoidCallback? onOpenFullReview;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.star,
                    size: 16,
                    color: colors.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'Ulasan Anda (${order.customerRating}★)',
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (order.customerReviewedAtLabel != null)
                Text(
                  order.customerReviewedAtLabel!,
                  style: textTheme.microLabel.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          if (order.customerReview != null &&
              order.customerReview!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              order.customerReview!,
              style: textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
              ),
            ),
          ],
          if (order.customerReviewTags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final tag in order.customerReviewTags)
                  StatusBadge(
                    label: tag,
                    tone: StatusBadgeTone.warning,
                    compact: true,
                  ),
              ],
            ),
          ],
          if (order.partnerReviewReply != null &&
              order.partnerReviewReply!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.surfaceCard,
                borderRadius: AppRadius.xsAll,
                border: Border.all(color: colors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Balasan ${order.providerName}',
                    style: textTheme.microLabel.copyWith(
                      color: colors.primaryBright,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    order.partnerReviewReply!,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (onOpenFullReview != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onOpenFullReview,
                child: const Text('Lihat Ulasan Lengkap'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
