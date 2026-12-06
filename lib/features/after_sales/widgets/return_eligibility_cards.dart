import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Server-side eligibility verdict card with Policy Source badge & 4-card quota grid (`CUST-25`).
class EligibilityResultCard extends StatelessWidget {
  const EligibilityResultCard({super.key, required this.result});

  final ReturnEligibilityResult result;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (result.verdict) {
      ReturnEligibilityVerdict.eligible => StatusBadgeTone.success,
      ReturnEligibilityVerdict.partiallyEligible ||
      ReturnEligibilityVerdict.requiresReview => StatusBadgeTone.warning,
      ReturnEligibilityVerdict.notEligible ||
      ReturnEligibilityVerdict.returnWindowExpired => StatusBadgeTone.error,
    };

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(label: result.verdict.labelId, tone: tone),
              StatusBadge(
                label: 'Sumber: ${result.policySource}',
                tone: StatusBadgeTone.info,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final tileWidth = (constraints.maxWidth - AppSpacing.sm) / 2;
              return Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  SizedBox(
                    width: tileWidth,
                    child: _QuotaMetaTile(
                      label: 'Jendela Retur',
                      value: '${result.returnWindowDays} Hari',
                      subValue: 'Hingga: ${result.eligibleUntilLabel}',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _QuotaMetaTile(
                      label: 'Kuantitas Diajukan',
                      value: '${result.requestedQuantity} Unit',
                      subValue: 'Diizinkan: ${result.eligibleQuota} Unit',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _QuotaMetaTile(
                      label: 'Sisa Dapat Diretur',
                      value: '${result.remainingQuantity} Unit',
                      subValue: 'Total Dibeli: ${result.totalPurchasedQuantity} Unit',
                    ),
                  ),
                  SizedBox(
                    width: tileWidth,
                    child: _QuotaMetaTile(
                      label: 'Syarat Bukti Fisik',
                      value: result.evidenceRequirementLabel,
                      subValue: result.evidenceRequirementCode,
                      highlightError:
                          result.evidenceRequirementCode == 'EVIDENCE_REQUIRED',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          for (final req in result.evidenceRequirements) ...[
            Text(
              '• $req',
              style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          if (result.suggestWarrantyDiversion) ...[
            const SizedBox(height: AppSpacing.sm),
            ServioButton.outline(
              label: 'Alihkan ke Garansi Produk',
              icon: PhosphorIconsRegular.shieldCheck,
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.warranties),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuotaMetaTile extends StatelessWidget {
  const _QuotaMetaTile({
    required this.label,
    required this.value,
    required this.subValue,
    this.highlightError = false,
  });

  final String label;
  final String value;
  final String subValue;
  final bool highlightError;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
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
            label,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.bodySecondary.copyWith(
                color: highlightError ? colors.error : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subValue,
            style: textTheme.microLabel.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Step 12 handoff preview card: `EXCHANGE` vs `REFUND`, photo thumbnails, and submit CTA.
class Step12HandoffPreviewCard extends StatelessWidget {
  const Step12HandoffPreviewCard({
    super.key,
    required this.canProceed,
    required this.resolutionType,
    required this.onResolutionChanged,
    required this.photos,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onProceedToReturn,
  });

  final bool canProceed;
  final String resolutionType;
  final ValueChanged<String> onResolutionChanged;
  final List<String> photos;
  final VoidCallback onAddPhoto;
  final ValueChanged<int> onRemovePhoto;
  final VoidCallback onProceedToReturn;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Opacity(
      opacity: canProceed ? 1.0 : 0.55,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        padding: AppSpacing.cardPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pilih Solusi yang Diharapkan (Handoff Tahap 12)',
              style: textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _SolutionOptionCard(
                    title: 'Tukar Barang Baru',
                    subtitle: 'EXCHANGE · Unit pengganti',
                    selected: resolutionType == 'EXCHANGE',
                    enabled: canProceed,
                    onTap: () => onResolutionChanged('EXCHANGE'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _SolutionOptionCard(
                    title: 'Pengembalian Dana',
                    subtitle: 'REFUND · Masuk S-Pay',
                    selected: resolutionType == 'REFUND',
                    enabled: canProceed,
                    onTap: () => onResolutionChanged('REFUND'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pratinjau Foto Bukti (${photos.length}/3)',
              style: textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (var i = 0; i < photos.length; i++)
                  _PhotoThumbnailChip(
                    label: photos[i],
                    onRemove: canProceed ? () => onRemovePhoto(i) : null,
                  ),
                if (photos.length < 3)
                  InkWell(
                    onTap: canProceed ? onAddPhoto : null,
                    borderRadius: AppRadius.inputAll,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: colors.surfaceSoft,
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(color: colors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            PhosphorIconsRegular.camera,
                            size: 20,
                            color: colors.primaryBright,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '+ Foto',
                            style: textTheme.microLabel.copyWith(
                              color: colors.primaryBright,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            ServioButton.primary(
              label: 'Ajukan & Lanjutkan ke Retur',
              icon: PhosphorIconsBold.arrowRight,
              onPressed: canProceed ? onProceedToReturn : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SolutionOptionCard extends StatelessWidget {
  const _SolutionOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: AppRadius.inputAll,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? colors.skyLight : colors.surfaceSoft,
          borderRadius: AppRadius.inputAll,
          border: Border.all(
            color: selected ? colors.primaryBright : colors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: textTheme.caption.copyWith(
                color: selected ? colors.primaryBright : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              style: textTheme.microLabel.copyWith(color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoThumbnailChip extends StatelessWidget {
  const _PhotoThumbnailChip({required this.label, this.onRemove});

  final String label;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: colors.skyLight,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.sky),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  PhosphorIconsDuotone.image,
                  size: 24,
                  color: colors.primaryBright,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.microLabel.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 0,
              right: 0,
              child: InkWell(
                onTap: onRemove,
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
    );
  }
}
