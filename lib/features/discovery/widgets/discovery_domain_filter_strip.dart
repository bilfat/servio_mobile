import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../data/mock/mock_categories_domains.dart';
import 'catalog_hero_visual.dart';
import 'discovery_filter_pill.dart';

/// Horizontal scrollable strip of domain filter pills (`Semua Domain` + 6 big domains).
class DiscoveryDomainFilterStrip extends StatelessWidget {
  const DiscoveryDomainFilterStrip({
    super.key,
    required this.selectedDomainId,
    required this.onDomainSelected,
    this.keyPrefix = 'domain',
  });

  final String? selectedDomainId;
  final ValueChanged<String?> onDomainSelected;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          DiscoveryFilterPill(
            key: ValueKey('${keyPrefix}_all'),
            label: 'Semua Domain',
            selected: selectedDomainId == null,
            onTap: () => onDomainSelected(null),
          ),
          for (final domain in MockCategoriesDomains.bigDomains) ...[
            const SizedBox(width: AppSpacing.xs),
            DiscoveryFilterPill(
              key: ValueKey('${keyPrefix}_${domain.id}'),
              label: domain.shortLabel,
              icon: CatalogHeroVisual.resolveIcon(domain.iconKey),
              domainId: domain.id,
              selected: selectedDomainId == domain.id,
              onTap: () => onDomainSelected(
                selectedDomainId == domain.id ? null : domain.id,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
