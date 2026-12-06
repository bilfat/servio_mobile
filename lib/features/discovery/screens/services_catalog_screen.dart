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
import '../../../data/mock/mock_categories_domains.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/scrollable_empty_state.dart';
import '../../../shared/widgets/servio_text_field.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../models/discovery_filter_models.dart';
import '../models/service_model.dart';
import '../widgets/catalog_summary_strip.dart';
import '../widgets/discovery_domain_filter_strip.dart';
import '../widgets/discovery_filter_pill.dart';
import '../widgets/service_card.dart';
import '../widgets/service_filter_sheet.dart';

/// Focused Services Catalog screen with search, multi-filter sheet, and distance sorting (`CUST-04`).
class ServicesCatalogScreen extends StatefulWidget {
  const ServicesCatalogScreen({
    super.key,
    this.session,
    this.locationController,
    this.initialCriteria = ServiceFilterCriteria.empty,
    this.embeddedInShell = false,
  });

  final AppSessionController? session;
  final LocationController? locationController;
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
  String? _selectedDomainId;
  String _query = '';

  AppSessionController get _session =>
      widget.session ?? (_ownedSession ??= AppSessionController());

  LocationController get _location =>
      widget.locationController ??
      (_ownedLocationController ??= LocationController());

  @override
  void initState() {
    super.initState();
    _criteria = widget.initialCriteria;
  }

  @override
  void dispose() {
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

  List<ServiceItemModel> get _filteredServices {
    final base = ServicesCatalogEngine.filterServices(
      query: _query,
      criteria: _criteria,
      distanceTo: _distanceTo,
    );
    if (_selectedDomainId == null) return base;
    return base
        .where((s) => s.domainId == _selectedDomainId)
        .toList(growable: false);
  }

  Future<void> _openFilterSheet() async {
    final next = await ServiceFilterSheet.show(
      context,
      initialCriteria: _criteria,
    );
    if (next != null && mounted) {
      setState(() => _criteria = next);
    }
  }

  void _resetAll() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedDomainId = null;
      _criteria = ServiceFilterCriteria.empty;
    });
  }

  List<_ActiveFilterBadge> get _activeBadges {
    final items = <_ActiveFilterBadge>[];
    if (_selectedDomainId != null) {
      final dom = MockCategoriesDomains.findDomainById(_selectedDomainId!);
      if (dom != null) {
        items.add(
          _ActiveFilterBadge(
            label: dom.shortLabel,
            onRemove: () => setState(() => _selectedDomainId = null),
          ),
        );
      }
    }
    if (_criteria.sortBy != ServiceSortOption.relevant) {
      items.add(
        _ActiveFilterBadge(
          label: _criteria.sortBy.label,
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(
              sortBy: ServiceSortOption.relevant,
            ),
          ),
        ),
      );
    }
    for (final catId in _criteria.categoryIds) {
      final cat = MockCategoriesDomains.findById(catId);
      if (cat != null) {
        items.add(
          _ActiveFilterBadge(
            label: cat.name,
            onRemove: () => setState(
              () => _criteria = _criteria.withoutCategory(
                catId,
                cat.subcategories.map((s) => s.id),
              ),
            ),
          ),
        );
      }
    }
    for (final subId in _criteria.subcategoryIds) {
      final sub = MockCategoriesDomains.findSubcategoryById(subId);
      if (sub != null) {
        items.add(
          _ActiveFilterBadge(
            label: sub.name,
            onRemove: () {
              final nextSubs = Set<String>.from(_criteria.subcategoryIds)
                ..remove(subId);
              setState(
                () => _criteria = _criteria.copyWith(subcategoryIds: nextSubs),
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
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(clearExecutionMode: true),
          ),
        ),
      );
    }
    if (_criteria.surveyRequirement != null) {
      items.add(
        _ActiveFilterBadge(
          label: _criteria.surveyRequirement!.badgeLabel,
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(clearSurveyRequirement: true),
          ),
        ),
      );
    }
    if (_criteria.maxPrice < ServiceFilterCriteria.defaultMaxPrice) {
      items.add(
        _ActiveFilterBadge(
          label: 'Maks ${CurrencyFormatter.formatIdr(_criteria.maxPrice)}',
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(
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
          onRemove: () => setState(
            () => _criteria = _criteria.copyWith(minRating: 0.0),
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
      animation: _location,
      builder: (context, _) {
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
                  ServioTextField(
                    controller: _searchController,
                    hint: 'Cari jasa servis AC, listrik, pipa...',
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
                          key: const ValueKey('services_filter_button'),
                          label: 'Filter',
                          icon: PhosphorIconsRegular.slidersHorizontal,
                          domainId: 'repair',
                          trailingBadge: _criteria.activeFilterCount > 0
                              ? '${_criteria.activeFilterCount}'
                              : null,
                          selected: _criteria.hasActiveFilters,
                          onTap: _openFilterSheet,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        DiscoveryFilterPill(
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
                  const SizedBox(height: AppSpacing.xs),
                  DiscoveryDomainFilterStrip(
                    keyPrefix: 'services_domain',
                    selectedDomainId: _selectedDomainId,
                    onDomainSelected: (domainId) =>
                        setState(() => _selectedDomainId = domainId),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final sortOpt in ServiceSortOption.values) ...[
                          DiscoveryFilterPill(
                            key: ValueKey('services_sort_${sortOpt.name}'),
                            label: sortOpt.label,
                            selected: _criteria.sortBy == sortOpt,
                            onTap: () => setState(
                              () => _criteria = _criteria.copyWith(
                                sortBy: sortOpt,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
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
              child: services.isEmpty
                  ? ScrollableEmptyState(
                      padding: EdgeInsets.only(
                        bottom: widget.embeddedInShell
                            ? AppSpacing.bottomNavClearance(context)
                            : 0,
                      ),
                      title: 'Layanan Tidak Ditemukan',
                      message:
                          'Tidak ada jasa yang sesuai dengan pencarian atau filter aktif Anda.',
                      icon: PhosphorIconsRegular.magnifyingGlass,
                      actionLabel: 'Reset Filter',
                      onAction: _resetAll,
                    )
                  : ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.sm,
                        AppSpacing.lg,
                        widget.embeddedInShell
                            ? AppSpacing.bottomNavClearance(context)
                            : AppSpacing.xxl,
                      ),
                      itemCount: services.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Text(
                            'Menampilkan ${services.length} layanan terdekat',
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          );
                        }
                        final service = services[index - 1];
                        return ServiceCard(
                          service: service,
                          distanceKm: _distanceTo(service),
                          onTap: () => Navigator.of(context).pushNamed(
                            RouteNames.serviceDetail(service.id),
                          ),
                          onProviderTap: () =>
                              Navigator.of(context).pushNamed(
                            RouteNames.providerStorefront(service.providerId),
                          ),
                        );
                      },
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
