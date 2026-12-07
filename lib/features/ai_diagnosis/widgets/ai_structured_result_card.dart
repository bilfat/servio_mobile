import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_services.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/models/product_model.dart';
import '../../discovery/models/service_model.dart';
import '../models/ai_diagnosis_models.dart';
import 'ai_recommendation_tiles.dart';

/// Structured diagnostic card showing urgency, causes, solutions, K3 alert,
/// clickable catalog recommendations, and follow-up quick replies (`CUST-10`).
class AiStructuredResultCard extends StatelessWidget {
  const AiStructuredResultCard({
    super.key,
    required this.diagnosis,
    required this.onQuickReplyTap,
    required this.onServiceTap,
    required this.onProductTap,
    this.catalogController,
  });

  final AiStructuredDiagnosis diagnosis;
  final ValueChanged<String> onQuickReplyTap;
  final ValueChanged<ServiceItemModel> onServiceTap;
  final ValueChanged<ProductItemModel> onProductTap;
  final DiscoveryCatalogController? catalogController;

  ServiceItemModel? _resolveService(String id) {
    return catalogController?.findServiceById(id) ??
        diagnosis.findEmbeddedServiceById(id) ??
        MockServices.findById(id);
  }

  ProductItemModel? _resolveProduct(String id) {
    return catalogController?.findProductById(id) ??
        diagnosis.findEmbeddedProductById(id) ??
        MockProducts.findById(id);
  }

  StatusBadgeTone _urgencyTone(AiDiagnosisUrgency urgency) => switch (urgency) {
        AiDiagnosisUrgency.high => StatusBadgeTone.error,
        AiDiagnosisUrgency.medium => StatusBadgeTone.warning,
        AiDiagnosisUrgency.routine => StatusBadgeTone.info,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final services = diagnosis.recommendedServiceIds
        .map(_resolveService)
        .whereType<ServiceItemModel>()
        .toList(growable: false);
    final products = diagnosis.recommendedProductIds
        .map(_resolveProduct)
        .whereType<ProductItemModel>()
        .toList(growable: false);

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(
                label: diagnosis.urgency.label,
                tone: _urgencyTone(diagnosis.urgency),
                icon: diagnosis.urgency == AiDiagnosisUrgency.high
                    ? PhosphorIconsFill.warning
                    : PhosphorIconsFill.sparkle,
                compact: true,
              ),
              Text(
                diagnosis.deviceCategory,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (diagnosis.estimatedPriceLabel != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Estimasi Biaya: ${diagnosis.estimatedPriceLabel}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (diagnosis.safetyWarning != null) ...[
            const SizedBox(height: AppSpacing.md),
            _K3SafetyBanner(message: diagnosis.safetyWarning!),
          ],
          if (diagnosis.causes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _BulletSection(
              title: 'Dugaan Penyebab',
              items: diagnosis.causes,
              icon: PhosphorIconsRegular.magnifyingGlass,
            ),
          ],
          if (diagnosis.solutions.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            _BulletSection(
              title: 'Langkah Solusi Praktis',
              items: diagnosis.solutions,
              icon: PhosphorIconsRegular.checkCircle,
            ),
          ],
          if (services.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Rekomendasi Layanan Teknisi',
              style: textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final service in services) ...[
              AiRecommendedServiceTile(
                service: service,
                onTap: () => onServiceTap(service),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            const SizedBox(height: AppSpacing.xs),
            ServioButton.primary(
              key: const ValueKey('ai_direct_book_btn'),
              label: 'Pesan Teknisi Sekarang',
              icon: PhosphorIconsFill.wrench,
              useBrandGradient: true,
              onPressed: () => Navigator.of(context).pushNamed(
                RouteNames.bookingsNewWith(serviceId: services.first.id),
              ),
            ),
          ],
          if (products.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Rekomendasi Suku Cadang',
              style: textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            for (final product in products) ...[
              AiRecommendedProductTile(
                product: product,
                onTap: () => onProductTap(product),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          ],
          if (diagnosis.clarifyingQuestion != null ||
              diagnosis.quickReplies.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            if (diagnosis.clarifyingQuestion != null)
              Text(
                diagnosis.clarifyingQuestion!,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (diagnosis.quickReplies.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: diagnosis.quickReplies
                    .map(
                      (reply) => _QuickReplyPill(
                        label: reply,
                        onTap: () => onQuickReplyTap(reply),
                      ),
                    )
                    .toList(growable: false),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _K3SafetyBanner extends StatelessWidget {
  const _K3SafetyBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.error),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            PhosphorIconsFill.warningOctagon,
            size: 20,
            color: colors.error,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Peringatan Keselamatan K3',
                  style: textTheme.caption.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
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

class _BulletSection extends StatelessWidget {
  const _BulletSection({
    required this.title,
    required this.items,
    required this.icon,
  });

  final String title;
  final List<String> items;
  final IconData icon;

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
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: 15, color: colors.primaryBright),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item,
                    style: textTheme.bodySecondary.copyWith(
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

class _QuickReplyPill extends StatelessWidget {
  const _QuickReplyPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: colors.primaryBright.withValues(alpha: 0.35),
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                label,
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
