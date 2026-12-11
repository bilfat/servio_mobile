import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';
import 'discovery_two_column_grid.dart';

/// Displays numbered 2x2 SOP Pengerjaan steps, scope lists, and optional Warranty card (`CUST-05`).
class ServiceSopWarrantyCard extends StatefulWidget {
  const ServiceSopWarrantyCard({
    super.key,
    required this.service,
    this.showWarrantyCard = true,
    this.showDescription = false,
  });

  final ServiceItemModel service;
  final bool showWarrantyCard;
  final bool showDescription;

  @override
  State<ServiceSopWarrantyCard> createState() => _ServiceSopWarrantyCardState();
}

class _ServiceSopWarrantyCardState extends State<ServiceSopWarrantyCard> {
  bool _expandedDescription = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final service = widget.service;
    final hasDescription =
        widget.showDescription && service.description.trim().isNotEmpty;
    final sopSteps = service.sopSteps.isNotEmpty
        ? service.sopSteps
        : const <String>[
            'Inspeksi & cek kondisi awal di lokasi',
            'Penanganan sesuai standar teknis mitra',
            'Uji fungsi & dokumentasi hasil kerja',
          ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasDescription) ...[
                Text(
                  'Deskripsi Layanan',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  service.description,
                  maxLines: _expandedDescription ? null : 3,
                  overflow: _expandedDescription
                      ? TextOverflow.visible
                      : TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                if (service.description.length > 90)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () => setState(
                        () => _expandedDescription = !_expandedDescription,
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        minimumSize: const Size(48, 36),
                      ),
                      child: Text(
                        _expandedDescription
                            ? 'Tampilkan Ringkas'
                            : 'Baca Selengkapnya',
                        style: textTheme.caption.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                const Divider(height: AppSpacing.lg),
              ],
              Row(
                children: [
                  Icon(
                    PhosphorIconsFill.clipboardText,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'SOP Pengerjaan',
                      style: textTheme.h2.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              DiscoveryTwoColumnGrid<({int index, String step})>(
                spacing: AppSpacing.sm,
                entries: [
                  for (var i = 0; i < sopSteps.length; i++)
                    (index: i + 1, step: sopSteps[i]),
                ],
                itemBuilder: (item) => Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: colors.surfaceSubtle,
                    borderRadius: AppRadius.inputAll,
                    border: Border.all(color: colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.sky,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          '${item.index}',
                          style: AppTypography.tabularStyle(
                            textTheme.microLabel.copyWith(
                              color: colors.primaryBright,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.step,
                        style: textTheme.caption.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (service.includedItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _ScopeListBlock(
                  title: 'Termasuk dalam Layanan',
                  items: service.includedItems,
                  icon: PhosphorIconsFill.checkCircle,
                  iconColor: colors.success,
                ),
              ],
              if (service.excludedItems.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _ScopeListBlock(
                  title: 'Biaya Terpisah / Belum Termasuk',
                  items: service.excludedItems,
                  icon: PhosphorIconsRegular.minusCircle,
                  iconColor: colors.warning,
                ),
              ],
              if (service.customerRequirements.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _ScopeListBlock(
                  title: 'Kebutuhan dari Pelanggan',
                  items: service.customerRequirements,
                  icon: PhosphorIconsRegular.info,
                  iconColor: colors.primaryBright,
                ),
              ],
            ],
          ),
        ),
        if (widget.showWarrantyCard && service.hasWarranty) ...[
          const SizedBox(height: AppSpacing.md),
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: ServiceWarrantyDetailContent(service: service),
          ),
        ],
      ],
    );
  }
}

/// Reusable detailed Warranty body shared between inline card & Warranty BottomSheet.
class ServiceWarrantyDetailContent extends StatelessWidget {
  const ServiceWarrantyDetailContent({super.key, required this.service});

  final ServiceItemModel service;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            StatusBadge(
              label: 'GARANSI AKTIF (${service.warrantyDays} HARI)',
              tone: StatusBadgeTone.success,
              icon: PhosphorIconsFill.shieldCheck,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          service.warrantyName,
          style: textTheme.h3.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.sm),
        _WarrantyDetailLine(
          label: 'Cakupan',
          value: service.warrantyCoverage,
        ),
        const SizedBox(height: AppSpacing.xs),
        _WarrantyDetailLine(
          label: 'Pengecualian',
          value: service.warrantyExclusions,
        ),
        const SizedBox(height: AppSpacing.xs),
        _WarrantyDetailLine(
          label: 'Syarat Klaim',
          value: service.warrantyTerms,
        ),
      ],
    );
  }
}

class _ScopeListBlock extends StatelessWidget {
  const _ScopeListBlock({
    required this.title,
    required this.items,
    required this.icon,
    required this.iconColor,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.bodySecondary.copyWith(
            color: colors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        for (final item in items) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 15, color: iconColor),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    item,
                    style: textTheme.caption.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _WarrantyDetailLine extends StatelessWidget {
  const _WarrantyDetailLine({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return RichText(
      text: TextSpan(
        style: textTheme.caption.copyWith(color: colors.textSecondary),
        children: [
          TextSpan(
            text: '$label: ',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: colors.textPrimary,
            ),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
