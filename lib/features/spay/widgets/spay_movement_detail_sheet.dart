import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/spay_models.dart';

/// Filterable & searchable Tab 2 ledger movement list (`CUST-21`).
class SPayMovementTabView extends StatefulWidget {
  const SPayMovementTabView({super.key, required this.movements});

  final List<SPayMovementItem> movements;

  @override
  State<SPayMovementTabView> createState() => _SPayMovementTabViewState();
}

class _SPayMovementTabViewState extends State<SPayMovementTabView> {
  final TextEditingController _searchController = TextEditingController();
  String _directionFilter = 'ALL'; // 'ALL' | 'IN' | 'OUT'

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SPayMovementItem> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    return widget.movements.where((item) {
      if (_directionFilter == 'IN' && !item.type.isCredit) return false;
      if (_directionFilter == 'OUT' && item.type.isCredit) return false;
      if (query.isNotEmpty) {
        return item.title.toLowerCase().contains(query) ||
            item.referenceCode.toLowerCase().contains(query);
      }
      return true;
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final filtered = _filtered;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _DirectionPill(
              label: 'Semua',
              selected: _directionFilter == 'ALL',
              onTap: () => setState(() => _directionFilter = 'ALL'),
            ),
            _DirectionPill(
              label: 'Dana Masuk',
              selected: _directionFilter == 'IN',
              onTap: () => setState(() => _directionFilter = 'IN'),
            ),
            _DirectionPill(
              label: 'Dana Keluar',
              selected: _directionFilter == 'OUT',
              onTap: () => setState(() => _directionFilter = 'OUT'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioTextField(
          key: const Key('spay_movement_search_field'),
          controller: _searchController,
          label: 'Cari Mutasi S-Pay',
          hint: 'Cari judul, referensi, atau nomor order...',
          prefixIcon: PhosphorIconsRegular.magnifyingGlass,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.md),
        if (filtered.isEmpty)
          const EmptyStateView(
            title: 'Tidak Ada Mutasi Ditemukan',
            message: 'Tidak ada mutasi yang cocok dengan filter atau pencarian.',
            icon: PhosphorIconsRegular.listBullets,
          )
        else
          for (final item in filtered) ...[
            InkWell(
              onTap: () => SPayMovementDetailSheet.show(context, item: item),
              borderRadius: AppRadius.cardAll,
              child: GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      item.type.isCredit
                          ? PhosphorIconsFill.arrowCircleDownLeft
                          : PhosphorIconsFill.arrowCircleUpRight,
                      size: 24,
                      color: item.type.isCredit ? colors.success : colors.error,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: textTheme.bodyPrimary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            '${item.referenceCode} · ${item.createdAtLabel}',
                            style: textTheme.caption.copyWith(
                              color: colors.textMuted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Saldo akhir: ${CurrencyFormatter.formatIdr(item.balanceAfter)}',
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          item.type.isCredit
                              ? '+${CurrencyFormatter.formatIdr(item.amount)}'
                              : '-${CurrencyFormatter.formatIdr(item.amount)}',
                          style: AppTypography.tabularStyle(
                            textTheme.bodyPrimary.copyWith(
                              color: item.type.isCredit
                                  ? colors.success
                                  : colors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Rincian →',
                          style: textTheme.microLabel.copyWith(
                            color: colors.primaryBright,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
      ],
    );
  }
}

class _DirectionPill extends StatelessWidget {
  const _DirectionPill({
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

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surfaceSoft,
          borderRadius: AppRadius.pillAll,
          border: Border.all(color: selected ? colors.primary : colors.border),
        ),
        child: Text(
          label,
          style: textTheme.caption.copyWith(
            color: selected ? ServioColorTokens.onPrimary : colors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Receipt detail modal for a single S-Pay ledger movement (`Bukti Mutasi S-Pay`).
class SPayMovementDetailSheet extends StatelessWidget {
  const SPayMovementDetailSheet({super.key, required this.item});

  final SPayMovementItem item;

  static Future<void> show(
    BuildContext context, {
    required SPayMovementItem item,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Bukti Mutasi S-Pay',
      subtitle: item.referenceCode,
      child: SPayMovementDetailSheet(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Text(
            item.type.isCredit
                ? '+${CurrencyFormatter.formatIdr(item.amount)}'
                : '-${CurrencyFormatter.formatIdr(item.amount)}',
            style: AppTypography.tabularStyle(
              textTheme.displayHero.copyWith(
                color: item.type.isCredit ? colors.success : colors.error,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        const Center(
          child: StatusBadge(
            label: 'Berhasil',
            icon: PhosphorIconsFill.checkCircle,
            tone: StatusBadgeTone.success,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DetailRow(label: 'Nomor Referensi', value: item.referenceCode),
              const SizedBox(height: AppSpacing.xs),
              _DetailRow(label: 'Jenis Transaksi', value: item.type.labelId),
              const SizedBox(height: AppSpacing.xs),
              _DetailRow(label: 'Waktu Transaksi', value: item.createdAtLabel),
              const SizedBox(height: AppSpacing.xs),
              _DetailRow(
                label: 'Saldo Akhir',
                value: CurrencyFormatter.formatIdr(item.balanceAfter),
              ),
              Divider(height: AppSpacing.lg, color: colors.border),
              Text(
                'Keterangan',
                style: textTheme.caption.copyWith(color: colors.textMuted),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                item.title,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.outline(
          label: 'Tutup',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: textTheme.caption.copyWith(color: colors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
