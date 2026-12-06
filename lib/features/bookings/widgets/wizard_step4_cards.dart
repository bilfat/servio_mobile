import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';

/// Order summary recap card for Booking Step 4 (`CUST-11`).
class WizardOrderRecapCard extends StatelessWidget {
  const WizardOrderRecapCard({
    super.key,
    required this.serviceTitle,
    required this.providerName,
    required this.brand,
    required this.address,
    required this.schedule,
  });

  final String serviceTitle;
  final String providerName;
  final String brand;
  final String address;
  final String schedule;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ringkasan Pesanan',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _RecapRow(label: 'Layanan', value: serviceTitle),
          _RecapRow(label: 'Mitra', value: providerName),
          _RecapRow(label: 'Unit / Merek', value: brand),
          _RecapRow(label: 'Lokasi', value: address),
          _RecapRow(label: 'Jadwal', value: schedule),
        ],
      ),
    );
  }
}

/// Cost breakdown card (diagnosis fee + platform fee + total) for Booking Step 4.
class WizardCostBreakdownCard extends StatelessWidget {
  const WizardCostBreakdownCard({
    super.key,
    required this.diagnosisFee,
    required this.platformFee,
    required this.totalFee,
  });

  final int diagnosisFee;
  final int platformFee;
  final int totalFee;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Rincian Biaya Awal',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          _PriceRow(label: 'Biaya Survei / Diagnosa', amount: diagnosisFee),
          const SizedBox(height: AppSpacing.xs),
          _PriceRow(label: 'Biaya Platform Servio', amount: platformFee),
          Divider(height: AppSpacing.lg, color: colors.border),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Dibayar Sekarang',
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                CurrencyFormatter.formatIdr(totalFee),
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecapRow extends StatelessWidget {
  const _RecapRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodySecondary.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({required this.label, required this.amount});

  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        ),
        Text(
          CurrencyFormatter.formatIdr(amount),
          style: AppTypography.tabularStyle(
            textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
