import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../controllers/worker_portal_controller.dart';
import '../models/worker_portal_enums.dart';
import '../models/worker_sparepart_models.dart';

/// Modal dialogs invoked from [WorkerSparepartStationTabs] (`D2–D11`).
class WorkerSparepartStationDialogs {
  const WorkerSparepartStationDialogs._();

  static Future<void> openAddProviderDialog(
    BuildContext context, {
    required String jobId,
    required WorkerPortalController controller,
  }) async {
    final nameCtrl = TextEditingController(
      text: 'Kapasitor Dual Running 35+1.5uF',
    );
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController(text: '125000');
    final reasonCtrl = TextEditingController(
      text: 'Stok cadangan bengkel terpasang sesuai hasil pengecekan unit.',
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgContext) => AlertDialog(
        title: const Text('Ajukan Sparepart Bengkel'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ServioTextField(controller: nameCtrl, hint: 'Nama sparepart'),
              const SizedBox(height: AppSpacing.xs),
              ServioTextField(
                controller: qtyCtrl,
                hint: 'Jumlah',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.xs),
              ServioTextField(
                controller: priceCtrl,
                hint: 'Harga satuan (Rp)',
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.xs),
              ServioTextField(
                controller: reasonCtrl,
                hint: 'Alasan teknis',
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dlgContext).pop(true),
            child: const Text('Simpan Ajuan'),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      controller.addProviderMaterial(
        jobId,
        partName: nameCtrl.text,
        quantity: int.tryParse(qtyCtrl.text.trim()) ?? 1,
        unitPrice: int.tryParse(priceCtrl.text.trim()) ?? 0,
        reason: reasonCtrl.text,
      );
      FloatingToast.show(
        context,
        message: 'Sparepart bengkel berhasil diajukan.',
        type: ToastType.success,
      );
    }
    nameCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();
    reasonCtrl.dispose();
  }

  static Future<void> openRecommendPreviewDialog(
    BuildContext context, {
    required String jobId,
    required WorkerPortalController controller,
    required WorkerPartnerProduct product,
    required ValueChanged<WorkerSparepartStationTab> onTabChanged,
  }) async {
    final reasonCtrl = TextEditingController(
      text: 'Diperlukan penggantian unit ${product.title} sesuai diagnosa.',
    );
    final send = await showDialog<bool>(
      context: context,
      builder: (dlgContext) => AlertDialog(
        title: const Text('Pratinjau Rekomendasi Klien'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(product.title),
            const SizedBox(height: AppSpacing.xs),
            Text(CurrencyFormatter.formatIdr(product.unitPrice)),
            const SizedBox(height: AppSpacing.sm),
            ServioTextField(
              controller: reasonCtrl,
              hint: 'Alasan teknis untuk pelanggan',
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dlgContext).pop(true),
            child: const Text('Kirim Rekomendasi'),
          ),
        ],
      ),
    );
    if (send == true && context.mounted) {
      controller.submitPartRecommendation(
        jobId,
        product: product,
        reason: reasonCtrl.text,
      );
      onTabChanged(WorkerSparepartStationTab.recommendation);
      FloatingToast.show(
        context,
        message: 'Rekomendasi suku cadang dikirim ke aplikasi pelanggan!',
        type: ToastType.success,
      );
    }
    reasonCtrl.dispose();
  }

  static Future<void> openHandoffDialog(
    BuildContext context, {
    required String jobId,
    required WorkerPortalController controller,
    required WorkerProductRecommendation rec,
    required String customerName,
    required ValueChanged<WorkerSparepartStationTab> onTabChanged,
  }) async {
    const shippingFee = 15000;
    const platformFee = 5000;
    final grandTotal = rec.priceSnapshot + shippingFee + platformFee;
    final boldStyle = context.servioText.bodySecondary.copyWith(
      fontWeight: FontWeight.w700,
      color: context.servioColors.textPrimary,
    );
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dlgContext) => AlertDialog(
        title: const Text('Lembar Konfirmasi Klien (Handoff)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Serahkan layar ini kepada $customerName.'),
            const SizedBox(height: AppSpacing.sm),
            Text(rec.productTitle, style: boldStyle),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Harga Suku Cadang Asli: ${CurrencyFormatter.formatIdr(rec.priceSnapshot)}',
            ),
            Text(
              'Biaya Pengiriman Kurir Instan: ${CurrencyFormatter.formatIdr(shippingFee)}',
            ),
            Text(
              'Biaya Layanan Aplikasi: ${CurrencyFormatter.formatIdr(platformFee)}',
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Total Pembayaran: ${CurrencyFormatter.formatIdr(grandTotal)}',
              style: boldStyle,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dlgContext).pop(true),
            child: const Text('Pelanggan Setuju & Terbitkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      final orderId = controller.confirmCustomerHandoff(jobId, rec.id);
      onTabChanged(WorkerSparepartStationTab.shipment);
      FloatingToast.show(
        context,
        message: 'Pesanan produk #$orderId diterbitkan ke toko mitra!',
        type: ToastType.success,
      );
    }
  }

  static Future<void> openUsageRecordDialog(
    BuildContext context, {
    required String jobId,
    required WorkerPortalController controller,
  }) async {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final barcodeCtrl = TextEditingController();
    final serialCtrl = TextEditingController();
    var source = SparepartSource.provider;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgContext) => StatefulBuilder(
        builder: (stCtx, setDlgState) => AlertDialog(
          title: const Text('Catat Pemasangan Part (D10)'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final s in SparepartSource.values)
                      ChoiceChip(
                        label: Text(s.shortLabel),
                        selected: source == s,
                        onSelected: (_) => setDlgState(() => source = s),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                ServioTextField(controller: nameCtrl, hint: 'Nama material/part'),
                const SizedBox(height: AppSpacing.xs),
                ServioTextField(
                  controller: qtyCtrl,
                  hint: 'Qty',
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: AppSpacing.xs),
                ServioTextField(controller: barcodeCtrl, hint: 'Barcode baru'),
                const SizedBox(height: AppSpacing.xs),
                ServioTextField(controller: serialCtrl, hint: 'Serial lama'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dlgContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dlgContext).pop(true),
              child: const Text('Simpan Catatan'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && context.mounted && nameCtrl.text.trim().isNotEmpty) {
      controller.addInstalledUsageRecord(
        jobId: jobId,
        name: nameCtrl.text.trim(),
        quantity: int.tryParse(qtyCtrl.text.trim()) ?? 1,
        source: source,
        barcodeNew: barcodeCtrl.text,
        serialOld: serialCtrl.text,
      );
      FloatingToast.show(
        context,
        message: 'Catatan pemasangan berhasil dicatat.',
        type: ToastType.success,
      );
    }
    nameCtrl.dispose();
    qtyCtrl.dispose();
    barcodeCtrl.dispose();
    serialCtrl.dispose();
  }

  static Future<void> openFallbackDialog(
    BuildContext context, {
    required String jobId,
    required WorkerPortalController controller,
    required ({String code, String title, String desc}) option,
  }) async {
    final notesCtrl = TextEditingController();
    final altCtrl = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dlgContext) => AlertDialog(
        title: Text(option.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (option.code == 'ALTERNATIVE_PRODUCT_USED') ...[
              ServioTextField(
                controller: altCtrl,
                hint: 'Nama part substitusi yang digunakan',
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            ServioTextField(
              controller: notesCtrl,
              hint: 'Catatan lapangan untuk audit bengkel...',
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dlgContext).pop(true),
            child: const Text('Simpan Opsi Alternatif'),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      controller.submitSparepartFallback(
        jobId,
        typeCode: option.code,
        title: option.title,
        notes: notesCtrl.text,
        alternativeProductTitle: altCtrl.text,
      );
      FloatingToast.show(
        context,
        message: 'Penyesuaian jalur pengadaan berhasil disimpan.',
        type: ToastType.success,
      );
    }
    notesCtrl.dispose();
    altCtrl.dispose();
  }
}
