import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../features/service_orders/controllers/service_order_controller.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Filter buckets for `BookingsListScreen` (`CUST-11`, `/bookings`).
enum BookingListFilter {
  all,
  pendingConfirmation,
  confirmed,
  completed;

  String get label => switch (this) {
    all => 'Semua',
    pendingConfirmation => 'Menunggu Konfirmasi',
    confirmed => 'Dikonfirmasi',
    completed => 'Selesai',
  };

  bool matches(ServiceOrderModel order) => switch (this) {
    all => true,
    pendingConfirmation =>
      order.mainStatus == ServiceOrderMainStatus.pendingPayment,
    confirmed =>
      order.mainStatus == ServiceOrderMainStatus.scheduled ||
      order.mainStatus == ServiceOrderMainStatus.inProgress,
    completed => order.mainStatus == ServiceOrderMainStatus.completed,
  };
}

/// Customer Bookings List screen (`CUST-11`, `/bookings`) with 4 filter tabs and quick booking CTA.
class BookingsListScreen extends StatefulWidget {
  const BookingsListScreen({
    super.key,
    this.serviceOrderController,
    this.initialFilter = BookingListFilter.all,
  });

  final ServiceOrderController? serviceOrderController;
  final BookingListFilter initialFilter;

  @override
  State<BookingsListScreen> createState() => _BookingsListScreenState();
}

class _BookingsListScreenState extends State<BookingsListScreen> {
  ServiceOrderController? _ownedController;
  late BookingListFilter _activeFilter;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    _activeFilter = widget.initialFilter;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncOrdersFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  void _openNewBooking() {
    Navigator.of(context).pushNamed(RouteNames.bookingsNew);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return FocusedPageScaffold(
      title: 'Daftar Booking',
      subtitle: 'Riwayat & pengajuan jadwal servis',
      showBackButton: Navigator.of(context).canPop(),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final filtered = _controller.orders
              .where(_activeFilter.matches)
              .toList(growable: false);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: ServioButton.primary(
                  key: const ValueKey('bookings_new_btn'),
                  label: 'Booking Baru',
                  icon: PhosphorIconsBold.plus,
                  onPressed: _openNewBooking,
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < BookingListFilter.values.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.sm),
                      _BookingFilterPill(
                        label: BookingListFilter.values[i].label,
                        selected:
                            BookingListFilter.values[i] == _activeFilter,
                        onTap: () => setState(
                          () => _activeFilter = BookingListFilter.values[i],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Divider(height: 1, color: colors.border),
              Expanded(
                child: filtered.isEmpty
                    ? EmptyStateView(
                        title: 'Belum Ada Booking',
                        message:
                            'Belum ada pesanan pada kategori "${_activeFilter.label}".',
                        icon: PhosphorIconsRegular.calendarBlank,
                        actionLabel: 'Booking Baru',
                        onAction: _openNewBooking,
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final order = filtered[index];
                          return _BookingSummaryCard(
                            order: order,
                            onTap: () => Navigator.of(context).pushNamed(
                              RouteNames.orderDetail(order.id),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BookingFilterPill extends StatelessWidget {
  const _BookingFilterPill({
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
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        color: selected ? colors.primary : colors.surfaceCard,
        borderRadius: AppRadius.pillAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.pillAll,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillAll,
              border: Border.all(
                color: selected ? colors.primary : colors.border,
              ),
            ),
            child: Text(
              label,
              style: textTheme.bodySecondary.copyWith(
                color: selected
                    ? ServioColorTokens.onPrimary
                    : colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BookingSummaryCard extends StatelessWidget {
  const _BookingSummaryCard({
    required this.order,
    required this.onTap,
  });

  final ServiceOrderModel order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.cardAll,
      child: Container(
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: colors.surfaceCard,
          borderRadius: AppRadius.cardAll,
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    order.orderNumber,
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label: order.subStatus.labelId,
                    tone: _toneForMainStatus(order.mainStatus),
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
            const SizedBox(height: AppSpacing.xs),
            Text(
              order.providerName,
              style: textTheme.bodySecondary.copyWith(
                color: colors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Icon(
                  PhosphorIconsRegular.calendarBlank,
                  size: 16,
                  color: colors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    '${order.scheduledDateLabel} • ${order.scheduledTimeLabel}',
                    style: AppTypography.tabularStyle(
                      textTheme.caption.copyWith(color: colors.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
            Divider(height: AppSpacing.lg, color: colors.border),
            Row(
              children: [
                Expanded(
                  child: Text(
                    order.diagnosis != null ? 'Total Biaya' : 'Biaya Survei',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(order.grandTotal),
                  style: AppTypography.tabularStyle(
                    textTheme.bodyPrimary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  StatusBadgeTone _toneForMainStatus(ServiceOrderMainStatus status) =>
      switch (status) {
        ServiceOrderMainStatus.pendingPayment => StatusBadgeTone.warning,
        ServiceOrderMainStatus.scheduled => StatusBadgeTone.info,
        ServiceOrderMainStatus.inProgress => StatusBadgeTone.primary,
        ServiceOrderMainStatus.completed => StatusBadgeTone.success,
        ServiceOrderMainStatus.cancelled => StatusBadgeTone.error,
      };
}
