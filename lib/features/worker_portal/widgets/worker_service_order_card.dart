import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_order_transitions.dart';

/// Regular `05B` Service Order Card rendered in Worker mode (`WORK-02`).
class WorkerServiceOrderCard extends StatelessWidget {
  const WorkerServiceOrderCard({
    super.key,
    required this.order,
    required this.onOpenDetail,
    required this.onAccept,
    required this.onReject,
    required this.onStartTrip,
    required this.onArrive,
    required this.onChatCustomer,
    required this.onChatProvider,
  });

  final ServiceOrderModel order;
  final VoidCallback onOpenDetail;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onStartTrip;
  final VoidCallback onArrive;
  final VoidCallback onChatCustomer;
  final VoidCallback onChatProvider;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isToday = WorkerOrderTransitions.isTodaySchedule(order);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusBadge(
                      label: order.orderNumber,
                      tone: StatusBadgeTone.neutral,
                      compact: true,
                    ),
                    if (isToday && !order.subStatus.isTerminal)
                      const StatusBadge(
                        label: 'Hari Ini',
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                  ],
                ),
                StatusBadge(
                  label: order.subStatus.labelId,
                  tone: order.mainStatus == ServiceOrderMainStatus.cancelled
                      ? StatusBadgeTone.error
                      : StatusBadgeTone.primary,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            order.serviceTitle,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            '${order.providerName} · Unit: ${order.brand}',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            order.issueDetails,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
          if (order.attachmentNames.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final name in order.attachmentNames.take(3))
                  StatusBadge(
                    label: name,
                    icon: PhosphorIconsRegular.image,
                    tone: StatusBadgeTone.neutral,
                    compact: true,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${order.scheduledDateLabel} ${order.scheduledTimeLabel} · ${order.addressStreet}, ${order.cityLabel}',
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              TextButton.icon(
                onPressed: onChatCustomer,
                icon: Icon(
                  PhosphorIconsRegular.chatCircleText,
                  size: 16,
                  color: colors.primaryBright,
                ),
                label: Text(
                  'Chat Pelanggan',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: onChatProvider,
                icon: Icon(
                  PhosphorIconsRegular.buildings,
                  size: 16,
                  color: colors.primaryBright,
                ),
                label: Text(
                  'Chat Provider',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (order.subStatus == ServiceOrderSubStatus.assignedPending) ...[
                ServioButton.workerHighContrast(
                  label: 'Terima Tugas',
                  icon: PhosphorIconsBold.check,
                  workerTone: WorkerButtonTone.success,
                  isExpanded: false,
                  onPressed: onAccept,
                ),
                ServioButton.outline(
                  label: 'Tolak',
                  icon: PhosphorIconsRegular.x,
                  isExpanded: false,
                  onPressed: onReject,
                ),
              ] else if (order.subStatus ==
                      ServiceOrderSubStatus.workerAccepted &&
                  !WorkerOrderTransitions.isFutureSchedule(order)) ...[
                ServioButton.workerHighContrast(
                  label: 'Mulai Perjalanan (OTW)',
                  icon: PhosphorIconsBold.navigationArrow,
                  isExpanded: false,
                  onPressed: onStartTrip,
                ),
              ] else if (order.subStatus == ServiceOrderSubStatus.workerOtw) ...[
                ServioButton.workerHighContrast(
                  label: 'Tiba di Lokasi',
                  icon: PhosphorIconsBold.mapPin,
                  workerTone: WorkerButtonTone.warning,
                  isExpanded: false,
                  onPressed: onArrive,
                ),
              ],
              ServioButton.outline(
                label: 'Lihat Detail',
                icon: PhosphorIconsRegular.arrowRight,
                isExpanded: false,
                onPressed: onOpenDetail,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

