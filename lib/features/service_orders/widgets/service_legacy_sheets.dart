import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/service_order_controller.dart';
import '../models/service_order_models.dart';

/// Structured 6-category dispute options aligned with legacy `05B` web parity.
class LegacyDisputeCategory {
  const LegacyDisputeCategory(this.code, this.label);

  final String code;
  final String label;

  static const List<LegacyDisputeCategory> values = [
    LegacyDisputeCategory(
      'SERVICE_NOT_COMPLETED',
      'Pekerjaan Belum Selesai Sepenuhnya',
    ),
    LegacyDisputeCategory(
      'POOR_QUALITY',
      'Hasil Kerja Tidak Berfungsi / Masih Rusak',
    ),
    LegacyDisputeCategory(
      'WRONG_SPAREPART',
      'Suku Cadang Tidak Sesuai / Salah Tipe',
    ),
    LegacyDisputeCategory(
      'DAMAGED_ITEM',
      'Terjadi Kerusakan Unit Saat Pengerjaan',
    ),
    LegacyDisputeCategory(
      'OVERCHARGED',
      'Biaya Ditagihkan Tidak Sesuai Kesepakatan',
    ),
    LegacyDisputeCategory('OTHER', 'Masalah Lainnya'),
  ];
}

/// 1. Legacy PriceAdjustmentSheet (mandatory scope approve/reject).
Future<void> showLegacyPriceAdjustmentSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Penyesuaian Biaya (Legacy)',
    subtitle: '${order.orderNumber} · Ruang Lingkup Wajib / Opsional',
    child: PriceAdjustmentSheet(controller: controller, order: order),
  );
}

/// 2. Legacy 3-option Partner Merchant Sparepart Recommendation modal + linked 05A summary.
Future<void> showPartnerSparepartRecommendationSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Rekomendasi Suku Cadang Mitra',
    subtitle: 'Transparansi 100% — Tanpa Biaya Afiliasi Tambahan',
    child: PartnerSparepartRecommendationSheet(
      controller: controller,
      order: order,
    ),
  );
}

/// 3. Legacy Official Customer Invoice modal (`INV-...`).
Future<void> showOfficialInvoiceSheet(
  BuildContext context, {
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Invoice Resmi Pelanggan',
    subtitle: 'INV-${order.id.toUpperCase()} · Dokumen Resmi SERVIO',
    stickyFooter: ServioButton.primary(
      label: 'Tutup Invoice',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: OfficialInvoiceSheet(order: order),
  );
}

/// 4. Legacy Structured 6-category Dispute Sheet.
Future<void> showStructuredDisputeSheet(
  BuildContext context, {
  required ServiceOrderController controller,
  required ServiceOrderModel order,
}) {
  return ServioBottomSheet.show<void>(
    context,
    title: 'Laporkan Masalah / Sengketa',
    subtitle: '${order.orderNumber} · Dana Dibekukan Selama Mediasi',
    child: StructuredDisputeSheet(controller: controller, order: order),
  );
}

/// 5. 1-click Legacy Rebook helper routing to `/bookings/new?rebookOrderId=...`.
void triggerLegacyCustomerRebook(
  BuildContext context, {
  required ServiceOrderModel order,
}) {
  AppMotion.mediumHaptic();
  Navigator.of(
    context,
  ).pushNamed(RouteNames.bookingsNewWith(rebookOrderId: order.id));
}

/// Interactive PriceAdjustmentSheet supporting mandatory vs optional scope rejection.
class PriceAdjustmentSheet extends StatefulWidget {
  const PriceAdjustmentSheet({
    super.key,
    required this.controller,
    required this.order,
  });

  final ServiceOrderController controller;
  final ServiceOrderModel order;

  @override
  State<PriceAdjustmentSheet> createState() => _PriceAdjustmentSheetState();
}

class _PriceAdjustmentSheetState extends State<PriceAdjustmentSheet> {
  final TextEditingController _reasonController = TextEditingController();
  bool _isMandatoryScope = true;
  bool _showRejectBox = false;
  String? _errorText;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  void _approve() {
    AppMotion.mediumHaptic();
    widget.controller.resolveLegacyPriceAdjustment(
      widget.order.id,
      approve: true,
      isMandatoryScope: _isMandatoryScope,
      reason: 'Disetujui oleh pelanggan',
    );
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: 'Penyesuaian biaya disetujui!',
      type: ToastType.success,
    );
    Navigator.of(context).pop();
  }

  void _reject() {
    final trimmed = _reasonController.text.trim();
    if (trimmed.length < 5) {
      setState(() => _errorText = 'Alasan penolakan minimal 5 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    widget.controller.resolveLegacyPriceAdjustment(
      widget.order.id,
      approve: false,
      isMandatoryScope: _isMandatoryScope,
      reason: trimmed,
    );
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: _isMandatoryScope
          ? 'Biaya wajib ditolak. Layanan dihentikan (Service Blocked).'
          : 'Biaya tambahan ditolak. Layanan lanjut standar.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final amount = widget.order.diagnosis != null
        ? widget.order.grandTotal
        : widget.order.surveyFee + 185000;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.warningSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total Penyesuaian: ${CurrencyFormatter.formatIdr(amount)}',
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                widget.order.diagnosis?.findings ??
                    'Ditemukan kebutuhan penggantian komponen tambahan di lapangan.',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        CheckboxListTile(
          value: _isMandatoryScope,
          onChanged: (v) => setState(() => _isMandatoryScope = v ?? true),
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Ruang Lingkup Wajib (Mandatory Scope)',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            _isMandatoryScope
                ? 'Jika ditolak, pengerjaan dihentikan demi keselamatan unit.'
                : 'Jika ditolak, pengerjaan lanjut tanpa komponen tambahan.',
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (!_showRejectBox) ...[
          ServioButton.primary(
            label: 'Setujui Penyesuaian Biaya',
            icon: PhosphorIconsRegular.checkCircle,
            onPressed: _approve,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Tolak Penyesuaian',
            icon: PhosphorIconsRegular.xCircle,
            onPressed: () => setState(() => _showRejectBox = true),
          ),
        ] else ...[
          ServioTextField(
            controller: _reasonController,
            label: 'Alasan Penolakan',
            hint: 'Contoh: Biaya melebihi estimasi awal.',
            maxLines: 2,
            errorText: _errorText,
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.secondary(
            label: 'Konfirmasi Tolak Penyesuaian',
            icon: PhosphorIconsRegular.xCircle,
            onPressed: _reject,
          ),
        ],
      ],
    );
  }
}

/// 3-option Partner Merchant Sparepart Recommendation card & linked 05A summary.
class PartnerSparepartRecommendationSheet extends StatefulWidget {
  const PartnerSparepartRecommendationSheet({
    super.key,
    required this.controller,
    required this.order,
  });

  final ServiceOrderController controller;
  final ServiceOrderModel order;

  @override
  State<PartnerSparepartRecommendationSheet> createState() =>
      _PartnerSparepartRecommendationSheetState();
}

class _PartnerSparepartRecommendationSheetState
    extends State<PartnerSparepartRecommendationSheet> {
  String? _selectedChoice;

  void _choose(String choice, String toastMsg) {
    AppMotion.mediumHaptic();
    setState(() => _selectedChoice = choice);
    FloatingToast.show(context, message: toastMsg, type: ToastType.success);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final linked = widget.controller.productOrders.isNotEmpty
        ? widget.controller.productOrders.first
        : null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kapasitor AC Daikin 35uF 450VAC Original',
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const StatusBadge(
                    label: 'Kompatibel',
                    tone: StatusBadgeTone.success,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Toko Rekanan: Sentra Sparepart HVAC · Rp 180.000 (+Ongkir Rp 15.000)',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Zero Surcharge: Harga normal toko tanpa markup biaya afiliasi.',
                style: textTheme.microLabel.copyWith(color: colors.primaryBright),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.primary(
          label: 'Beli Produk Ini (Rp 195.000)',
          icon: PhosphorIconsRegular.shoppingBag,
          onPressed: () => _choose(
            'RECOMMENDED',
            'Pesanan produk dibuat di Toko Rekanan Sentra Sparepart HVAC.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Pilih Toko Lain',
          icon: PhosphorIconsRegular.storefront,
          onPressed: () => _choose(
            'OTHER_MERCHANT',
            'Dialihkan ke opsi toko rekanan alternatif.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Saya Beli Sendiri',
          icon: PhosphorIconsRegular.user,
          onPressed: () => _choose(
            'SELF_PURCHASE',
            'Status diperbarui: Pengadaan suku cadang mandiri (Rp 0).',
          ),
        ),
        if (_selectedChoice != null) ...[
          const SizedBox(height: AppSpacing.sm),
          StatusBadge(
            label: 'Pilihan tercatat: $_selectedChoice',
            tone: StatusBadgeTone.success,
          ),
        ],
        if (linked != null) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: colors.primaryBright.withValues(alpha: 0.28),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ringkasan Order 05A Terkait (${linked.orderNumber})',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${linked.merchantName} · ${linked.status.labelId} · ${CurrencyFormatter.formatIdr(linked.totalAmount)}',
                  style: textTheme.caption.copyWith(color: colors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Official Customer Invoice Modal (`INV-...`).
class OfficialInvoiceSheet extends StatelessWidget {
  const OfficialInvoiceSheet({super.key, required this.order});

  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final invCode = 'INV-${order.id.toUpperCase()}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    invCode,
                    style: AppTypography.tabularStyle(
                      textTheme.h3.copyWith(color: colors.primaryBright),
                    ),
                  ),
                  StatusBadge(
                    label: order.isExecutionPaid || order.isSurveyPaid
                        ? 'TERCATAT'
                        : 'MENUNGGU BAYAR',
                    tone: order.isExecutionPaid || order.isSurveyPaid
                        ? StatusBadgeTone.success
                        : StatusBadgeTone.warning,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Layanan: ${order.serviceTitle}',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                'Penyedia: ${order.providerName}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _InvoiceRow(
          label: 'Biaya Survei',
          value: CurrencyFormatter.formatIdr(order.surveyFee),
        ),
        _InvoiceRow(
          label: 'Jasa Pengerjaan',
          value: CurrencyFormatter.formatIdr(order.workTotal),
        ),
        _InvoiceRow(
          label: 'Suku Cadang & Material',
          value: CurrencyFormatter.formatIdr(order.sparepartTotal),
        ),
        _InvoiceRow(
          label: 'Biaya Layanan Platform',
          value: CurrencyFormatter.formatIdr(order.platformFee),
        ),
        if (order.surveyDeduction > 0)
          _InvoiceRow(
            label: 'Potongan Survei',
            value: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
          ),
        Divider(height: AppSpacing.lg, color: colors.border),
        _InvoiceRow(
          label: 'Total Tagihan Customer',
          value: CurrencyFormatter.formatIdr(order.grandTotal),
          isBold: true,
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.infoSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.info.withValues(alpha: 0.3)),
          ),
          child: Text(
            'Jaminan Tagihan Transparan: Merchant Affiliate Fee tidak pernah dibebankan ke invoice pelanggan.',
            style: textTheme.caption.copyWith(color: colors.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  final String label;
  final String value;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: (isBold ? textTheme.bodyPrimary : textTheme.bodySecondary)
                  .copyWith(
                    color: isBold ? colors.textPrimary : colors.textSecondary,
                    fontWeight: isBold ? FontWeight.w700 : FontWeight.w400,
                  ),
            ),
          ),
          Text(
            value,
            style: AppTypography.tabularStyle(
              (isBold ? textTheme.h3 : textTheme.bodySecondary).copyWith(
                color: isBold ? colors.primaryBright : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Structured 6-category Dispute Sheet (`SERVICE_NOT_COMPLETED` .. `OTHER`).
class StructuredDisputeSheet extends StatefulWidget {
  const StructuredDisputeSheet({
    super.key,
    required this.controller,
    required this.order,
  });

  final ServiceOrderController controller;
  final ServiceOrderModel order;

  @override
  State<StructuredDisputeSheet> createState() => _StructuredDisputeSheetState();
}

class _StructuredDisputeSheetState extends State<StructuredDisputeSheet> {
  final TextEditingController _descController = TextEditingController();
  String _selectedCode = LegacyDisputeCategory.values[1].code;
  String? _errorText;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _descController.text.trim();
    if (trimmed.length < 10) {
      setState(() => _errorText = 'Deskripsi masalah minimal 10 karakter.');
      return;
    }
    AppMotion.mediumHaptic();
    widget.controller.submitLegacyDispute(
      widget.order.id,
      categoryCode: _selectedCode,
      description: trimmed,
    );
    if (!mounted) return;
    FloatingToast.show(
      context,
      message: 'Laporan sengketa ($_selectedCode) terkirim. Dana dibekukan CS.',
      type: ToastType.warning,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Kategori Masalah',
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final cat in LegacyDisputeCategory.values)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: InkWell(
                onTap: () {
                  AppMotion.selectionHaptic();
                  setState(() => _selectedCode = cat.code);
                },
                borderRadius: AppRadius.inputAll,
                child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: _selectedCode == cat.code
                      ? colors.errorSubtle
                      : colors.surfaceSoft,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(
                    color: _selectedCode == cat.code
                        ? colors.error
                        : colors.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedCode == cat.code
                          ? PhosphorIconsFill.radioButton
                          : PhosphorIconsRegular.circle,
                      size: 18,
                      color: _selectedCode == cat.code
                          ? colors.error
                          : colors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '${cat.label} (${cat.code})',
                        style: textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: _selectedCode == cat.code
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          controller: _descController,
          label: 'Deskripsi Detail Kendala',
          hint: 'Jelaskan kendala hasil kerja atau suku cadang secara rinci...',
          maxLines: 3,
          errorText: _errorText,
          onChanged: (_) {
            if (_errorText != null) setState(() => _errorText = null);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.secondary(
          label: 'Kirim Komplain & Bekukan Dana',
          icon: PhosphorIconsRegular.warningOctagon,
          onPressed: _submit,
        ),
      ],
    );
  }
}
