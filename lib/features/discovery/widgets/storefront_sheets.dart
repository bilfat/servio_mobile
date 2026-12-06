import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Opens the standardized frontend-only Share Storefront sheet (`CUST-08`).
Future<void> showStorefrontShareSheet(
  BuildContext context, {
  required String storeName,
  required String shareUrl,
}) {
  final colors = context.servioColors;
  final textTheme = context.servioText;

  return ServioBottomSheet.show<void>(
    context,
    title: 'Bagikan Toko',
    subtitle: storeName,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Text(
            shareUrl,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Salin Tautan Toko',
          icon: PhosphorIconsRegular.copy,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: shareUrl));
            Navigator.of(context).pop();
            FloatingToast.show(
              context,
              message: 'Tautan $storeName disalin',
              type: ToastType.success,
            );
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Kirim via WhatsApp (Simulasi)',
          icon: PhosphorIconsRegular.whatsappLogo,
          onPressed: () {
            Navigator.of(context).pop();
            FloatingToast.show(
              context,
              message: 'Simulasi bagikan $storeName ke WhatsApp berhasil',
            );
          },
        ),
      ],
    ),
  );
}

/// Opens the standardized frontend-only Contact Storefront sheet (`CUST-08`).
Future<void> showStorefrontContactSheet(
  BuildContext context, {
  required String storeName,
  required String phoneDisplay,
  required String operatingHours,
  required VoidCallback onStartChat,
}) {
  final colors = context.servioColors;
  final textTheme = context.servioText;

  return ServioBottomSheet.show<void>(
    context,
    title: 'Hubungi Toko',
    subtitle: storeName,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSubtle,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusBadge(
                label: 'Jam Operasional: $operatingHours',
                tone: StatusBadgeTone.info,
                compact: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                phoneDisplay,
                style: AppTypography.tabularStyle(
                  textTheme.h3.copyWith(color: colors.textPrimary),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Saluran kontak resmi terverifikasi Servio',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Chat di Aplikasi Servio',
          icon: PhosphorIconsRegular.chatCircleDots,
          useBrandGradient: true,
          onPressed: () {
            Navigator.of(context).pop();
            onStartChat();
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Salin Nomor Kontak',
          icon: PhosphorIconsRegular.phone,
          onPressed: () {
            Clipboard.setData(ClipboardData(text: phoneDisplay));
            Navigator.of(context).pop();
            FloatingToast.show(
              context,
              message: 'Nomor $phoneDisplay disalin',
              type: ToastType.success,
            );
          },
        ),
      ],
    ),
  );
}

/// Shared 3-item trust/guarantee footer strip for Provider & Merchant storefronts.
class StorefrontTrustRow extends StatelessWidget {
  const StorefrontTrustRow({super.key, required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        children: [
          for (final item in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  PhosphorIconsFill.shieldCheck,
                  size: 16,
                  color: colors.success,
                ),
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    item,
                    softWrap: true,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
