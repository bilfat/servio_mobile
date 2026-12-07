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
import '../models/account_feature_models.dart';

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
  void initState() {
    super.initState();
    if (_controller.isFavoritesRemoteEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _controller.loadFavorites();
        }
      });
    }
  }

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
          final items = _controller.favorites;
          final isLoading = _controller.isLoadingFavorites;
          final errorMessage = _controller.favoritesError;
          final hasBanner = isLoading || errorMessage != null;

          if (items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => _controller.loadFavorites(),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.xxl,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - AppSpacing.xxl,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (hasBanner) ...[
                            _FavoritesStatusBanner(
                              isLoading: isLoading,
                              errorMessage: errorMessage,
                              onRetry: () => _controller.loadFavorites(),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                          ],
                          EmptyStateView(
                            title: 'Belum Ada Favorit',
                            message:
                                'Tandai layanan atau produk favorit saat menjelajahi katalog.',
                            icon: PhosphorIconsRegular.heart,
                            actionLabel: 'Jelajahi Katalog',
                            onAction: () => Navigator.of(
                              context,
                            ).pushNamed(RouteNames.services),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _controller.loadFavorites(),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              itemCount: items.length + (hasBanner ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                if (hasBanner && index == 0) {
                  return _FavoritesStatusBanner(
                    isLoading: isLoading,
                    errorMessage: errorMessage,
                    onRetry: () => _controller.loadFavorites(),
                  );
                }

                final itemIndex = hasBanner ? index - 1 : index;
                final item = items[itemIndex];
                return _FavoriteItemCard(
                  item: item,
                  onTap: () => _openFavoriteDetail(context, item),
                  onQuickActionTap: () => _openFavoriteAction(context, item),
                  onRemoveTap: () async {
                    final removedOk = await _controller.removeFavoriteRemote(
                      item.id,
                    );
                    if (!context.mounted) return;
                    FloatingToast.show(
                      context,
                      message: removedOk
                          ? '"${item.title}" dihapus dari daftar favorit.'
                          : (_controller.favoritesError ??
                                'Gagal menghapus item dari favorit.'),
                      type: removedOk ? ToastType.info : ToastType.error,
                    );
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _openFavoriteDetail(BuildContext context, FavoriteItemModel item) {
    final type = item.targetType.toUpperCase();
    final route = switch (type) {
      'PRODUCT' => RouteNames.productDetail(item.targetId),
      'PROVIDER' => RouteNames.providerStorefront(item.targetId),
      'MERCHANT' => RouteNames.merchantStorefront(item.targetId),
      _ => item.isService
          ? RouteNames.serviceDetail(item.targetId)
          : RouteNames.productDetail(item.targetId),
    };
    Navigator.of(context).pushNamed(route);
  }

  void _openFavoriteAction(BuildContext context, FavoriteItemModel item) {
    final type = item.targetType.toUpperCase();
    final route = switch (type) {
      'PRODUCT' => RouteNames.productDetail(item.targetId),
      'PROVIDER' => RouteNames.providerStorefront(item.targetId),
      'MERCHANT' => RouteNames.merchantStorefront(item.targetId),
      _ => item.isService
          ? RouteNames.bookingsNewWith(serviceId: item.targetId)
          : RouteNames.productDetail(item.targetId),
    };
    Navigator.of(context).pushNamed(route);
  }
}

class _FavoritesStatusBanner extends StatelessWidget {
  const _FavoritesStatusBanner({
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isLoading)
          ClipRRect(
            borderRadius: AppRadius.pillAll,
            child: LinearProgressIndicator(
              minHeight: 3,
              color: colors.primaryBright,
              backgroundColor: colors.surfaceSoft,
            ),
          ),
        if (isLoading && errorMessage != null)
          const SizedBox(height: AppSpacing.sm),
        if (errorMessage != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.warningSubtle,
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: colors.warning.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  PhosphorIconsFill.warningCircle,
                  size: 18,
                  color: colors.warning,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    errorMessage!,
                    style: textTheme.caption.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: onRetry,
                  child: Text(
                    'Coba Lagi',
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _FavoriteItemCard extends StatelessWidget {
  const _FavoriteItemCard({
    required this.item,
    required this.onTap,
    required this.onQuickActionTap,
    required this.onRemoveTap,
  });

  final FavoriteItemModel item;
  final VoidCallback onTap;
  final VoidCallback onQuickActionTap;
  final VoidCallback onRemoveTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final ratingText = item.rating > 0 ? ' · ★ ${item.rating}' : '';
    final lastBookedText = item.lastBookedDate != null
        ? ' · Terakhir ${item.lastBookedDate}'
        : '';

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: InkWell(
        borderRadius: AppRadius.cardAll,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                ),
                IconButton(
                  onPressed: onRemoveTap,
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
              '${item.partnerName}$ratingText$lastBookedText',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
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
              onPressed: onQuickActionTap,
            ),
          ],
        ),
      ),
    );
  }
}
