import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Official warranty certificate sheet showing partner badge, remaining days,
/// Rp 0 guarantee, split coverage vs exclusions, and origin order link.
class WarrantyCertificateSheet extends StatelessWidget {
  const WarrantyCertificateSheet({
    super.key,
    required this.warranty,
    this.onOpenOrder,
  });

  final WarrantyCardModel warranty;
  final VoidCallback? onOpenOrder;

  static Future<void> show(
    BuildContext context, {
    required WarrantyCardModel warranty,
    VoidCallback? onClaim,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Sertifikat Garansi Resmi',
      subtitle: '${warranty.orderNumber} · ${warranty.partnerName}',
      stickyFooter: Row(
        children: [
          Expanded(
            child: ServioButton.outline(
              label: 'Tutup',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          if (onClaim != null &&
              warranty.isActive &&
              !warranty.hasClaimHistory &&
              !warranty.needsActivation) ...[
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ServioButton.primary(
                label: 'Ajukan Klaim',
                icon: PhosphorIconsBold.shieldPlus,
                onPressed: () {
                  Navigator.of(context).pop();
                  onClaim();
                },
              ),
            ),
          ],
        ],
      ),
      child: WarrantyCertificateSheet(
        warranty: warranty,
        onOpenOrder: () {
          Navigator.of(context).pop();
          final route = warranty.category == AfterSalesCategory.product
              ? RouteNames.productOrderDetail(warranty.orderId)
              : RouteNames.orderDetail(warranty.orderId);
          Navigator.of(context).pushNamed(route);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final isService = warranty.category == AfterSalesCategory.service;
    final coverages = warranty.coverageItems.isNotEmpty
        ? warranty.coverageItems
        : <String>[warranty.termsSummary];
    final exclusions = warranty.exclusionItems.isNotEmpty
        ? warranty.exclusionItems
        : const <String>[
            'Kerusakan fisik akibat benturan, cairan, atau modifikasi di luar Servio.',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.sky),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  StatusBadge(
                    label: isService
                        ? 'Mitra Servis Resmi'
                        : 'Toko Terverifikasi',
                    tone: StatusBadgeTone.primary,
                    icon: isService
                        ? PhosphorIconsBold.wrench
                        : PhosphorIconsBold.storefront,
                    compact: true,
                  ),
                  const StatusBadge(
                    label: 'Bebas Biaya (Rp 0)',
                    tone: StatusBadgeTone.success,
                    icon: PhosphorIconsBold.sealCheck,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                warranty.title,
                style: textTheme.h3.copyWith(color: colors.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${warranty.partnerName} · ${warranty.orderNumber}',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _MetaPill(
                      label: 'Masa Berlaku',
                      value: warranty.validUntilLabel,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _MetaPill(
                      label: 'Sisa Perlindungan',
                      value: warranty.remainingDays > 0
                          ? '${warranty.remainingDays} Hari'
                          : 'Berakhir',
                      highlight: warranty.remainingDays > 0,
                    ),
                  ),
                ],
              ),
              if (warranty.technicianName != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Teknisi Pelaksana: ${warranty.technicianName}',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
              if (warranty.diagnosisSummary != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Tindakan Asal: ${warranty.diagnosisSummary}',
                  style: textTheme.caption.copyWith(color: colors.textSecondary),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _PolicySectionBox(
          title: 'Cakupan Garansi',
          icon: PhosphorIconsFill.checkCircle,
          toneColor: colors.success,
          surfaceColor: colors.successSubtle,
          items: coverages,
        ),
        const SizedBox(height: AppSpacing.sm),
        _PolicySectionBox(
          title: 'Pengecualian',
          icon: PhosphorIconsFill.xCircle,
          toneColor: colors.error,
          surfaceColor: colors.errorSubtle,
          items: exclusions,
        ),
        const SizedBox(height: AppSpacing.md),
        ServioButton.outline(
          label: 'Buka Pesanan Asal',
          icon: PhosphorIconsRegular.arrowSquareOut,
          onPressed: onOpenOrder,
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: highlight ? colors.success : colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySectionBox extends StatelessWidget {
  const _PolicySectionBox({
    required this.title,
    required this.icon,
    required this.toneColor,
    required this.surfaceColor,
    required this.items,
  });

  final String title;
  final IconData icon;
  final Color toneColor;
  final Color surfaceColor;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: toneColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: toneColor),
              const SizedBox(width: AppSpacing.xs),
              Text(
                title,
                style: textTheme.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in items) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                '• $item',
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
