import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/after_sales_controller.dart';
import '../models/after_sales_models.dart';
import '../widgets/return_inspection_breakdown_cards.dart';

/// Physical product return detail, 6-field shipping form & QC breakdown (`/returns/:returnId`, `CUST-25`).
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
  final TextEditingController _feeController = TextEditingController();
  final TextEditingController _receiptRefController = TextEditingController();
  final TextEditingController _feeProofRefController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String? _courierErr;

  AfterSalesController get _controller =>
      widget.controller ?? (_ownedController ??= AfterSalesController());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _controller.hasRemoteSupport) {
        unawaited(_controller.syncFromRemote());
      }
    });
  }

  @override
  void dispose() {
    _courierController.dispose();
    _trackingController.dispose();
    _feeController.dispose();
    _receiptRefController.dispose();
    _feeProofRefController.dispose();
    _notesController.dispose();
    _ownedController?.dispose();
    super.dispose();
  }

  void _copyAddress(String address) {
    Clipboard.setData(ClipboardData(text: address));
    FloatingToast.show(
      context,
      message: 'Alamat pengembalian disalin.',
      type: ToastType.success,
    );
  }

  Future<void> _submitTracking(ReturnShipmentModel item) async {
    final courier = _courierController.text.trim();
    setState(() {
      _courierErr = courier.isEmpty ? 'Nama kurir wajib diisi' : null;
    });
    if (_courierErr != null) return;

    final fee = int.tryParse(_feeController.text.trim()) ?? 0;
    if (_controller.hasRemoteSupport) {
      final remoteCase = await _controller.submitReturnShippingRemote(
        item.id,
        courierName: courier,
        trackingNumber: _trackingController.text.trim(),
        claimedFee: fee,
        shippingReceiptRef: _receiptRefController.text,
        feeProofRef: _feeProofRefController.text,
        customerNotes: _notesController.text,
      );
      if (!mounted) return;
      if (remoteCase == null) {
        FloatingToast.show(
          context,
          message: _controller.syncError ?? 'Gagal menyimpan resi retur.',
          type: ToastType.error,
        );
        return;
      }
      FloatingToast.show(
        context,
        message: 'Resi pengiriman retur ${remoteCase.returnTrackingNumber ?? "-"} tercatat.',
        type: ToastType.success,
      );
      return;
    }

    final updated = _controller.submitReturnTracking(
      item.id,
      courierName: courier,
      trackingNumber: _trackingController.text.trim(),
      claimedFee: fee,
      shippingReceiptRef: _receiptRefController.text,
      feeProofRef: _feeProofRefController.text,
      customerNotes: _notesController.text,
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
        final hasShipped =
            item.trackingNumber != null ||
            item.status == ReturnShipmentStatus.returnShipped ||
            item.status == ReturnShipmentStatus.itemReceived ||
            item.status == ReturnShipmentStatus.inspection ||
            item.status == ReturnShipmentStatus.resolved;
        final resolvedQc =
            item.qcInspection ??
            (item.inventoryDisposition != null || item.conditionFound != null
                ? QcInspectionModel(
                    outcome: item.status == ReturnShipmentStatus.rejected
                        ? 'MISMATCH'
                        : 'MATCHED',
                    quantityApproved:
                        item.status == ReturnShipmentStatus.rejected ? 0 : 1,
                    quantityInspected: 1,
                    isSkuMatched: item.status != ReturnShipmentStatus.rejected,
                    inventoryDisposition:
                        item.inventoryDisposition ?? 'RESTOCK',
                    conditionFound: item.conditionFound ?? item.qcSummary,
                  )
                : null);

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
              if (item.status == ReturnShipmentStatus.rejected) ...[
                ReturnRejectedBannerCard(
                  title: 'Pengajuan Retur Ditolak Toko',
                  rejectionReason:
                      item.rejectionReason ??
                      'Klaim tidak memenuhi syarat verifikasi penerimaan.',
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              _ReturnStatusCard(item: item),
              const SizedBox(height: AppSpacing.md),
              ReturnOverviewCard(shipment: item),
              const SizedBox(height: AppSpacing.md),
              GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Alamat Pengembalian Retur Servio',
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
              if (hasShipped && item.courierName != null)
                _SubmittedReturnShippingCard(item: item)
              else if (item.status != ReturnShipmentStatus.rejected)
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
                        label: '1. Nama Ekspedisi / Kurir *',
                        hint: 'Contoh: SiCepat Express, JNE, Kurir Toko',
                        errorText: _courierErr,
                        onChanged: (_) {
                          if (_courierErr != null) {
                            setState(() => _courierErr = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_tracking_field'),
                        controller: _trackingController,
                        label: '2. Nomor Resi (Opsional)',
                        hint: 'Kosongkan jika antar langsung / Kurir Toko',
                        helperText:
                            'Opsional untuk pengantaran langsung ke gudang.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_fee_field'),
                        controller: _feeController,
                        label: '3. Klaim Ongkir Aktual (Rp)',
                        hint: 'Contoh: 12000',
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_receipt_ref_field'),
                        controller: _receiptRefController,
                        label: '4. Referensi / Foto Resi Pengiriman',
                        hint: 'Contoh: foto_resi_retur.jpg',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_fee_proof_field'),
                        controller: _feeProofRefController,
                        label: '5. Bukti Pembayaran Ongkir (Opsional)',
                        hint: 'Contoh: struk_ongkir.jpg',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      ServioTextField(
                        key: const Key('return_detail_notes_field'),
                        controller: _notesController,
                        label: '6. Catatan Pengiriman',
                        hint: 'Contoh: Dikemas bubble wrap 3 lapis',
                        maxLines: 2,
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
              if (item.warehouseReceipt != null) ...[
                const SizedBox(height: AppSpacing.md),
                WarehouseReceiptCard(receipt: item.warehouseReceipt!),
              ],
              if (resolvedQc != null) ...[
                const SizedBox(height: AppSpacing.md),
                QcInspectionCard(qc: resolvedQc),
              ],
              if (item.shippingExpenses != null) ...[
                const SizedBox(height: AppSpacing.md),
                ShippingExpensesBreakdownCard(expenses: item.shippingExpenses!),
              ],
              if (item.status == ReturnShipmentStatus.resolved ||
                  item.resolutionType != null ||
                  item.refundDestination != null) ...[
                const SizedBox(height: AppSpacing.md),
                ReturnResolutionFinanceCard(
                  shipment: item,
                  onOpenSpay: () =>
                      Navigator.of(context).pushNamed(RouteNames.spay),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ReturnStatusCard extends StatelessWidget {
  const _ReturnStatusCard({required this.item});

  final ReturnShipmentModel item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final tone = switch (item.status) {
      ReturnShipmentStatus.resolved => StatusBadgeTone.success,
      ReturnShipmentStatus.rejected => StatusBadgeTone.error,
      _ => StatusBadgeTone.info,
    };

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
                  'Status Retur',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: item.status.labelId,
                  tone: tone,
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
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SubmittedReturnShippingCard extends StatelessWidget {
  const _SubmittedReturnShippingCard({required this.item});

  final ReturnShipmentModel item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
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
            '${item.courierName} · ${item.trackingNumber ?? "Tanpa Resi"}',
            style: textTheme.bodyPrimary.copyWith(
              color: colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (item.claimedFee > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Klaim Ongkir: ${CurrencyFormatter.formatIdr(item.claimedFee)}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (item.shippingReceiptRef != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ref Foto Resi: ${item.shippingReceiptRef}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (item.feeProofRef != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Bukti Ongkir: ${item.feeProofRef}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (item.customerNotes != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Catatan: ${item.customerNotes}',
              style: textTheme.caption.copyWith(color: colors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
