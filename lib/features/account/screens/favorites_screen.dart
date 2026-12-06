import 'package:flutter/material.dart';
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
import '../../../shared/widgets/status_badge.dart';
import '../controllers/account_hub_controller.dart';

/// Saved favorite services & products with instant rebook (`/favorites`, `CUST-27`).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key, this.controller});

  final AccountHubController? controller;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  AccountHubController? _ownedController;

  AccountHubController get _controller =>
      widget.controller ?? (_ownedController ??= AccountHubController());

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FocusedPageScaffold(
      title: 'Favorit Saya',
      subtitle: 'Layanan dan sparepart pilihan untuk pesan ulang cepat',
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final colors = context.servioColors;
          final textTheme = context.servioText;
          final items = _controller.favorites;

          if (items.isEmpty) {
            return Center(
              child: EmptyStateView(
                title: 'Belum Ada Favorit',
                message:
                    'Tandai layanan atau produk favorit saat menjelajahi katalog.',
                icon: PhosphorIconsRegular.heart,
                actionLabel: 'Jelajahi Katalog',
                onAction: () =>
                    Navigator.of(context).pushNamed(RouteNames.services),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.xxl,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
            itemBuilder: (context, index) {
              final item = items[index];
              return GlassContainer(
                tier: GlassTier.solid,
                borderRadius: AppRadius.cardAll,
                padding: AppSpacing.cardPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            _controller.removeFavorite(item.id);
                            FloatingToast.show(
                              context,
                              message:
                                  '"${item.title}" dihapus dari daftar favorit.',
                              type: ToastType.info,
                            );
                          },
                          tooltip: 'Hapus dari favorit',
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          icon: Icon(
                            PhosphorIconsFill.heart,
                            color: colors.secondary,
                          ),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusBadge(
                          label: item.defaultMode == 'HOME_SERVICE'
                              ? 'Home Service'
                              : 'Ke Toko',
                          tone: StatusBadgeTone.info,
                          compact: true,
                        ),
                        if (item.technicianName != null)
                          StatusBadge(
                            label: item.technicianName!,
                            tone: StatusBadgeTone.neutral,
                            compact: true,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${item.partnerName} · ★ ${item.rating}${item.lastBookedDate != null ? ' · Terakhir ${item.lastBookedDate}' : ''}',
                      style: textTheme.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      CurrencyFormatter.formatIdr(item.priceIdr),
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ServioButton.primary(
                      label: 'Pesan Ulang Instan',
                      isExpanded: false,
                      onPressed: () => Navigator.of(context).pushNamed(
                        item.isService
                            ? RouteNames.bookingsNewWith(serviceId: item.targetId)
                            : RouteNames.productDetail(item.targetId),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
