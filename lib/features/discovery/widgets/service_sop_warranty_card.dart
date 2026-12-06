import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';

/// Displays numbered SOP Pengerjaan steps, scope lists, and Warranty protection card (`CUST-05`).
class ServiceSopWarrantyCard extends StatelessWidget {
  const ServiceSopWarrantyCard({
    super.key,
    required this.service,
  });

  final ServiceItemModel service;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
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
                    PhosphorIconsFill.clipboardText,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'SOP Pengerjaan',
                      style: textTheme.h2.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              for (var i = 0; i < service.sopSteps.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.sky,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        '${i + 1}',
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: colors.primaryBright,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        service.sopSteps[i],
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (service.includedItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _ScopeListBlock(
                  title: 'Termasuk dalam Layanan',
                  items: service.includedItems,
                  icon: PhosphorIconsFill.checkCircle,
                  iconColor: colors.success,
                ),
              ],
              if (service.excludedItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _ScopeListBlock(
                  title: 'Biaya Terpisah / Belum Termasuk',
                  items: service.excludedItems,
                  icon: PhosphorIconsRegular.minusCircle,
                  iconColor: colors.warning,
                ),
              ],
              if (service.customerRequirements.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _ScopeListBlock(
                  title: 'Kebutuhan dari Pelanggan',
                  items: service.customerRequirements,
                  icon: PhosphorIconsRegular.info,
                  iconColor: colors.primaryBright,
                ),
              ],
            ],
          ),
        ),
        if (service.hasWarranty) ...[
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    StatusBadge(
                      label: 'GARANSI AKTIF (${service.warrantyDays} HARI)',
                      tone: StatusBadgeTone.success,
                      icon: PhosphorIconsFill.shieldCheck,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  service.warrantyName,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                _WarrantyDetailLine(
                  label: 'Cakupan',
                  value: service.warrantyCoverage,
                ),
                const SizedBox(height: AppSpacing.xs),
                _WarrantyDetailLine(
                  label: 'Pengecualian',
                  value: service.warrantyExclusions,
                ),
                const SizedBox(height: AppSpacing.xs),
                _WarrantyDetailLine(
                  label: 'Syarat Klaim',
                  value: service.warrantyTerms,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ScopeListBlock extends StatelessWidget {
  const _ScopeListBlock({
    required this.title,
    required this.items,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final item in items) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 15, color: iconColor),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    item,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WarrantyDetailLine extends StatelessWidget {
  const _WarrantyDetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return RichText(
      text: TextSpan(
        style: textTheme.caption.copyWith(color: colors.textSecondary),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
