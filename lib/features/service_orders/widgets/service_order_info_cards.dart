import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_models.dart';

export 'diagnosis_summary_card.dart';
export 'payment_breakdown_card.dart';
export 'work_proof_card.dart';

/// Card showing assigned technician details, rating, and direct Chat / Telepon actions (`CUST-13`).
class AssignedWorkerCard extends StatelessWidget {
  const AssignedWorkerCard({
    super.key,
    required this.order,
    required this.onChatWorker,
    required this.onCallWorker,
  });

  final ServiceOrderModel order;
  final VoidCallback onChatWorker;
  final VoidCallback onCallWorker;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final name = order.workerName?.trim() ?? 'Teknisi Mitra';
    final initials = _extractInitials(name);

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
                Text(
                  'Teknisi Bertugas',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const StatusBadge(
                  label: 'Terkonfirmasi',
                  tone: StatusBadgeTone.success,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colors.sky,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  initials,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.providerName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsFill.sealCheck,
                          size: 13,
                          color: colors.success,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Mitra Terverifikasi Servio',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.microLabel.copyWith(
                              color: colors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (order.workerPhone != null &&
                        order.workerPhone!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        order.workerPhone!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabularStyle(
                          textTheme.caption.copyWith(color: colors.textMuted),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (order.workerRating != null) ...[
                const SizedBox(width: AppSpacing.xs),
                StatusBadge(
                  label: order.workerRating!.toStringAsFixed(1),
                  tone: StatusBadgeTone.warning,
                  icon: PhosphorIconsFill.star,
                  compact: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ServioButton.outline(
                  label: 'Chat',
                  icon: PhosphorIconsRegular.chatCircleText,
                  onPressed: onChatWorker,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ServioButton.outline(
                  label: 'Telepon',
                  icon: PhosphorIconsRegular.phone,
                  onPressed: onCallWorker,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _extractInitials(String rawName) {
    final cleaned = rawName
        .replaceFirst(RegExp(r'^(Teknisi|Tim)\s+', caseSensitive: false), '')
        .trim();
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'TK';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}

/// Card summarizing service details, unit brand, complaint, media attachments, address & schedule (`CUST-13`).
class OrderOverviewCard extends StatelessWidget {
  const OrderOverviewCard({super.key, required this.order});

  final ServiceOrderModel order;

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
          Row(
            children: [
              Icon(
                PhosphorIconsFill.info,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Detail Layanan & Keluhan',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _InfoTile(
            icon: PhosphorIconsRegular.wrench,
            label: 'Layanan & Mitra',
            value: '${order.serviceTitle}\n${order.providerName}',
          ),
          _InfoTile(
            icon: PhosphorIconsRegular.devices,
            label: 'Unit / Perangkat',
            value: order.brand,
          ),
          _InfoTile(
            icon: PhosphorIconsRegular.chatText,
            label: 'Keluhan Awal',
            value: order.issueDetails,
          ),
          if (order.attachmentNames.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Lampiran Foto Keluhan',
              style: textTheme.caption.copyWith(
                color: colors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final name in order.attachmentNames)
                    StatusBadge(
                      label: name,
                      icon: PhosphorIconsRegular.image,
                      compact: true,
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          _InfoTile(
            icon: PhosphorIconsRegular.mapPin,
            label: 'Alamat Layanan',
            value: order.addressNotes.isEmpty
                ? '${order.addressStreet}, ${order.cityLabel}'
                : '${order.addressStreet}, ${order.cityLabel}\nCatatan: ${order.addressNotes}',
          ),
          _InfoTile(
            icon: PhosphorIconsRegular.calendarBlank,
            label: 'Jadwal Kunjungan (${order.scheduleMode})',
            value: '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
          ),
          if (order.customerRating != null)
            _InfoTile(
              icon: PhosphorIconsFill.star,
              label: 'Ulasan Anda (${order.customerRating}★)',
              value: order.customerReview ?? 'Terima kasih atas ulasan Anda.',
              isLast: true,
            )
          else
            _InfoTile(
              icon: PhosphorIconsRegular.shieldCheck,
              label: 'Perlindungan Garansi',
              value: '${order.warrantyDays} Hari setelah layanan selesai',
              isLast: true,
            ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
      child: Row(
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
                  style: textTheme.caption.copyWith(
                    color: colors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner notifying that a legacy `SRV-`/`SC-` route parameter resolved to a `05B` order.
class LegacyOrderCompatibilityBanner extends StatelessWidget {
  const LegacyOrderCompatibilityBanner({
    super.key,
    required this.rawOrderId,
    this.onOpenPriceAdjustment,
    this.onOpenSparepartRecommendation,
    this.onOpenInvoice,
    this.onOpenDispute,
    this.onRebook,
  });

  final String rawOrderId;
  final VoidCallback? onOpenPriceAdjustment;
  final VoidCallback? onOpenSparepartRecommendation;
  final VoidCallback? onOpenInvoice;
  final VoidCallback? onOpenDispute;
  final VoidCallback? onRebook;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final hasActions =
        onOpenPriceAdjustment != null ||
        onOpenSparepartRecommendation != null ||
        onOpenInvoice != null ||
        onOpenDispute != null ||
        onRebook != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.infoSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.info.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsFill.info, size: 18, color: colors.info),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Kompatibilitas ID Legacy ($rawOrderId) dipetakan ke order 05B.',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const StatusBadge(
                label: 'Legacy',
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          if (hasActions) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (onOpenPriceAdjustment != null)
                  _LegacyActionChip(
                    label: 'Penyesuaian Biaya',
                    icon: PhosphorIconsRegular.sliders,
                    onTap: onOpenPriceAdjustment!,
                  ),
                if (onOpenSparepartRecommendation != null)
                  _LegacyActionChip(
                    label: 'Rekomendasi Sparepart',
                    icon: PhosphorIconsRegular.package,
                    onTap: onOpenSparepartRecommendation!,
                  ),
                if (onOpenInvoice != null)
                  _LegacyActionChip(
                    label: 'Invoice Resmi',
                    icon: PhosphorIconsRegular.receipt,
                    onTap: onOpenInvoice!,
                  ),
                if (onOpenDispute != null)
                  _LegacyActionChip(
                    label: 'Laporkan Sengketa',
                    icon: PhosphorIconsRegular.warningOctagon,
                    onTap: onOpenDispute!,
                  ),
                if (onRebook != null)
                  _LegacyActionChip(
                    label: 'Pesan Lagi',
                    icon: PhosphorIconsRegular.arrowClockwise,
                    onTap: onRebook!,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LegacyActionChip extends StatelessWidget {
  const _LegacyActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceCard,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: colors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: colors.primaryBright),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(color: colors.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
