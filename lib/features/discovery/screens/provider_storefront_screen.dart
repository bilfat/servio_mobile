import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/empty_state_view.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/discovery_two_column_grid.dart';
import '../widgets/reviews_distribution_section.dart';
import '../widgets/service_card.dart';
import '../widgets/service_detail_sections.dart';
import '../widgets/storefront_hero_header.dart';

enum _ProviderTab { catalog, reviews }
enum _ProviderSort { featured, priceAsc, priceDesc }

/// Service Provider Storefront screen (`CUST-08`) with Dark Hero, Katalog Jasa, & Reputasi tabs.
class ProviderStorefrontScreen extends StatefulWidget {
  const ProviderStorefrontScreen({
    super.key,
    required this.providerId,
    this.session,
    this.locationController,
    this.catalogController,
  });

  final String providerId;
  final AppSessionController? session;
  final LocationController? locationController;
  final DiscoveryCatalogController? catalogController;

  @override
  State<ProviderStorefrontScreen> createState() =>
      _ProviderStorefrontScreenState();
}

class _ProviderStorefrontScreenState extends State<ProviderStorefrontScreen> {
  final TextEditingController _searchController = TextEditingController();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocation;

  _ProviderTab _activeTab = _ProviderTab.catalog;
  _ProviderSort _sort = _ProviderSort.featured;
  String? _selectedCategoryId;
  bool _activeServicesOnly = true;
  String _query = '';
  int? _selectedRatingFilter;

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ?? (_ownedLocation ??= LocationController());

  @override
  void initState() {
    super.initState();
    final catalog = widget.catalogController;
    if (catalog != null && catalog.useRemoteApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(
          catalog.loadProviderStorefront(
            widget.providerId,
            cityCode: _location.activeLocation.cityCode,
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _ownedSession?.dispose();
    _ownedLocation?.dispose();
    super.dispose();
  }

  List<ServiceItemModel> _filteredServices(String providerId) {
    final q = _query.trim().toLowerCase();
    final source =
        (widget.catalogController?.services ?? const <ServiceItemModel>[])
            .where((s) => s.providerId == providerId);
    final list = source.where((s) {
      if (_activeServicesOnly && !s.isActive) return false;
      if (_selectedCategoryId != null && s.categoryId != _selectedCategoryId) {
        return false;
      }
      if (q.isEmpty) return true;
      return s.title.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q);
    }).toList();

    switch (_sort) {
      case _ProviderSort.featured:
        list.sort((a, b) => b.completedJobs.compareTo(a.completedJobs));
      case _ProviderSort.priceAsc:
        list.sort((a, b) => a.minPrice.compareTo(b.minPrice));
      case _ProviderSort.priceDesc:
        list.sort((a, b) => b.minPrice.compareTo(a.minPrice));
    }
    return list;
  }

  void _handleBookProvider(ProviderStorefrontModel provider) {
    if (!_session.isAuthenticated || _session.isGuest) {
      showGuestBookingGateSheet(
        context,
        subtitle: 'Mitra: ${provider.name}',
      );
      return;
    }
    Navigator.of(context).pushNamed(
      RouteNames.bookingsNewWith(providerId: provider.id),
    );
  }

  void _handleContact(ProviderStorefrontModel provider) {
    showStorefrontContactSheet(
      context,
      storeName: provider.name,
      phoneDisplay: provider.phoneDisplay,
      operatingHours: provider.operatingHours,
      onStartChat: () {
        if (!_session.isAuthenticated || _session.isGuest) {
          showGuestBookingGateSheet(
            context,
            subtitle: 'Masuk untuk chat langsung dengan ${provider.name}',
          );
          return;
        }
        Navigator.of(context).pushNamed(
          RouteNames.chatWith(
            partnerId: provider.id,
            partnerName: provider.name,
            partnerRole: 'provider',
            organizationId: provider.id,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final catalog = widget.catalogController;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        if (catalog != null) catalog,
      ]),
      builder: (context, _) {
        final provider = catalog?.findProviderById(widget.providerId);

        if (provider == null) {
          return FocusedPageScaffold(
            title: 'Profil Mitra',
            body: EmptyStateView(
              title: 'Mitra Tidak Ditemukan',
              message: 'Profil penyedia jasa yang Anda cari tidak tersedia.',
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
          );
        }

        final reviews =
            catalog?.reviewsForBusiness(provider.id) ??
            const <ReviewItemModel>[];
        final summary =
            catalog?.ratingSummaryForBusiness(provider.id) ??
            const RatingDistributionSummary(
              average: 0,
              totalCount: 0,
              starCounts: {5: 0, 4: 0, 3: 0, 2: 0, 1: 0},
            );
        final active = _location.activeLocation;
        final distanceKm = DistanceCalculator.calculateKm(
          active.latitude,
          active.longitude,
          provider.latitude,
          provider.longitude,
        );
        final services = _filteredServices(provider.id);

        return FocusedPageScaffold(
          title: provider.name,
          subtitle: provider.city,
          bottomBar: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: ServioButton.primary(
              label: 'Pesan Jasa dari Mitra Ini',
              useBrandGradient: true,
              onPressed: () => _handleBookProvider(provider),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              StorefrontHeroHeader.provider(
                provider: provider,
                distanceKm: distanceKm,
                onRatingTap: () =>
                    setState(() => _activeTab = _ProviderTab.reviews),
                onShareTap: () => showStorefrontShareSheet(
                  context,
                  storeName: provider.name,
                  shareUrl: 'https://servio.id/providers/${provider.id}',
                ),
                onContactTap: () => _handleContact(provider),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  DiscoveryFilterPill(
                    key: const ValueKey('provider_tab_catalog'),
                    label: 'Katalog Jasa',
                    icon: PhosphorIconsRegular.wrench,
                    trailingBadge: '${services.length}',
                    selected: _activeTab == _ProviderTab.catalog,
                    onTap: () =>
                        setState(() => _activeTab = _ProviderTab.catalog),
                  ),
                  DiscoveryFilterPill(
                    key: const ValueKey('provider_tab_reviews'),
                    label: 'Reputasi & Ulasan',
                    icon: PhosphorIconsFill.star,
                    trailingBadge: '${reviews.length}',
                    selected: _activeTab == _ProviderTab.reviews,
                    onTap: () =>
                        setState(() => _activeTab = _ProviderTab.reviews),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              if (_activeTab == _ProviderTab.catalog) ...[
                ServioTextField(
                  controller: _searchController,
                  hint: 'Cari layanan di ${provider.name}...',
                  prefixIcon: PhosphorIconsRegular.magnifyingGlass,
                  onChanged: (value) => setState(() => _query = value),
                  suffix: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          tooltip: 'Hapus pencarian',
                          icon: Icon(
                            PhosphorIconsRegular.x,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DiscoveryFilterPill(
                        key: const ValueKey('provider_active_only_toggle'),
                        label: 'Hanya Layanan Aktif',
                        selected: _activeServicesOnly,
                        onTap: () => setState(
                          () => _activeServicesOnly = !_activeServicesOnly,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Semua Kategori',
                        selected: _selectedCategoryId == null,
                        onTap: () =>
                            setState(() => _selectedCategoryId = null),
                      ),
                      for (final cat in (catalog?.serviceCategories ?? const [])
                          .where((c) {
                            final ownedCatIds = services
                                .map((s) => s.categoryId)
                                .toSet();
                            return ownedCatIds.contains(c.id) ||
                                provider.domainIds.contains(c.domainId);
                          })) ...[
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          key: ValueKey('provider_cat_${cat.id}'),
                          label: cat.name,
                          selected: _selectedCategoryId == cat.id,
                          onTap: () => setState(
                            () => _selectedCategoryId =
                                _selectedCategoryId == cat.id ? null : cat.id,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      DiscoveryFilterPill(
                        label: 'Unggulan',
                        selected: _sort == _ProviderSort.featured,
                        onTap: () =>
                            setState(() => _sort = _ProviderSort.featured),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Termurah',
                        selected: _sort == _ProviderSort.priceAsc,
                        onTap: () =>
                            setState(() => _sort = _ProviderSort.priceAsc),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      DiscoveryFilterPill(
                        label: 'Termahal',
                        selected: _sort == _ProviderSort.priceDesc,
                        onTap: () =>
                            setState(() => _sort = _ProviderSort.priceDesc),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (services.isEmpty)
                  EmptyStateView(
                    title: 'Layanan Tidak Ditemukan',
                    message: 'Tidak ada jasa yang sesuai dengan pencarian Anda.',
                    actionLabel: 'Reset Pencarian',
                    onAction: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                  )
                else
                  DiscoveryTwoColumnGrid<ServiceItemModel>(
                    entries: services,
                    itemBuilder: (service) => ServiceCard(
                      service: service,
                      distanceKm: DistanceCalculator.calculateKm(
                        active.latitude,
                        active.longitude,
                        service.latitude,
                        service.longitude,
                      ),
                      onTap: () => Navigator.of(context).pushNamed(
                        RouteNames.serviceDetail(service.id),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                const StorefrontTrustRow(
                  items: [
                    'Garansi Layanan Resmi',
                    'Teknisi Terverifikasi',
                    'Escrow Servio',
                  ],
                ),
              ] else
                ReviewsDistributionSection(
                  summary: summary,
                  reviews: reviews,
                  selectedRatingFilter: _selectedRatingFilter,
                  onRatingFilterChanged: (star) =>
                      setState(() => _selectedRatingFilter = star),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
