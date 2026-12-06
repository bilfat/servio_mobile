import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_invitation_preview.dart';

/// Card displaying verified Worker invitation details and Single Active Worker policy.
class InvitationPreviewCard extends StatelessWidget {
  const InvitationPreviewCard({super.key, required this.preview});

  final WorkerInvitationPreview preview;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return GlassContainer(
      tier: GlassTier.solid,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                StatusBadge(
                  label: preview.isStaff
                      ? 'Undangan Staf Terverifikasi'
                      : 'Undangan Teknisi Terverifikasi',
                  icon: PhosphorIconsFill.sealCheck,
                  tone: preview.isStaff
                      ? StatusBadgeTone.info
                      : StatusBadgeTone.success,
                ),
                StatusBadge(
                  label: preview.employeeId,
                  tone: StatusBadgeTone.primary,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            preview.isStaff ? 'Unit Kerja / Entitas:' : 'Mitra / Bengkel:',
            style: context.servioText.microLabel.copyWith(
              color: colors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            preview.organizationName,
            style: context.servioText.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${preview.isStaff ? 'Tujuan Akun Staf' : 'Tujuan Akun Teknisi'}: ${preview.roleLabel} · ${preview.maskedEmail}',
            style: context.servioText.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: colors.primaryBright.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsRegular.info,
                  size: 18,
                  color: colors.primaryBright,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Aturan 1 Bengkel Aktif',
                        style: context.servioText.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Akun teknisi hanya terhubung ke satu bengkel mitra aktif pada satu waktu untuk menjaga standar SLA dan garansi.',
                        style: context.servioText.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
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
