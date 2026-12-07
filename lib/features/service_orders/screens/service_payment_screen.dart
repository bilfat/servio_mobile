import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import '../widgets/payment_breakdown_card.dart';
import '../widgets/service_payment_sections.dart';

/// Focused Service Payment Gateway screen (`CUST-15`, `/payments/:paymentId`).
class ServicePaymentScreen extends StatefulWidget {
  const ServicePaymentScreen({
    super.key,
    required this.paymentId,
    this.serviceOrderController,
  });

  final String paymentId;
  final ServiceOrderController? serviceOrderController;

  @override
  State<ServicePaymentScreen> createState() => _ServicePaymentScreenState();
}

class _ServicePaymentScreenState extends State<ServicePaymentScreen> {
  static const int _initialPaymentSeconds = 1800; // 30 menit
  static const List<ServicePaymentMethod> _supportedMethods = [
    ServicePaymentMethod.qris,
    ServicePaymentMethod.bcaVa,
    ServicePaymentMethod.mandiriVa,
    ServicePaymentMethod.briVa,
    ServicePaymentMethod.bniVa,
    ServicePaymentMethod.gopay,
  ];

  ServiceOrderController? _ownedController;
  Timer? _countdownTimer;
  Timer? _verificationTimer;
  int _remainingSeconds = _initialPaymentSeconds;
  late ServicePaymentMethod _selectedMethod;
  bool _isVerifying = false;

  ServiceOrderController get _controller =>
      widget.serviceOrderController ??
      (_ownedController ??= ServiceOrderController());

  @override
  void initState() {
    super.initState();
    final order = _controller.findOrderById(widget.paymentId);
    final initial = order?.paymentMethod;
    _selectedMethod = _supportedMethods.contains(initial)
        ? initial!
        : ServicePaymentMethod.qris;
    if (order != null && _isPayable(order)) {
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_remainingSeconds <= 0) {
          timer.cancel();
          return;
        }
        setState(() {
          _remainingSeconds--;
          if (_remainingSeconds <= 0) {
            timer.cancel();
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _verificationTimer?.cancel();
    _ownedController?.dispose();
    super.dispose();
  }

  bool _isSurveyPayment(ServiceOrderModel order) =>
      order.subStatus == ServiceOrderSubStatus.diagnosisPending ||
      (!order.isSurveyPaid && order.diagnosis == null);

  int _payableAmount(ServiceOrderModel order) => _isSurveyPayment(order)
      ? order.surveyFee
      : order.remainingExecutionPayable;

  bool _isPayable(ServiceOrderModel order) {
    if (order.subStatus.isTerminal) return false;
    return order.subStatus == ServiceOrderSubStatus.diagnosisPending ||
        order.subStatus == ServiceOrderSubStatus.executionPending ||
        order.subStatus == ServiceOrderSubStatus.paymentOverdue;
  }

  String _vaNumberFor(ServiceOrderModel order) {
    final digits = order.id.replaceAll(RegExp(r'[^0-9]'), '').padLeft(4, '0');
    final prefix = switch (_selectedMethod) {
      ServicePaymentMethod.bcaVa => '8801',
      ServicePaymentMethod.mandiriVa => '8902',
      ServicePaymentMethod.briVa => '8881',
      ServicePaymentMethod.bniVa => '8808',
      _ => '8800',
    };
    return '$prefix 0812 $digits';
  }

  Future<void> _copyValue(String value, String label) async {
    AppMotion.lightHaptic();
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: '$label disalin ke clipboard.',
      type: ToastType.info,
    );
  }

  Future<void> _verifyPayment(ServiceOrderModel order) async {
    if (_isVerifying) return;
    AppMotion.mediumHaptic();
    if (_controller.hasRemoteSupport) {
      setState(() => _isVerifying = true);
      final updated = await _controller.syncOrderPaymentRemote(
        order.id,
        method: _selectedMethod,
      );
      if (!mounted) return;
      setState(() => _isVerifying = false);
      if (updated == null || _isPayable(updated)) {
        FloatingToast.show(
          context,
          message:
              _controller.syncError ??
              'Pembayaran masih menunggu konfirmasi gerbang pembayaran.',
          type: ToastType.info,
        );
        return;
      }
      _countdownTimer?.cancel();
      FloatingToast.show(
        context,
        message:
            'Pembayaran ${updated.orderNumber} via ${_selectedMethod.code} berhasil!',
        type: ToastType.success,
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(
          context,
        ).pushReplacementNamed(RouteNames.orderDetail(updated.id));
      }
      return;
    }

    setState(() => _isVerifying = true);
    _verificationTimer?.cancel();
    _verificationTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      final updated = _controller.payOrder(order.id, method: _selectedMethod);
      setState(() => _isVerifying = false);
      if (updated == null) {
        FloatingToast.show(
          context,
          message: 'Pembayaran tidak tersedia untuk status pesanan ini.',
          type: ToastType.error,
        );
        return;
      }
      _countdownTimer?.cancel();
      FloatingToast.show(
        context,
        message:
            'Pembayaran ${updated.orderNumber} via ${_selectedMethod.code} berhasil!',
        type: ToastType.success,
      );
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(
          context,
        ).pushReplacementNamed(RouteNames.orderDetail(updated.id));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final order = _controller.findOrderById(widget.paymentId);
        if (order == null) {
          return FocusedPageScaffold(
            title: 'Pembayaran Jasa',
            subtitle: widget.paymentId,
            body: EmptyStateView(
              title: 'Tagihan Tidak Ditemukan',
              message:
                  'Data pembayaran untuk "${widget.paymentId}" tidak ditemukan.',
              icon: PhosphorIconsRegular.receipt,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final isCancelled =
            order.mainStatus == ServiceOrderMainStatus.cancelled;
        final isPayable = !isCancelled && _isPayable(order);
        final payableAmount = _payableAmount(order);
        final vaNumber = _vaNumberFor(order);

        return FocusedPageScaffold(
          title: 'Pembayaran Jasa',
          subtitle: '${order.orderNumber} · ${order.providerName}',
          body: Stack(
            children: [
              ListView(
                cacheExtent: 600,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.xxl,
                ),
                children: [
                  ServicePaymentHeaderCard(
                    order: order,
                    isSurvey: _isSurveyPayment(order),
                    payableAmount: payableAmount,
                    remainingSeconds: _remainingSeconds,
                    isPayable: isPayable,
                    isCancelled: isCancelled,
                  ),
                  if (isCancelled) ...[
                    const SizedBox(height: AppSpacing.md),
                    ServicePaymentCancelledNotice(order: order),
                  ],
                  if (isPayable) ...[
                    const SizedBox(height: AppSpacing.md),
                    PaymentChannelSelectorCard(
                      methods: _supportedMethods,
                      selected: _selectedMethod,
                      onSelect: (method) {
                        AppMotion.selectionHaptic();
                        setState(() => _selectedMethod = method);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PaymentInstructionCard(
                      method: _selectedMethod,
                      vaNumber: vaNumber,
                      onCopyVa: () =>
                          _copyValue(vaNumber.replaceAll(' ', ''), 'Nomor VA'),
                      onCopyValue: _copyValue,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  PaymentBreakdownCard(order: order),
                  const SizedBox(height: AppSpacing.lg),
                  ServioButton.primary(
                    label: isCancelled
                        ? 'Pesanan Dibatalkan'
                        : isPayable
                        ? 'Cek Status Pembayaran'
                        : 'Pembayaran Sudah Selesai',
                    icon: isCancelled
                        ? PhosphorIconsRegular.xCircle
                        : PhosphorIconsRegular.checkCircle,
                    isLoading: _isVerifying,
                    onPressed: isPayable && !_isVerifying
                        ? () => _verifyPayment(order)
                        : null,
                  ),
                ],
              ),
              if (_isVerifying)
                Positioned.fill(
                  child: Container(
                    color: colors.background.withValues(alpha: 0.72),
                    alignment: Alignment.center,
                    padding: AppSpacing.heroPadding,
                    child: GlassContainer(
                      tier: GlassTier.frosted,
                      borderRadius: AppRadius.heroAll,
                      padding: AppSpacing.heroPadding,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircularProgressIndicator(
                            color: colors.primaryBright,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Memverifikasi Pembayaran...',
                            textAlign: TextAlign.center,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Menghubungkan ke kanal ${_selectedMethod.label}',
                            textAlign: TextAlign.center,
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
