import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/countdown_timer_pill.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_models.dart';
import 'order_status_hero_config.dart';

export 'order_status_hero_config.dart';

/// Dynamic semantic hero panel for `05B` Service Order Detail (`CUST-13`).
class CurrentOrderStatusPanel extends StatefulWidget {
  const CurrentOrderStatusPanel({
    super.key,
    required this.order,
    this.onAction,
    this.onPrimaryAction,
    this.onSecondaryAction,
    this.onOpenSummary,
    this.onOpenHistory,
  });

  final ServiceOrderModel order;
  final ValueChanged<OrderStatusActionType>? onAction;
  final VoidCallback? onPrimaryAction;
  final VoidCallback? onSecondaryAction;
  final VoidCallback? onOpenSummary;
  final VoidCallback? onOpenHistory;

  @override
  State<CurrentOrderStatusPanel> createState() =>
      _CurrentOrderStatusPanelState();
}

class _CurrentOrderStatusPanelState extends State<CurrentOrderStatusPanel> {
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant CurrentOrderStatusPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.paymentDeadline != widget.order.paymentDeadline ||
        oldWidget.order.subStatus != widget.order.subStatus) {
      _syncTimer();
    }
  }

  void _syncTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    final config = OrderStatusHeroConfig.fromOrder(widget.order);
    if (config.showCountdown && widget.order.paymentDeadline != null) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _dispatchAction(
    OrderStatusActionType type, {
    VoidCallback? specificHook,
  }) {
    if (specificHook != null) {
      specificHook();
      return;
    }
    if (type == OrderStatusActionType.openSummary &&
        widget.onOpenSummary != null) {
      widget.onOpenSummary!();
      return;
    }
    if (type == OrderStatusActionType.openHistory &&
        widget.onOpenHistory != null) {
      widget.onOpenHistory!();
      return;
    }
    widget.onAction?.call(type);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final config = OrderStatusHeroConfig.fromOrder(widget.order);
    final palette = StatusBadge.resolveToneColors(colors, config.tone);
    final remainingSeconds = widget.order.paymentDeadline == null
        ? 0
        : widget.order.paymentDeadline!
              .difference(DateTime.now())
              .inSeconds
              .clamp(0, 86400 * 30);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.heroAll,
      padding: AppSpacing.heroPadding,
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
                StatusBadge(
                  label: config.mainStatusLabel,
                  tone: config.tone,
                  icon: config.icon,
                ),
                if (config.contextChipLabel != null)
                  StatusBadge(
                    label: config.contextChipLabel!,
                    tone: StatusBadgeTone.neutral,
                    compact: true,
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: palette.foreground.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(config.icon, size: 24, color: palette.foreground),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        config.title,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        config.nextStepHint,
                        style: textTheme.bodySecondary.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (config.showCountdown && widget.order.paymentDeadline != null) ...[
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CountdownTimerPill(
                    remainingSeconds: remainingSeconds,
                    prefixLabel: config.countdownPrefix,
                    tone: config.tone == StatusBadgeTone.error
                        ? StatusBadgeTone.error
                        : StatusBadgeTone.warning,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _HeroMetaRow(
            icon: PhosphorIconsRegular.userFocus,
            label: 'Pihak Bertanggung Jawab',
            value: config.responsibleParty,
            valueColor: palette.foreground,
          ),
          if (config.lastCompletedStep != null) ...[
            const SizedBox(height: AppSpacing.xs),
            _HeroMetaRow(
              icon: PhosphorIconsRegular.checkCircle,
              label: 'Terakhir Selesai',
              value: config.lastCompletedStep!,
              valueColor: colors.textPrimary,
            ),
          ],
          if (config.primaryAction != null ||
              config.secondaryAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            if (config.primaryAction != null)
              ServioButton.primary(
                label: config.primaryAction!.label,
                icon: config.primaryAction!.icon,
                onPressed: () => _dispatchAction(
                  config.primaryAction!.type,
                  specificHook: widget.onPrimaryAction,
                ),
              ),
            if (config.secondaryAction != null) ...[
              const SizedBox(height: AppSpacing.sm),
              ServioButton.outline(
                label: config.secondaryAction!.label,
                icon: config.secondaryAction!.icon,
                onPressed: () => _dispatchAction(
                  config.secondaryAction!.type,
                  specificHook: widget.onSecondaryAction,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeroMetaRow extends StatelessWidget {
  const _HeroMetaRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 16, color: colors.textMuted),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Wrap(
            spacing: AppSpacing.xs,
            runSpacing: 2,
            children: [
              Text(
                '$label:',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              Text(
                value,
                style: textTheme.caption.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
