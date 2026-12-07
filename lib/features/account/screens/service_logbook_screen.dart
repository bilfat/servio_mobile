import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';

/// Chronological asset service logbook with PDF export toast & same-technician rebook (`/history`, `CUST-27`).
class ServiceLogbookScreen extends StatefulWidget {
  const ServiceLogbookScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<ServiceLogbookScreen> createState() => _ServiceLogbookScreenState();
}

class _ServiceLogbookScreenState extends State<ServiceLogbookScreen> {
  AccountHubController? _ownedController;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.isLogbookRemoteEnabled) {
        unawaited(_controller.loadLogbook());
      }
    });
  }

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final entries = _controller.logbook;

        return FocusedPageScaffold(
          title: 'Buku Logbook Servis',
          subtitle: 'Catatan perawatan & suku cadang terpasang resmi',
          body: entries.isEmpty
              ? Center(
                  child: _controller.isLoadingLogbook
                      ? const CircularProgressIndicator()
                      : EmptyStateView(
                          title: 'Belum Ada Riwayat Servis',
                          message:
                              'Catatan perawatan perangkat dan suku cadang terpasang akan muncul setelah order selesai.',
                          icon: PhosphorIconsRegular.notebook,
                          actionLabel: 'Cari Jasa Servis',
                          onAction: () => Navigator.of(
                            context,
                          ).pushNamed(RouteNames.services),
                        ),
                )
              : RefreshIndicator(
                  onRefresh: _controller.isLogbookRemoteEnabled
                      ? _controller.loadLogbook
                      : () async {},
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    children: [
                      if (_controller.isLoadingLogbook) ...[
                        const LinearProgressIndicator(),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      ServioButton.outline(
            label: 'Ekspor PDF Logbook',
            icon: PhosphorIconsRegular.filePdf,
            onPressed: () => FloatingToast.show(
              context,
              message: 'Ringkasan PDF Logbook Servis siap diunduh.',
              type: ToastType.success,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (final entry in entries) ...[
            GlassContainer(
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
                          entry.dateLabel,
                          style: textTheme.microLabel.copyWith(
                            color: colors.textMuted,
                          ),
                        ),
                        const StatusBadge(
                          label: 'Terverifikasi',
                          tone: StatusBadgeTone.success,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    entry.title,
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${entry.assetName} · ${entry.providerName} (${entry.technicianName})',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Biaya Total: ${CurrencyFormatter.formatIdr(entry.costIdr)}',
                    style: AppTypography.tabularStyle(
                      textTheme.bodySecondary.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Part Diganti: ${entry.partsReplaced.join(', ')}',
                    style: textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Catatan Teknisi: ${entry.technicianNotes}',
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ServioButton.primary(
                    label: 'Panggil Teknisi yang Sama',
                    isExpanded: false,
                    onPressed: () => Navigator.of(context).pushNamed(
                      RouteNames.bookingsNewWith(
                        serviceId: entry.linkedServiceId,
                        providerId: entry.providerId,
                        rebookOrderId: entry.effectiveRebookOrderId,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
                ),
        );
      },
    );
  }
}
