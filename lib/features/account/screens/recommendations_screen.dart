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
          final textTheme = context.servioText;
          final items = _controller.recommendations;

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final rec = items[index];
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
                          label: rec.assetName,
                          tone: StatusBadgeTone.info,
                          compact: true,
                        ),
                        StatusBadge(
                          label: rec.category,
                          tone: StatusBadgeTone.secondary,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      rec.title,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      rec.rationale,
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Estimasi Penghematan: ${CurrencyFormatter.formatIdr(rec.estimatedSavingsIdr)}',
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
                            label: 'Panggil Teknisi Sesuai Saran',
                            isExpanded: false,
                            onPressed: () {
                              final base = RouteNames.bookingsNewWith(
                                serviceId: rec.linkedServiceId,
                              );
                              final sep = base.contains('?') ? '&' : '?';
                              Navigator.of(
                                context,
                              ).pushNamed('$base${sep}source=ai-advisor');
                            },
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () {
                                  _controller.setRecommendationFeedback(
                                    rec.id,
                                    true,
                                  );
                                  FloatingToast.show(
                                    context,
                                    message:
                                        'Terima kasih! Saran serupa akan diprioritaskan.',
                                    type: ToastType.success,
                                  );
                                },
                                tooltip: 'Bermanfaat',
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: Icon(
                                  rec.feedback == true
                                      ? PhosphorIconsFill.thumbsUp
                                      : PhosphorIconsRegular.thumbsUp,
                                  color: rec.feedback == true
                                      ? colors.success
                                      : colors.textMuted,
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  _controller.setRecommendationFeedback(
                                    rec.id,
                                    false,
                                  );
                                  FloatingToast.show(
                                    context,
                                    message:
                                        'Masukan dicatat untuk menyaring saran berikutnya.',
                                    type: ToastType.info,
                                  );
                                },
                                tooltip: 'Kurang Relevan',
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: Icon(
                                  rec.feedback == false
                                      ? PhosphorIconsFill.thumbsDown
                                      : PhosphorIconsRegular.thumbsDown,
                                  color: rec.feedback == false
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
            },
          );
        },
      ),
    );
  }
}
