import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/worker_portal_models.dart';

/// Hierarchical Competency Tree card (`Category -> Subcategory -> Master Services`, `WORK-05`).
class WorkerCompetencyTreeCard extends StatelessWidget {
  const WorkerCompetencyTreeCard({super.key, required this.competencies});

  final List<WorkerCompetencyNode> competencies;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final subCount = competencies.fold<int>(
      0,
      (sum, c) => sum + c.subcategories.length,
    );
    final srvCount = competencies.fold<int>(
      0,
      (sum, c) =>
          sum +
          c.subcategories.fold<int>(0, (s, sub) => s + sub.serviceTitles.length),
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
                PhosphorIconsFill.certificate,
                size: 20,
                color: colors.primaryBright,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Kompetensi Layanan Terdaftar',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          StatusBadge(
            label:
                '${competencies.length} Kategori · $subCount Subkategori · $srvCount Layanan Dikuasai',
            tone: StatusBadgeTone.info,
            compact: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final category in competencies) ...[
            Text(
              category.categoryName,
              style: textTheme.bodyPrimary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final sub in category.subcategories) ...[
              Padding(
                padding: const EdgeInsets.only(left: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '↳ ${sub.subcategoryName}',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    for (final srv in sub.serviceTitles)
                      Padding(
                        padding: const EdgeInsets.only(
                          left: AppSpacing.md,
                          top: 2,
                        ),
                        child: Text(
                          '• $srv',
                          style: textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ],
        ],
      ),
    );
  }
}

