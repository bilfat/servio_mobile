import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';
import '../models/account_feature_models.dart';

/// Smart maintenance recommendations with savings estimate & thumbs feedback (`/recommendations`, `CUST-27`).
class RecommendationsScreen extends StatefulWidget {
  const RecommendationsScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<RecommendationsScreen> createState() => _RecommendationsScreenState();
}

class _RecommendationsScreenState extends State<RecommendationsScreen> {
  AccountHubController? _ownedController;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void initState() {
    super.initState();
    if (_controller.isAiRemoteEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.loadRecommendations();
        }
      });
    }
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Rekomendasi Cerdas',
      subtitle: 'Saran perawatan preventif untuk menjaga performa & hemat biaya',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final colors = context.servioColors;
          final items = _controller.recommendations;
          final errorMessage = _controller.recommendationsError;
          final isLoading = _controller.isLoadingRecommendations;
          final hasBanner = errorMessage != null || isLoading;

          return RefreshIndicator(
            onRefresh: () => _controller.loadRecommendations(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              itemCount: items.length + (hasBanner ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                if (hasBanner && index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isLoading)
                        ClipRRect(
                          borderRadius: AppRadius.pillAll,
                          child: LinearProgressIndicator(
                            minHeight: 3,
                            color: colors.primaryBright,
                            backgroundColor: colors.surfaceSoft,
                          ),
                        ),
                      if (isLoading && errorMessage != null)
                        const SizedBox(height: AppSpacing.sm),
                      if (errorMessage != null)
                        _RecommendationErrorBanner(
                          message: errorMessage,
                          onRetry: () => _controller.loadRecommendations(),
                        ),
                    ],
                  );
                }

                final itemIndex = hasBanner ? index - 1 : index;
                final rec = items[itemIndex];
                return _RecommendationCard(
                  recommendation: rec,
                  onActionTap: () => _openRecommendationTarget(context, rec),
                  onFeedbackTap: (isHelpful) {
                    _controller.setRecommendationFeedback(rec.id, isHelpful);
                    FloatingToast.show(
                      context,
                      message: isHelpful
                          ? 'Terima kasih! Saran serupa akan diprioritaskan.'
                          : 'Masukan dicatat untuk menyaring saran berikutnya.',
                      type: isHelpful ? ToastType.success : ToastType.info,
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _openRecommendationTarget(
    BuildContext context,
    SmartRecommendationModel rec,
  ) {
    final isProduct =
        rec.targetType.toUpperCase() == 'PRODUCT' &&
        rec.linkedProductId != null &&
        rec.linkedProductId!.isNotEmpty;

    if (isProduct) {
      Navigator.of(context).pushNamed(
        RouteNames.productDetail(rec.linkedProductId!),
      );
      return;
    }

    if (rec.linkedServiceId.isEmpty) {
      Navigator.of(context).pushNamed(RouteNames.services);
      return;
    }

    final base = RouteNames.bookingsNewWith(serviceId: rec.linkedServiceId);
    final sep = base.contains('?') ? '&' : '?';
    Navigator.of(context).pushNamed('$base${sep}source=ai-advisor');
  }
}

class _RecommendationErrorBanner extends StatelessWidget {
  const _RecommendationErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(
            PhosphorIconsFill.warningCircle,
            size: 18,
            color: colors.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: textTheme.caption.copyWith(color: colors.textPrimary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'Coba Lagi',
              style: textTheme.caption.copyWith(
                color: colors.primaryBright,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.recommendation,
    required this.onActionTap,
    required this.onFeedbackTap,
  });

  final SmartRecommendationModel recommendation;
  final VoidCallback onActionTap;
  final ValueChanged<bool> onFeedbackTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isProduct =
        recommendation.targetType.toUpperCase() == 'PRODUCT' &&
        recommendation.linkedProductId != null &&
        recommendation.linkedProductId!.isNotEmpty;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(
                label: recommendation.assetName,
                tone: StatusBadgeTone.info,
                compact: true,
              ),
              StatusBadge(
                label: recommendation.category,
                tone: StatusBadgeTone.secondary,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            recommendation.title,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            recommendation.rationale,
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Estimasi Penghematan: ${CurrencyFormatter.formatIdr(recommendation.estimatedSavingsIdr)}',
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.success,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                ServioButton.primary(
                  label: isProduct
                      ? 'Lihat Suku Cadang'
                      : 'Panggil Teknisi Sesuai Saran',
                  isExpanded: false,
                  onPressed: onActionTap,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      onPressed: () => onFeedbackTap(true),
                      tooltip: 'Bermanfaat',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        recommendation.feedback == true
                            ? PhosphorIconsFill.thumbsUp
                            : PhosphorIconsRegular.thumbsUp,
                        color: recommendation.feedback == true
                            ? colors.success
                            : colors.textMuted,
                      ),
                    ),
                    IconButton(
                      onPressed: () => onFeedbackTap(false),
                      tooltip: 'Kurang Relevan',
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      icon: Icon(
                        recommendation.feedback == false
                            ? PhosphorIconsFill.thumbsDown
                            : PhosphorIconsRegular.thumbsDown,
                        color: recommendation.feedback == false
                            ? colors.error
                            : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
