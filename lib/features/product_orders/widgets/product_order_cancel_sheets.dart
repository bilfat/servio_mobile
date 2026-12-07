import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/product_order_controller.dart';
import '../models/product_order_models.dart';

/// Opens `CancelUnpaidCheckoutModal` for `CREATED` / `PAYMENT_PENDING` checkouts.
Future<bool?> showCancelUnpaidCheckoutModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Batalkan Checkout Belum Dibayar',
    subtitle: 'Membatalkan seluruh grup checkout ${order.checkoutGroupId}',
    child: CancelUnpaidCheckoutModal(controller: controller, order: order),
  );
}

/// Opens `CancelConfirmedModal` for `CONFIRMED` orders (100% instant refund to S-Pay).
Future<bool?> showCancelConfirmedModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Batalkan Pesanan (Refund 100%)',
    subtitle: '${order.orderNumber} · Dana kembali ke S-Pay',
    child: CancelConfirmedModal(controller: controller, order: order),
  );
}

/// Opens `RequestCancellationModal` for `PROCESSING` orders (12-hour merchant SLA).
Future<bool?> showRequestCancellationModal(
  BuildContext context, {
  required ProductOrderController controller,
  required ProductOrderModel order,
}) {
  return ServioBottomSheet.show<bool>(
    context,
    title: 'Ajukan Pembatalan ke Toko',
    subtitle: '${order.orderNumber} · ${order.merchantName}',
    child: RequestCancellationModal(controller: controller, order: order),
  );
}

/// Modal 1: Cancels an unpaid `CREATED`/`PAYMENT_PENDING` checkout group.
class CancelUnpaidCheckoutModal extends StatefulWidget {
  const CancelUnpaidCheckoutModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<CancelUnpaidCheckoutModal> createState() =>
      _CancelUnpaidCheckoutModalState();
}

class _CancelUnpaidCheckoutModalState extends State<CancelUnpaidCheckoutModal> {
  static const List<String> _presets = [
    'Ingin ubah produk atau alamat pengiriman',
    'Ingin ganti metode pembayaran',
    'Menemukan penawaran lain yang lebih sesuai',
  ];

  final TextEditingController _notesController = TextEditingController();
  String _selectedReason = _presets.first;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final extra = _notesController.text.trim();
    final combined = extra.isEmpty
        ? _selectedReason
        : '$_selectedReason ($extra)';
    AppMotion.mediumHaptic();
    final cancelled = widget.controller.hasRemoteSupport
        ? await widget.controller.cancelUnpaidCheckoutRemote(
            widget.order.checkoutGroupId,
            reason: combined,
          )
        : widget.controller.cancelUnpaidCheckout(
            widget.order.checkoutGroupId,
            reason: combined,
          );
    if (!mounted) return;
    if (cancelled == null) {
      FloatingToast.show(
        context,
        message: 'Checkout tidak dapat dibatalkan pada status saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Checkout berhasil dibatalkan sebelum pembayaran.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return _ReasonCancelFormBody(
      bannerMessage:
          'Pembatalan checkout akan membatalkan seluruh pesanan yang masih menunggu pembayaran dalam grup ini tanpa biaya apa pun.',
      bannerIcon: PhosphorIconsFill.info,
      presets: _presets,
      selectedReason: _selectedReason,
      onSelectReason: (val) => setState(() => _selectedReason = val),
      notesController: _notesController,
      notesLabel: 'Catatan Tambahan (Opsional)',
      submitLabel: 'Konfirmasi Batalkan',
      onSubmit: _submit,
    );
  }
}

/// Modal 2: Direct cancellation of a `CONFIRMED` order with 100% S-Pay refund.
class CancelConfirmedModal extends StatefulWidget {
  const CancelConfirmedModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<CancelConfirmedModal> createState() => _CancelConfirmedModalState();
}

class _CancelConfirmedModalState extends State<CancelConfirmedModal> {
  static const List<String> _presets = [
    'Salah pilih varian / ukuran',
    'Ingin ubah alamat pengiriman',
    'Pesanan tidak lagi dibutuhkan',
  ];

  final TextEditingController _notesController = TextEditingController();
  String _selectedReason = _presets.first;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final extra = _notesController.text.trim();
    final combined = extra.isEmpty
        ? _selectedReason
        : '$_selectedReason — $extra';
    AppMotion.mediumHaptic();
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.cancelOrderRemote(
            widget.order.id,
            reason: combined,
          )
        : widget.controller.cancelConfirmedOrder(
            widget.order.id,
            reason: combined,
          );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Pembatalan langsung hanya tersedia pada status CONFIRMED.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message:
          'Pesanan dibatalkan. Refund ${CurrencyFormatter.formatIdr(updated.totalAmount)} masuk ke S-Pay.',
      type: ToastType.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final total = CurrencyFormatter.formatIdr(widget.order.totalAmount);
    return _ReasonCancelFormBody(
      bannerMessage:
          'Dana sebesar $total akan langsung dikembalikan 100% ke Dompet Refund S-Pay Anda.',
      bannerIcon: PhosphorIconsFill.wallet,
      presets: _presets,
      selectedReason: _selectedReason,
      onSelectReason: (val) => setState(() => _selectedReason = val),
      notesController: _notesController,
      notesLabel: 'Catatan Pembatalan (Opsional)',
      submitLabel: 'Konfirmasi Pembatalan',
      onSubmit: _submit,
    );
  }
}

/// Modal 3: Cancellation request on a `PROCESSING` order with 12h operational merchant SLA.
class RequestCancellationModal extends StatefulWidget {
  const RequestCancellationModal({
    super.key,
    required this.controller,
    required this.order,
  });

  final ProductOrderController controller;
  final ProductOrderModel order;

  @override
  State<RequestCancellationModal> createState() =>
      _RequestCancellationModalState();
}

class _RequestCancellationModalState extends State<RequestCancellationModal> {
  static const List<String> _presets = [
    'Perlu ubah jadwal atau alamat',
    'Pesanan terlalu lama diproses toko',
    'Salah memilih tipe barang',
  ];

  final TextEditingController _notesController = TextEditingController();
  String _selectedReason = _presets.first;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final extra = _notesController.text.trim();
    final combined = extra.isEmpty
        ? _selectedReason
        : '$_selectedReason — $extra';
    AppMotion.mediumHaptic();
    final updated = widget.controller.hasRemoteSupport
        ? await widget.controller.requestCancellationRemote(
            widget.order.id,
            reason: combined,
          )
        : widget.controller.requestCancellationProcessing(
            widget.order.id,
            reason: combined,
          );
    if (!mounted) return;
    if (updated == null) {
      FloatingToast.show(
        context,
        message: 'Pengajuan pembatalan tidak dapat dikirim saat ini.',
        type: ToastType.error,
      );
      return;
    }
    FloatingToast.show(
      context,
      message: 'Pengajuan batal terkirim. Menunggu respon toko (SLA 12 jam).',
      type: ToastType.info,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final slaDeadline = DateFormatter.addOperatingHours(DateTime.now(), 12);
    final formattedDeadline = DateFormatter.formatDateTimeWib(slaDeadline);
    return _ReasonCancelFormBody(
      bannerMessage:
          'Pesanan sedang disiapkan toko. Toko memiliki SLA respon maksimal 12 jam operasional (Sen–Sab 09:00–17:00). Estimasi batas respon: $formattedDeadline.',
      bannerIcon: PhosphorIconsFill.clockCountdown,
      presets: _presets,
      selectedReason: _selectedReason,
      onSelectReason: (val) => setState(() => _selectedReason = val),
      notesController: _notesController,
      notesLabel: 'Alasan Detail untuk Toko (Opsional)',
      submitLabel: 'Kirim Pengajuan Batal',
      onSubmit: _submit,
    );
  }
}

class _ReasonCancelFormBody extends StatelessWidget {
  const _ReasonCancelFormBody({
    required this.bannerMessage,
    required this.bannerIcon,
    required this.presets,
    required this.selectedReason,
    required this.onSelectReason,
    required this.notesController,
    required this.notesLabel,
    required this.submitLabel,
    required this.onSubmit,
  });

  final String bannerMessage;
  final IconData bannerIcon;
  final List<String> presets;
  final String selectedReason;
  final ValueChanged<String> onSelectReason;
  final TextEditingController notesController;
  final String notesLabel;
  final String submitLabel;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.3)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(bannerIcon, size: 20, color: colors.warning),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  bannerMessage,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(color: colors.textPrimary),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          'Pilih Alasan',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final preset in presets)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: AppRadius.inputAll,
                child: Ink(
                  decoration: BoxDecoration(
                    color: selectedReason == preset
                        ? colors.skyLight
                        : colors.surfaceSoft,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(
                      color: selectedReason == preset
                          ? colors.primaryBright
                          : colors.border,
                    ),
                  ),
                  child: InkWell(
                    onTap: () {
                      AppMotion.selectionHaptic();
                      onSelectReason(preset);
                    },
                    borderRadius: AppRadius.inputAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selectedReason == preset
                                ? PhosphorIconsFill.radioButton
                                : PhosphorIconsRegular.circle,
                            size: 18,
                            color: selectedReason == preset
                                ? colors.primaryBright
                                : colors.textMuted,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              preset,
                              style: textTheme.bodySecondary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: selectedReason == preset
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          controller: notesController,
          label: notesLabel,
          hint: 'Tambahkan catatan bila diperlukan',
          maxLines: 2,
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.secondary(
          label: submitLabel,
          icon: PhosphorIconsRegular.xCircle,
          onPressed: onSubmit,
        ),
      ],
    );
  }
}
