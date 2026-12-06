import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Displays dispute reason, requested resolution, and related parties (`CUST-26`).
class DisputeReasonAndPartiesCards extends StatelessWidget {
  const DisputeReasonAndPartiesCards({super.key, required this.dispute});

  final DisputeCaseModel dispute;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final reasonText =
        dispute.reason.trim().isNotEmpty ? dispute.reason : dispute.title;
    final resolutionLabel = dispute.requestedSolution == 'FREE_REWORK'
        ? 'Perbaikan Ulang Gratis (Free Rework)'
        : 'Pengembalian Dana Penuh (Full Refund)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIconsDuotone.shieldWarning,
                    size: 20,
                    color: colors.error,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Kendala yang Dilaporkan',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                reasonText,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Opsi Solusi Diminta: $resolutionLabel',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pihak Terkait',
                style: textTheme.caption.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _PartyRow(label: 'Penyedia Jasa', value: dispute.providerName),
              const SizedBox(height: AppSpacing.xs),
              _PartyRow(label: 'Pelapor', value: dispute.customerName),
              const SizedBox(height: AppSpacing.xs),
              _PartyRow(
                label: 'Uang Ditahan',
                value:
                    '${CurrencyFormatter.formatIdr(dispute.escrowHeldAmount)} (Aman di Servio Protection)',
                highlight: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: highlight ? colors.primaryBright : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Prominent Supervisor Appeal banner shown when `dispute.status == DisputeCaseStatus.underAppeal`.
class SupervisorAppealBanner extends StatelessWidget {
  const SupervisorAppealBanner({super.key, required this.dispute});

  final DisputeCaseModel dispute;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final slaNote =
        dispute.appealSlaNote ?? 'Supervisor Resolusi Servio (2x24 jam)';

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Icon(PhosphorIconsFill.scales, size: 20, color: colors.warning),
              Text(
                'Banding Dalam Peninjauan',
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const StatusBadge(
                label: 'UNDER APPEAL',
                tone: StatusBadgeTone.warning,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Dieskalasi ke $slaNote.',
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (dispute.appealReason != null &&
              dispute.appealReason!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Alasan banding: ${dispute.appealReason}',
              style: textTheme.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Visual thumbnail preview strip for mediation photo evidence.
class MediationPhotoStrip extends StatelessWidget {
  const MediationPhotoStrip({
    super.key,
    required this.photoLabels,
    this.onRemoveAt,
  });

  final List<String> photoLabels;
  final ValueChanged<int>? onRemoveAt;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (var i = 0; i < photoLabels.length; i++)
          Container(
            width: 80,
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.sky),
            ),
            child: Stack(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsDuotone.image,
                      size: 24,
                      color: colors.primaryBright,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      photoLabels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.microLabel.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (onRemoveAt != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: InkWell(
                      onTap: () => onRemoveAt!(i),
                      borderRadius: AppRadius.pillAll,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: colors.error,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: const Icon(
                          PhosphorIconsBold.x,
                          size: 10,
                          color: ServioColorTokens.onPrimary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bottom sheet requesting customer appeal reason before escalating to Supervisor (`2x24 jam`).
class SupervisorAppealSheet extends StatefulWidget {
  const SupervisorAppealSheet({super.key, required this.escrowHeldAmount});

  final int escrowHeldAmount;

  static Future<String?> show(
    BuildContext context, {
    required int escrowHeldAmount,
  }) {
    return ServioBottomSheet.show<String>(
      context,
      title: 'Ajukan Banding Mediasi',
      subtitle: 'Supervisor Resolusi Servio (2x24 jam)',
      child: SupervisorAppealSheet(escrowHeldAmount: escrowHeldAmount),
    );
  }

  @override
  State<SupervisorAppealSheet> createState() => _SupervisorAppealSheetState();
}

class _SupervisorAppealSheetState extends State<SupervisorAppealSheet> {
  final TextEditingController _reasonController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.4)),
          ),
          child: Text(
            'Banding akan dialihkan ke Supervisor Resolusi Servio (2x24 jam). '
            'Dana Escrow ${CurrencyFormatter.formatIdr(widget.escrowHeldAmount)} tetap ditahan aman selama peninjauan.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioTextField(
          key: const Key('appeal_reason_field'),
          controller: _reasonController,
          label: 'Alasan Pengajuan Banding (Opsional)',
          hint: 'Jelaskan mengapa Anda meminta pengembalian dana penuh...',
          maxLines: 3,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Konfirmasi Banding',
          icon: PhosphorIconsBold.scales,
          onPressed: () =>
              Navigator.of(context).pop(_reasonController.text.trim()),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
