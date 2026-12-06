import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/order_hub_filters.dart';
import '../models/product_order_summary_model.dart';

export '../models/order_hub_filters.dart';

/// Domain switcher, horizontal scrollable status tabs, and `Penilaian` sub-filter pills (`CUST-12`).
class OrderStatusTabs extends StatelessWidget {
  const OrderStatusTabs({
    super.key,
    required this.domain,
    required this.onDomainChanged,
    required this.serviceTotalCount,
    required this.productTotalCount,
    required this.activeServiceTab,
    required this.onServiceTabChanged,
    required this.serviceTabCounts,
    required this.activeProductTab,
    required this.onProductTabChanged,
    required this.productTabCounts,
    required this.reviewSubFilter,
    required this.onReviewSubFilterChanged,
    required this.reviewSubFilterCounts,
  });

  final OrderHubDomain domain;
  final ValueChanged<OrderHubDomain> onDomainChanged;
  final int serviceTotalCount;
  final int productTotalCount;
  final ServiceOrderHubTab activeServiceTab;
  final ValueChanged<ServiceOrderHubTab> onServiceTabChanged;
  final Map<ServiceOrderHubTab, int> serviceTabCounts;
  final ProductOrderStatus activeProductTab;
  final ValueChanged<ProductOrderStatus> onProductTabChanged;
  final Map<ProductOrderStatus, int> productTabCounts;
  final OrderReviewSubFilter reviewSubFilter;
  final ValueChanged<OrderReviewSubFilter> onReviewSubFilterChanged;
  final Map<OrderReviewSubFilter, int> reviewSubFilterCounts;

  bool get _isReviewTabActive =>
      (domain == OrderHubDomain.service &&
          activeServiceTab == ServiceOrderHubTab.penilaian) ||
      (domain == OrderHubDomain.product &&
          activeProductTab == ProductOrderStatus.penilaian);

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: AppSpacing.screenHorizontal,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _DomainToggleButton(
                    key: const ValueKey('orders_domain_service'),
                    label: OrderHubDomain.service.labelId,
                    icon: PhosphorIconsFill.wrench,
                    count: serviceTotalCount,
                    selected: domain == OrderHubDomain.service,
                    onTap: () => onDomainChanged(OrderHubDomain.service),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _DomainToggleButton(
                    key: const ValueKey('orders_domain_product'),
                    label: OrderHubDomain.product.labelId,
                    icon: PhosphorIconsFill.package,
                    count: productTotalCount,
                    selected: domain == OrderHubDomain.product,
                    onTap: () => onDomainChanged(OrderHubDomain.product),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: domain == OrderHubDomain.service
                ? [
                    for (var i = 0; i < ServiceOrderHubTab.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.sm),
                      _OrderFilterPill(
                        label: ServiceOrderHubTab.values[i].labelId,
                        count: serviceTabCounts[ServiceOrderHubTab.values[i]] ?? 0,
                        selected: ServiceOrderHubTab.values[i] == activeServiceTab,
                        onTap: () =>
                            onServiceTabChanged(ServiceOrderHubTab.values[i]),
                      ),
                    ],
                  ]
                : [
                    for (var i = 0; i < ProductOrderStatus.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.sm),
                      _OrderFilterPill(
                        label: ProductOrderStatus.values[i].labelId,
                        count: productTabCounts[ProductOrderStatus.values[i]] ?? 0,
                        selected: ProductOrderStatus.values[i] == activeProductTab,
                        onTap: () =>
                            onProductTabChanged(ProductOrderStatus.values[i]),
                      ),
                    ],
                  ],
          ),
        ),
        if (_isReviewTabActive) ...[
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.xs,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: OrderReviewSubFilter.values
                    .map(
                      (filter) => _OrderFilterPill(
                        label: filter.labelId,
                        count: reviewSubFilterCounts[filter] ?? 0,
                        selected: filter == reviewSubFilter,
                        isSubFilter: true,
                        onTap: () => onReviewSubFilterChanged(filter),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _DomainToggleButton extends StatelessWidget {
  const _DomainToggleButton({
    super.key,
    required this.label,
    required this.icon,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final foreground = selected
        ? colors.primaryBright
        : colors.textSecondary;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.xsAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.surfaceCard : colors.surfaceSoft,
            borderRadius: AppRadius.xsAll,
            border: selected ? Border.all(color: colors.primaryBright) : null,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.xsAll,
            child: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: foreground),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySecondary.copyWith(
                          color: foreground,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _TabularCountPill(count: count, selected: selected),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderFilterPill extends StatelessWidget {
  const _OrderFilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.isSubFilter = false,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final bool isSubFilter;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final background = selected
        ? (isSubFilter ? colors.primary : colors.sky)
        : (isSubFilter ? colors.surfaceSubtle : colors.surfaceCard);
    final borderColor = selected
        ? (isSubFilter ? colors.primary : colors.primaryBright)
        : colors.border;
    final foreground = selected
        ? (isSubFilter ? ServioColorTokens.onPrimary : colors.primaryBright)
        : colors.textSecondary;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: background,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: borderColor),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Center(
              widthFactor: 1.0,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: (isSubFilter
                              ? textTheme.caption
                              : textTheme.bodySecondary)
                          .copyWith(
                            color: foreground,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    if (isSubFilter)
                      Text(
                        '$count',
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: selected
                                ? ServioColorTokens.onPrimary
                                : colors.textMuted,
                          ),
                        ),
                      )
                    else
                      _TabularCountPill(count: count, selected: selected),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TabularCountPill extends StatelessWidget {
  const _TabularCountPill({required this.count, required this.selected});

  final int count;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: selected ? colors.primaryBright : colors.surfaceSoft,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        '$count',
        style: AppTypography.tabularStyle(
          textTheme.microLabel.copyWith(
            color: selected
                ? ServioColorTokens.onPrimary
                : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
