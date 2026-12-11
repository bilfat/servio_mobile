import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/scrollable_empty_state.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../controllers/discovery_catalog_controller.dart';
import '../models/discovery_filter_models.dart';
import '../models/service_model.dart';
import '../widgets/catalog_summary_strip.dart';
import '../widgets/catalog_search_filter_bar.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/discovery_two_column_grid.dart';
import '../widgets/service_card.dart';
import '../widgets/service_filter_sheet.dart';

/// Focused Services Catalog screen with search, multi-filter sheet, and distance sorting (`CUST-04`).
class ServicesCatalogScreen extends StatefulWidget {
  const ServicesCatalogScreen({
    super.key,
    this.session,
    this.locationController,
    this.catalogController,
    this.initialCriteria = ServiceFilterCriteria.empty,
    this.embeddedInShell = false,
  });

  final AppSessionController? session;
  final LocationController? locationController;
  final DiscoveryCatalogController? catalogController;
  final ServiceFilterCriteria initialCriteria;
  final bool embeddedInShell;

  @override
  State<ServicesCatalogScreen> createState() => _ServicesCatalogScreenState();
}

class _ServicesCatalogScreenState extends State<ServicesCatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  AppSessionController? _ownedSession;
  LocationController? _ownedLocationController;
  late ServiceFilterCriteria _criteria;
  String _query = '';
  Timer? _searchDebounce;
  List<ServiceItemModel>? _remoteFilteredServices;
  int _remoteFilterSeq = 0;

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
    final catalog = widget.catalogController;
    if (catalog != null &&
        catalog.useRemoteApi &&
        !catalog.isLoading &&
        (!catalog.hasLoadedInitial || catalog.services.isEmpty)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final active = _location.activeLocation;
        unawaited(
          catalog.loadInitialCatalog(
            lat: active.latitude,
            lng: active.longitude,
            cityCode: active.cityCode,
          ),
        );
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _ownedSession?.dispose();
    _ownedLocationController?.dispose();
    super.dispose();
  }

  double _distanceTo(ServiceItemModel s) {
    final active = _location.activeLocation;
    return DistanceCalculator.calculateKm(
      active.latitude,
      active.longitude,
      s.latitude,
      s.longitude,
    );
  }

  bool get _hasRemoteQueryOrFilter =>
      _query.trim().isNotEmpty || _criteria.hasActiveFilters;

  List<ServiceItemModel> get _filteredServices {
    final source = (_remoteFilteredServices != null && _hasRemoteQueryOrFilter)
        ? _remoteFilteredServices
        : widget.catalogController?.services;
    return ServicesCatalogEngine.filterServices(
      query: _query,
      criteria: _criteria,
      distanceTo: _distanceTo,
      sourceServices: source,
      categories: widget.catalogController?.categories,
    );
  }

  Future<void> _triggerRemoteServices() async {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final active = _location.activeLocation;
    final sortParam = switch (_criteria.sortBy) {
      ServiceSortOption.relevant => null,
      ServiceSortOption.priceAsc => 'price_asc',
      ServiceSortOption.priceDesc => 'price_desc',
      ServiceSortOption.ratingDesc => 'rating_desc',
    };
    final seq = ++_remoteFilterSeq;
    final hasFilter = _hasRemoteQueryOrFilter;
    final surveyReqParam = switch (_criteria.surveyRequirement) {
      SurveyRequirement.gratis => 'NONE',
      SurveyRequirement.required => 'REQUIRED',
      SurveyRequirement.optional => 'OPTIONAL',
      null => null,
    };
    final items = await catalog.loadServicesFiltered(
      search: _query.trim().isEmpty ? null : _query.trim(),
      categoryIds: _criteria.categoryIds.isEmpty
          ? null
          : _criteria.categoryIds.toList(growable: false),
      subcategoryIds: _criteria.subcategoryIds.isEmpty
          ? null
          : _criteria.subcategoryIds.toList(growable: false),
      surveyRequirement: surveyReqParam,
      maxPrice: _criteria.maxPrice < ServiceFilterCriteria.defaultMaxPrice
          ? _criteria.maxPrice.round()
          : null,
      lat: active.latitude,
      lng: active.longitude,
      cityCode: active.cityCode,
      sort: sortParam,
    );
    if (!mounted || seq != _remoteFilterSeq) return;
    setState(() {
      _remoteFilteredServices = hasFilter ? items : null;
    });
  }

  Future<void> _refreshServicesCatalog() async {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    final active = _location.activeLocation;
    if (!_hasRemoteQueryOrFilter) {
      if (mounted) {
        setState(() => _remoteFilteredServices = null);
      }
      await catalog.loadInitialCatalog(
        lat: active.latitude,
        lng: active.longitude,
        cityCode: active.cityCode,
      );
      return;
    }
    if (catalog.categories.isEmpty) {
      await catalog.loadInitialCatalog(
        lat: active.latitude,
        lng: active.longitude,
        cityCode: active.cityCode,
      );
    }
    await _triggerRemoteServices();
  }

  void _scheduleRemoteSearch() {
    final catalog = widget.catalogController;
    if (catalog == null || !catalog.useRemoteApi) return;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 300),
      () => unawaited(_triggerRemoteServices()),
    );
  }

  Future<void> _openFilterSheet() async {
    final next = await ServiceFilterSheet.show(
      context,
      initialCriteria: _criteria,
      locationController: _location,
      categories: widget.catalogController?.serviceCategories,
    );
    if (next != null && mounted) {
      _updateCriteriaAndRefresh(next);
    }
  }

  void _updateCriteriaAndRefresh(ServiceFilterCriteria next) {
    setState(() {
      _criteria = next;
      if (!_hasRemoteQueryOrFilter) {
        _remoteFilteredServices = null;
      }
    });
    unawaited(_triggerRemoteServices());
  }

  void _resetAll() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _query = '';
      _criteria = ServiceFilterCriteria.empty;
      _remoteFilteredServices = null;
    });
    unawaited(_triggerRemoteServices());
  }

  List<_ActiveFilterBadge> get _activeBadges {
    final items = <_ActiveFilterBadge>[];
    if (_criteria.sortBy != ServiceSortOption.relevant) {
      items.add(
        _ActiveFilterBadge(
          label: _criteria.sortBy.label,
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(sortBy: ServiceSortOption.relevant),
          ),
        ),
      );
    }
    for (final catId in _criteria.categoryIds) {
      final cat = widget.catalogController?.findCategoryById(catId);
      if (cat != null) {
        items.add(
          _ActiveFilterBadge(
            label: cat.name,
            onRemove: () => _updateCriteriaAndRefresh(
              _criteria.withoutCategory(
                catId,
                cat.subcategories.map((s) => s.id),
              ),
            ),
          ),
        );
      }
    }
    for (final subId in _criteria.subcategoryIds) {
      final sub = widget.catalogController?.findSubcategoryById(subId);
      if (sub != null) {
        items.add(
          _ActiveFilterBadge(
            label: sub.name,
            onRemove: () {
              final nextSubs = Set<String>.from(_criteria.subcategoryIds)
                ..remove(subId);
              _updateCriteriaAndRefresh(
                _criteria.copyWith(subcategoryIds: nextSubs),
              );
            },
          ),
        );
      }
    }
    if (_criteria.executionMode != null) {
      items.add(
        _ActiveFilterBadge(
          label: ServiceExecutionModes.labelOf(_criteria.executionMode!),
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(clearExecutionMode: true),
          ),
        ),
      );
    }
    if (_criteria.surveyRequirement != null) {
      items.add(
        _ActiveFilterBadge(
          label: _criteria.surveyRequirement!.badgeLabel,
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(clearSurveyRequirement: true),
          ),
        ),
      );
    }
    if (_criteria.maxPrice < ServiceFilterCriteria.defaultMaxPrice) {
      items.add(
        _ActiveFilterBadge(
          label: 'Maks ${CurrencyFormatter.formatIdr(_criteria.maxPrice)}',
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(
              maxPrice: ServiceFilterCriteria.defaultMaxPrice,
            ),
          ),
        ),
      );
    }
    if (_criteria.minRating > 0) {
      items.add(
        _ActiveFilterBadge(
          label: '${_criteria.minRating.toStringAsFixed(1)}★+',
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(minRating: 0.0),
          ),
        ),
      );
    }
    if (_criteria.withinRadiusOnly) {
      items.add(
        _ActiveFilterBadge(
          label: 'Radius 80 km',
          onRemove: () => _updateCriteriaAndRefresh(
            _criteria.copyWith(withinRadiusOnly: false),
          ),
        ),
      );
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return AnimatedBuilder(
      animation: Listenable.merge([
        _location,
        if (widget.catalogController != null) widget.catalogController!,
      ]),
      builder: (context, _) {
        final catalog = widget.catalogController;
        final services = _filteredServices;
        final activeBadges = _activeBadges;

        final content = Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.embeddedInShell) ...[
                    CatalogSummaryStrip(
                      domainId: 'repair',
                      icon: PhosphorIconsDuotone.wrench,
                      title: 'Layanan Teknisi Terverifikasi',
                      subtitle:
                          '${services.length} layanan · Garansi SOP & Escrow',
                      badgeLabel: 'Jasa',
                      badgeTone: StatusBadgeTone.info,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  CatalogSearchFilterBar(
                    controller: _searchController,
                    hint: 'Cari jasa servis...',
                    activeFilterCount: _criteria.activeFilterCount,
                    filtersActive: _criteria.hasActiveFilters,
                    filterButtonKey: const ValueKey('services_filter_button'),
                    filterSemanticLabel: 'Buka filter layanan',
                    onOpenFilter: _openFilterSheet,
                    onChanged: (value) {
                      setState(() {
                        _query = value;
                        if (!_hasRemoteQueryOrFilter) {
                          _remoteFilteredServices = null;
                        }
                      });
                      _scheduleRemoteSearch();
                    },
                    onClear: () {
                      _searchDebounce?.cancel();
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        if (!_hasRemoteQueryOrFilter) {
                          _remoteFilteredServices = null;
                        }
                      });
                      unawaited(_triggerRemoteServices());
                    },
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        DiscoveryFilterPill(
                          key: const ValueKey('services_location_pill'),
                          label: _location.activeLocation.label,
                          icon: PhosphorIconsRegular.mapPin,
                          selected: false,
                          onTap: () => LocationPickerSheet.show(
                            context,
                            locationController: _location,
                            isCustomer: !_session.isGuest,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
                          label: 'Diagnosa AI',
                          icon: PhosphorIconsFill.sparkle,
                          domainId: 'maintenance',
                          selected: false,
                          onTap: () => Navigator.of(context)
                              .pushNamed(RouteNames.smartDiscovery),
                        ),
                      ],
                    ),
                  ),
                  if (activeBadges.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final badge in activeBadges) ...[
                            DiscoveryFilterPill(
                              label: '${badge.label} ×',
                              selected: true,
                              onTap: badge.onRemove,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                          ],
                          DiscoveryFilterPill(
                            label: 'Reset',
                            selected: false,
                            onTap: _resetAll,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshServicesCatalog,
                child:
                    ((catalog?.isLoading ?? false) ||
                            (catalog?.isLoadingFiltered ?? false)) &&
                        services.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 160),
                          Center(child: CircularProgressIndicator()),
                        ],
                      )
                    : services.isEmpty
                    ? (catalog?.errorMessage != null &&
                              catalog!.services.isEmpty &&
                              !_hasRemoteQueryOrFilter
                          ? ScrollableEmptyState(
                              padding: EdgeInsets.only(
                                bottom: widget.embeddedInShell
                                    ? AppSpacing.bottomNavClearance(context)
                                    : 0,
                              ),
                              title: 'Gagal Memuat Layanan',
                              message: catalog.errorMessage!,
                              icon: PhosphorIconsRegular.warningCircle,
                              actionLabel: 'Muat Ulang',
                              onAction: () =>
                                  unawaited(_refreshServicesCatalog()),
                            )
                          : ScrollableEmptyState(
                              padding: EdgeInsets.only(
                                bottom: widget.embeddedInShell
                                    ? AppSpacing.bottomNavClearance(context)
                                    : 0,
                              ),
                              title: 'Layanan Tidak Ditemukan',
                              message: _hasRemoteQueryOrFilter
                                  ? 'Tidak ada jasa yang sesuai dengan pencarian atau filter aktif Anda.'
                                  : 'Belum ada layanan jasa aktif yang tersedia saat ini.',
                              icon: PhosphorIconsRegular.magnifyingGlass,
                              actionLabel: _hasRemoteQueryOrFilter
                                  ? 'Reset Filter'
                                  : 'Muat Ulang',
                              onAction: _hasRemoteQueryOrFilter
                                  ? _resetAll
                                  : () => unawaited(_refreshServicesCatalog()),
                            ))
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.sm,
                          AppSpacing.lg,
                          widget.embeddedInShell
                              ? AppSpacing.bottomNavClearance(context)
                              : AppSpacing.xxl,
                        ),
                        children: [
                          Text(
                            'Menampilkan ${services.length} layanan terdekat',
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          DiscoveryTwoColumnGrid<ServiceItemModel>(
                            entries: services,
                            itemBuilder: (service) => ServiceCard(
                              key: ValueKey('service_card_${service.id}'),
                              service: service,
                              distanceKm: _distanceTo(service),
                              onTap: () => Navigator.of(context).pushNamed(
                                RouteNames.serviceDetail(service.id),
                              ),
                              onProviderTap: () =>
                                  Navigator.of(context).pushNamed(
                                RouteNames.providerStorefront(
                                  service.providerId,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        );

        if (widget.embeddedInShell) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: content,
          );
        }

        return FocusedPageScaffold(
          title: 'Katalog Jasa',
          subtitle:
              '${_location.activeLocation.label} · ${services.length} layanan',
          actions: [
            IconButton(
              onPressed: () =>
                  Navigator.of(context).pushNamed(RouteNames.smartDiscovery),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              tooltip: 'Diagnosa AI',
              icon: Icon(
                PhosphorIconsFill.sparkle,
                size: 20,
                color: colors.primaryBright,
              ),
            ),
          ],
          body: content,
        );
      },
    );
  }
}

class _ActiveFilterBadge {
  const _ActiveFilterBadge({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;
}
