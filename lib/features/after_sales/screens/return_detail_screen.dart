import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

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
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';

/// Physical product return detail & shipping tracking (`/returns/:returnId`, `CUST-25`).
class ReturnDetailScreen extends StatefulWidget {
  const ReturnDetailScreen({
    super.key,
    required this.returnId,
    this.controller,
  });

  final String returnId;
  final AfterSalesController? controller;

  @override
  State<ReturnDetailScreen> createState() => _ReturnDetailScreenState();
}

class _ReturnDetailScreenState extends State<ReturnDetailScreen> {
  AfterSalesController? _ownedController;
  final TextEditingController _courierController = TextEditingController();
  final TextEditingController _trackingController = TextEditingController();
  String? _courierErr;
  String? _trackingErr;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void dispose() {
    _courierController.dispose();
    _trackingController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _copyAddress(String address) {
    Clipboard.setData(ClipboardData(text: address));
    FloatingToast.show(
      context,
      message: 'Alamat Gudang QC disalin.',
      type: ToastType.success,
    );
  }

  void _submitTracking(ReturnShipmentModel item) {
    final courier = _courierController.text.trim();
    final tracking = _trackingController.text.trim();
    setState(() {
      _courierErr = courier.isEmpty ? 'Nama kurir wajib diisi' : null;
      _trackingErr = tracking.isEmpty ? 'Nomor resi wajib diisi' : null;
    });
    if (_courierErr != null || _trackingErr != null) return;

    final updated = _controller.submitReturnTracking(
      item.id,
      courierName: courier,
      trackingNumber: tracking,
    );
    if (updated == null) return;
    FloatingToast.show(
      context,
      message: 'Resi pengiriman retur ${updated.trackingNumber} tercatat.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final item = _controller.findReturnById(widget.returnId);
        if (item == null) {
          return FocusedPageScaffold(
            title: 'Detail Retur',
            body: Center(
              child: EmptyStateView(
                title: 'Data Retur Tidak Ditemukan',
                message: 'Nomor RMA pengembalian barang tidak tersedia.',
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
            ),
          );
        }

        final colors = context.servioColors;
        final textTheme = context.servioText;

        return FocusedPageScaffold(
          title: item.returnNumber,
          subtitle: '${item.orderNumber} · ${item.itemTitle}',
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            children: [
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
                            'Status Retur',
                            style: textTheme.h3.copyWith(color: colors.textPrimary),
                          ),
                          StatusBadge(
                            label: item.status.labelId,
                            tone: item.status == ReturnShipmentStatus.resolved
                                ? StatusBadgeTone.success
                                : StatusBadgeTone.info,
                            compact: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Nilai Pengembalian Dana: ${CurrencyFormatter.formatIdr(item.refundAmount)}',
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Status Finance: ${item.financeStatusLabel}',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Alamat Gudang QC Servio',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      item.warehouseAddress,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      item.qcSummary,
                      style: textTheme.caption.copyWith(color: colors.textMuted),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.outline(
                      label: 'Salin Alamat',
                      icon: PhosphorIconsRegular.copy,
                      onPressed: () => _copyAddress(item.warehouseAddress),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (item.trackingNumber != null)
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Resi Pengiriman Balik',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${item.courierName} · ${item.trackingNumber}',
                        style: textTheme.bodyPrimary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                )
              else
                GlassContainer(
                  tier: GlassTier.solid,
                  borderRadius: AppRadius.cardAll,
                  padding: AppSpacing.cardPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Input Resi Pengiriman Retur',
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_courier_field'),
                        controller: _courierController,
                        label: 'Nama Ekspedisi',
                        hint: 'Contoh: SiCepat Express, JNE',
                        errorText: _courierErr,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_tracking_field'),
                        controller: _trackingController,
                        label: 'Nomor Resi',
                        hint: 'Masukkan nomor resi pengiriman balik',
                        errorText: _trackingErr,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioButton.primary(
                        label: 'Kirim Nomor Resi',
                        icon: PhosphorIconsBold.paperPlaneRight,
                        onPressed: () => _submitTracking(item),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
