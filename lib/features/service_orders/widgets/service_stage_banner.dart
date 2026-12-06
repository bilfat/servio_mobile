import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Expandable 14-stage lifecycle banner for `05B` Service Order Detail (`CUST-13`).
class ServiceStageBanner extends StatefulWidget {
  const ServiceStageBanner({
    super.key,
    required this.order,
    this.initiallyExpanded = false,
  });

  final ServiceOrderModel order;
  final bool initiallyExpanded;

  @override
  State<ServiceStageBanner> createState() => _ServiceStageBannerState();
}

class _ServiceStageBannerState extends State<ServiceStageBanner> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  void didUpdateWidget(covariant ServiceStageBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id) {
      _expanded = widget.initiallyExpanded;
    }
  }

  void _toggleExpanded() {
    AppMotion.selectionHaptic();
    setState(() => _expanded = !_expanded);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final currentStage = widget.order.currentStage;
    final isCancelled =
        widget.order.mainStatus == ServiceOrderMainStatus.cancelled;
    final isCompleted =
        widget.order.mainStatus == ServiceOrderMainStatus.completed;
    final progress = (currentStage.number / ServiceOrderStage.allStages.length)
        .clamp(0.0, 1.0);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Tahap ${currentStage.number} dari ${ServiceOrderStage.allStages.length}',
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(
                      color: isCancelled ? colors.error : colors.primaryBright,
                    ),
                  ),
                ),
                _StageExpandToggleButton(
                  expanded: _expanded,
                  onTap: _toggleExpanded,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            currentStage.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: colors.surfaceSoft,
              valueColor: AlwaysStoppedAnimation<Color>(
                isCancelled
                    ? colors.error
                    : isCompleted
                    ? colors.success
                    : colors.primaryBright,
              ),
            ),
          ),
          if (isCancelled) ...[
            const SizedBox(height: AppSpacing.md),
            _CancelledStageWarning(
              stage: currentStage,
              reason: widget.order.cancelReason,
            ),
          ],
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: SizedBox(
                height: 132,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ServiceOrderStage.allStages.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final stage = ServiceOrderStage.allStages[index];
                    final isDone = isCompleted
                        ? stage.number <= currentStage.number
                        : stage.number < currentStage.number;
                    final isCurrent =
                        !isCompleted && stage.number == currentStage.number;
                    return _StageStepTile(
                      stage: stage,
                      isDone: isDone,
                      isCurrent: isCurrent,
                      isCancelledCurrent: isCurrent && isCancelled,
                    );
                  },
                ),
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: AppMotion.resolveDuration(
              context,
              AppMotion.defaultDuration,
            ),
            sizeCurve: AppMotion.easeDefault,
          ),
        ],
      ),
    );
  }
}

class _StageExpandToggleButton extends StatelessWidget {
  const _StageExpandToggleButton({required this.expanded, required this.onTap});

  final bool expanded;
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
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    expanded ? 'Tutup 14 Tahap' : 'Lihat Semua 14 Tahap',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  expanded
                      ? PhosphorIconsRegular.caretUp
                      : PhosphorIconsRegular.caretDown,
                  size: 16,
                  color: colors.primaryBright,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CancelledStageWarning extends StatelessWidget {
  const _CancelledStageWarning({required this.stage, this.reason});

  final ServiceOrderStage stage;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final trimmedReason = reason?.trim() ?? '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.errorSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.error.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(PhosphorIconsFill.warningCircle, size: 20, color: colors.error),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dihentikan pada Tahap ${stage.number}: ${stage.title}',
                  style: textTheme.caption.copyWith(
                    color: colors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (trimmedReason.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    trimmedReason,
                    style: textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StageStepTile extends StatelessWidget {
  const _StageStepTile({
    required this.stage,
    required this.isDone,
    required this.isCurrent,
    required this.isCancelledCurrent,
  });

  final ServiceOrderStage stage;
  final bool isDone;
  final bool isCurrent;
  final bool isCancelledCurrent;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final accentColor = isCancelledCurrent
        ? colors.error
        : isDone
        ? colors.success
        : isCurrent
        ? colors.primaryBright
        : colors.textMuted;

    final cardFill = isCancelledCurrent
        ? colors.errorSubtle
        : isCurrent
        ? colors.skyLight
        : isDone
        ? colors.successSubtle
        : colors.surfaceSoft;

    final borderColor = (isCurrent || isCancelledCurrent)
        ? accentColor.withValues(alpha: 0.55)
        : colors.border;

    return Container(
      width: 112,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: cardFill,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: (isDone || isCurrent || isCancelledCurrent)
                      ? accentColor
                      : colors.surfaceCard,
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor),
                ),
                alignment: Alignment.center,
                child: isDone
                    ? const Icon(
                        PhosphorIconsBold.check,
                        size: 13,
                        color: ServioColorTokens.onPrimary,
                      )
                    : isCancelledCurrent
                    ? const Icon(
                        PhosphorIconsBold.x,
                        size: 13,
                        color: ServioColorTokens.onPrimary,
                      )
                    : Text(
                        '${stage.number}',
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: isCurrent
                                ? ServioColorTokens.onPrimary
                                : colors.textSecondary,
                          ),
                        ),
                      ),
              ),
              const Spacer(),
              if (isCurrent)
                Icon(
                  PhosphorIconsFill.mapPin,
                  size: 14,
                  color: accentColor,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            stage.shortLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(
              color: colors.textPrimary,
              fontWeight: (isCurrent || isDone)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
          Text(
            stage.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.microLabel.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
