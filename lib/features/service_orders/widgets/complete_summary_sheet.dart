import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'complete_summary_sections.dart';

/// Opens the multi-tab `Semua` + Bagian `A..I` documentation sheet (`CompleteOrderSummaryModal`).
Future<void> showCompleteSummarySheet(
  BuildContext context, {
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Ringkasan Order Lengkap',
    subtitle: '${order.orderNumber} · Dokumentasi Bagian A–I',
    child: CompleteSummarySheet(order: order),
  );
}

/// Interactive multi-tab order documentation summary (`Semua` + `Bagian A..I`).
class CompleteSummarySheet extends StatefulWidget {
  const CompleteSummarySheet({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  State<CompleteSummarySheet> createState() => _CompleteSummarySheetState();
}

class _CompleteSummarySheetState extends State<CompleteSummarySheet> {
  SummarySectionFilter _selected = SummarySectionFilter.all;

  bool get _hasCancellationSection =>
      widget.order.mainStatus == ServiceOrderMainStatus.cancelled ||
      (widget.order.cancelReason != null &&
          widget.order.cancelReason!.trim().isNotEmpty) ||
      widget.order.providerDecisionStatus == 'REJECTED';

  List<SummarySectionFilter> get _availableTabs => [
    SummarySectionFilter.all,
    SummarySectionFilter.partA,
    SummarySectionFilter.partB,
    SummarySectionFilter.partC,
    SummarySectionFilter.partD,
    SummarySectionFilter.partE,
    SummarySectionFilter.partF,
    SummarySectionFilter.partG,
    SummarySectionFilter.partH,
    SummarySectionFilter.partI,
    if (_hasCancellationSection) SummarySectionFilter.cancellationRefund,
  ];

  List<SummarySectionFilter> get _individualSections => [
    SummarySectionFilter.partA,
    SummarySectionFilter.partB,
    SummarySectionFilter.partC,
    SummarySectionFilter.partD,
    SummarySectionFilter.partE,
    SummarySectionFilter.partF,
    SummarySectionFilter.partG,
    SummarySectionFilter.partH,
    SummarySectionFilter.partI,
    if (_hasCancellationSection) SummarySectionFilter.cancellationRefund,
  ];

  @override
  Widget build(BuildContext context) {
    final visibleSections = _selected == SummarySectionFilter.all
        ? _individualSections
        : <SummarySectionFilter>[_selected];
    final tabs = _availableTabs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tab in tabs) ...[
                _SummaryTabChip(
                  label: tab.tabLabel,
                  selected: _selected == tab,
                  onTap: () {
                    AppMotion.selectionHaptic();
                    setState(() => _selected = tab);
                  },
                ),
                if (tab != tabs.last) const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final section in visibleSections)
          CompleteSummarySectionCard(section: section, order: widget.order),
      ],
    );
  }
}

class _SummaryTabChip extends StatelessWidget {
  const _SummaryTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primary : colors.border,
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
              child: Center(
                child: Text(
                  label,
                  style: textTheme.caption.copyWith(
                    color: selected
                        ? ServioColorTokens.onPrimary
                        : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
