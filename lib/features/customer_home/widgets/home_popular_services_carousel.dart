import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../discovery/models/service_model.dart';
import '../../discovery/widgets/catalog_hero_visual.dart';

/// Horizontally scrolling row of the highest-rated services.
///
/// Sits directly under S-Pay so the first thing a customer sees is something to
/// book, rather than a wall of category tiles.
class HomePopularServicesCarousel extends StatelessWidget {
  const HomePopularServicesCarousel({
    super.key,
    required this.services,
    required this.onServiceTap,
    required this.onViewAllTap,
    this.isLoading = false,
  });

  final List<ServiceItemModel> services;
  final ValueChanged<ServiceItemModel> onServiceTap;
  final VoidCallback onViewAllTap;
  final bool isLoading;

  static const int _maxItems = 8;

  List<ServiceItemModel> get _ranked {
    final sorted = [...services]
      ..sort((a, b) {
        final byRating = b.rating.compareTo(a.rating);
        if (byRating != 0) return byRating;
        return b.completedJobs.compareTo(a.completedJobs);
      });
    return sorted.take(_maxItems).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final items = _ranked;
    if (isLoading || items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(right: AppSpacing.xs),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Layanan Populer',
                  style: context.servioText.h2.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: TextButton(
                  onPressed: onViewAllTap,
                  style: TextButton.styleFrom(
                    foregroundColor: colors.primaryBright,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Lihat semua',
                    style: context.servioText.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          height: 214,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final service = items[index];
              return SizedBox(
                width: 172,
                child: _PopularServiceTile(
                  service: service,
                  onTap: () => onServiceTap(service),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PopularServiceTile extends StatelessWidget {
  const _PopularServiceTile({required this.service, required this.onTap});

  final ServiceItemModel service;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Material(
      color: colors.surfaceCard,
      borderRadius: AppRadius.cardAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.cardAll,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CatalogHeroVisual(
                  domainId: service.domainId,
                  iconKey: service.imageIconKey,
                  fallbackIconKey: 'wrench',
                  outerPadding: AppSpacing.sm,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  service.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.servioText.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.star,
                      size: 11,
                      color: colors.warning,
                    ),
                    const SizedBox(width: 3),
                    Text(
                      service.rating > 0
                          ? service.rating.toStringAsFixed(1)
                          : 'Baru',
                      style: AppTypography.tabularStyle(
                        context.servioText.caption.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        service.durationLabel,
                        maxLines: 1,
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                        style: context.servioText.caption.copyWith(
                          color: colors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  CurrencyFormatter.formatIdr(service.minPrice),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    context.servioText.bodyPrimary.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
