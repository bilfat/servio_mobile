import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../discovery/models/product_model.dart';
import '../../discovery/models/service_model.dart';

/// Tappable service recommendation card inside [AiStructuredResultCard].
class AiRecommendedServiceTile extends StatelessWidget {
  const AiRecommendedServiceTile({
    super.key,
    required this.service,
    required this.onTap,
  });

  final ServiceItemModel service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceCard,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            key: ValueKey('ai_rec_service_${service.id}'),
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.skyLight,
                      borderRadius: AppRadius.xsAll,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsFill.wrench,
                      size: 18,
                      color: colors.primaryBright,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          service.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${service.providerName} · Mulai ${CurrencyFormatter.formatIdr(service.minPrice)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: colors.textSecondary,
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

/// Tappable sparepart/product recommendation card inside [AiStructuredResultCard].
class AiRecommendedProductTile extends StatelessWidget {
  const AiRecommendedProductTile({
    super.key,
    required this.product,
    required this.onTap,
  });

  final ProductItemModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.surfaceCard,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            key: ValueKey('ai_rec_product_${product.id}'),
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colors.ivory,
                      borderRadius: AppRadius.xsAll,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      PhosphorIconsFill.package,
                      size: 18,
                      color: colors.secondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${product.merchantName} · ${CurrencyFormatter.formatIdr(product.minPrice)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: colors.textSecondary,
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
