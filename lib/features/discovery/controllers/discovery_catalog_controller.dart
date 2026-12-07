import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../data/mock/mock_products.dart';
import '../../../data/mock/mock_providers_merchants.dart';
import '../../../data/mock/mock_services.dart';
import '../models/category_domain_model.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import '../services/discovery_api_service.dart';
import '../services/discovery_json_mappers.dart';

/// Shared state controller for Discovery catalogs, storefronts, reviews, and delivery checks.
///
/// Serves seeded mock data synchronously when [useRemoteApi] is `false`, and falls
/// back gracefully to cached/mock data if live microservices fail offline.
class DiscoveryCatalogController extends ChangeNotifier {
  DiscoveryCatalogController({
    DiscoveryApiService? apiService,
    this.useRemoteApi = false,
  }) : _apiService = apiService;

  final DiscoveryApiService? _apiService;
  final bool useRemoteApi;

  DiscoveryApiService? _ownedService;
  DiscoveryApiService get _service =>
      _apiService ?? (_ownedService ??= DiscoveryApiService());

  bool _isLoading = false;
  bool _isLoadingDetail = false;
  int _activeFilteredLoads = 0;
  bool _hasLoadedInitial = false;
  bool _disposed = false;
  String? _errorMessage;

  int _catalogReqId = 0;
  int _servicesReqId = 0;
  int _productsReqId = 0;
  int _detailReqId = 0;

  List<ServiceCategoryModel> _categories = MockCategoriesDomains.allCategories;
  List<ServiceItemModel> _services = MockServices.all;
  List<ProductItemModel> _products = MockProducts.all;
  List<ProviderStorefrontModel> _providers = MockProvidersMerchants.providers;
  List<MerchantStorefrontModel> _merchants = MockProvidersMerchants.merchants;

  final Map<String, ServiceItemModel> _serviceDetailsById = {};
  final Map<String, ProductItemModel> _productDetailsById = {};
  final Map<String, ServiceItemModel> _filteredServicesById = {};
  final Map<String, ProductItemModel> _filteredProductsById = {};
  final Map<String, List<ReviewItemModel>> _serviceReviews = {};
  final Map<String, List<ReviewItemModel>> _productReviews = {};
  final Map<String, List<ReviewItemModel>> _businessReviews = {};
  final Map<String, RatingDistributionSummary> _serviceRatings = {};
  final Map<String, RatingDistributionSummary> _productRatings = {};
  final Map<String, RatingDistributionSummary> _businessRatings = {};
  final Map<String, List<ProductItemModel>> _relatedProductsByService = {};
  final Map<String, List<ServiceItemModel>> _relatedServicesByProduct = {};
  final Map<String, DeliveryCheckResult> _deliveryChecksByMerchant = {};

  bool get isLoading => _isLoading;
  bool get isLoadingFiltered => _activeFilteredLoads > 0;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get hasLoadedInitial => _hasLoadedInitial;
  String? get errorMessage => _errorMessage;

  List<BigDomainModel> get bigDomains => MockCategoriesDomains.bigDomains;
  List<ServiceCategoryModel> get categories => _categories;
  List<ServiceCategoryModel> get serviceCategories =>
      _categories.where((c) => c.masterCode == 'JASA').toList(growable: false);
  List<ServiceCategoryModel> get productCategories =>
      _categories.where((c) => c.masterCode == 'PRODUK').toList(growable: false);
  List<ServiceItemModel> get services => _services;
  List<ProductItemModel> get products => _products;
  List<ProviderStorefrontModel> get providers => _providers;
  List<MerchantStorefrontModel> get merchants => _merchants;

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _ownedService?.close();
    super.dispose();
  }

  /// Loads categories (`:8002`), services (`:8004`), and products (`:8003`).
  Future<void> loadInitialCatalog({
    double? lat,
    double? lng,
    String? cityCode,
  }) async {
    if (_disposed) return;
    if (!useRemoteApi) {
      _errorMessage = null;
      return;
    }

    final reqId = ++_catalogReqId;
    _isLoading = true;
    _errorMessage = null;
    _safeNotify();

    String? firstError;
    List<ServiceCategoryModel>? nextCategories;
    List<ServiceItemModel>? nextServices;
    List<ProductItemModel>? nextProducts;

    await Future.wait([
      _service.fetchCategoryTree().then((value) {
        nextCategories = value;
      }).catchError((Object err) {
        firstError ??= _extractErrorMessage(err);
      }),
      _service
          .fetchServices(lat: lat, lng: lng, cityCode: cityCode)
          .then((value) {
        nextServices = value;
      }).catchError((Object err) {
        firstError ??= _extractErrorMessage(err);
      }),
      _service.fetchProducts().then((value) {
        nextProducts = value;
      }).catchError((Object err) {
        firstError ??= _extractErrorMessage(err);
      }),
    ]);

    if (_disposed || reqId != _catalogReqId) return;

    if (nextCategories != null && nextCategories!.isNotEmpty) {
      _categories = nextCategories!;
    }
    if (nextServices != null) {
      _services = nextServices!.isNotEmpty ? nextServices! : _services;
      _syncProvidersFromServices(nextServices!);
    }
    if (nextProducts != null) {
      _products = nextProducts!.isNotEmpty ? nextProducts! : _products;
      _syncMerchantsFromProducts(nextProducts!);
    }

    _errorMessage = (nextCategories == null && nextServices == null && nextProducts == null)
        ? (firstError ?? 'Gagal memuat katalog dari server.')
        : firstError;
    _hasLoadedInitial = true;
    _isLoading = false;
    _safeNotify();
  }

  /// Alias for pull-to-refresh catalog reload.
  Future<void> refreshCatalog({
    double? lat,
    double? lng,
    String? cityCode,
  }) => loadInitialCatalog(lat: lat, lng: lng, cityCode: cityCode);

  /// Queries `:8004 /services` with race-safe sequence guard without mutating global [_services].
  Future<List<ServiceItemModel>> loadServicesFiltered({
    String? search,
    List<String>? categoryIds,
    List<String>? subcategoryIds,
    String? priceModel,
    int? minPrice,
    int? maxPrice,
    double? lat,
    double? lng,
    String? cityCode,
    String? sort,
    int limit = 40,
  }) async {
    if (!useRemoteApi) {
      final q = search?.trim().toLowerCase() ?? '';
      return _services.where((s) {
        if (q.isNotEmpty && !s.title.toLowerCase().contains(q) && !s.providerName.toLowerCase().contains(q)) {
          return false;
        }
        if (categoryIds != null && categoryIds.isNotEmpty && !categoryIds.contains(s.categoryId)) {
          return false;
        }
        if (subcategoryIds != null && subcategoryIds.isNotEmpty && !subcategoryIds.contains(s.subcategoryId)) {
          return false;
        }
        return true;
      }).toList(growable: false);
    }

    if (_disposed) return const [];
    final reqId = ++_servicesReqId;
    _activeFilteredLoads++;
    _errorMessage = null;
    _safeNotify();

    try {
      final items = await _service.fetchServices(
        search: search, categoryIds: categoryIds, subcategoryIds: subcategoryIds,
        priceModel: priceModel, minPrice: minPrice, maxPrice: maxPrice,
        lat: lat, lng: lng, cityCode: cityCode, sort: sort, limit: limit,
      );
      if (_disposed || reqId != _servicesReqId) return const [];
      for (final item in items) {
        _filteredServicesById[item.id] = item;
      }
      _syncProvidersFromServices(items);
      return items;
    } catch (err) {
      if (!_disposed && reqId == _servicesReqId) {
        _errorMessage = _extractErrorMessage(err);
      }
      return _services;
    } finally {
      _activeFilteredLoads = (_activeFilteredLoads - 1).clamp(0, 999);
      if (!_disposed) _safeNotify();
    }
  }

  /// Queries `:8003 /products` with race-safe sequence guard without mutating global [_products].
  Future<List<ProductItemModel>> loadProductsFiltered({
    String? search,
    List<String>? categoryIds,
    List<String>? subcategoryIds,
    List<String>? brands,
    int? priceMin,
    int? priceMax,
    String? merchantId,
    String? availability,
    String? sort,
    int limit = 40,
  }) async {
    if (!useRemoteApi) {
      final q = search?.trim().toLowerCase() ?? '';
      return _products.where((p) {
        if (merchantId != null && merchantId.isNotEmpty && p.merchantId != merchantId) return false;
        if (q.isNotEmpty && !p.title.toLowerCase().contains(q) && !p.brandName.toLowerCase().contains(q)) return false;
        if (categoryIds != null && categoryIds.isNotEmpty && !categoryIds.contains(p.categoryId)) return false;
        if (brands != null && brands.isNotEmpty && !brands.contains(p.brandName)) return false;
        return true;
      }).toList(growable: false);
    }

    if (_disposed) return const [];
    final reqId = ++_productsReqId;
    _activeFilteredLoads++;
    _errorMessage = null;
    _safeNotify();

    try {
      final items = await _service.fetchProducts(
        search: search, categoryIds: categoryIds, subcategoryIds: subcategoryIds,
        brands: brands, priceMin: priceMin, priceMax: priceMax,
        merchantId: merchantId, availability: availability, sort: sort, limit: limit,
      );
      if (_disposed || reqId != _productsReqId) return const [];
      for (final item in items) {
        _filteredProductsById[item.id] = item;
      }
      _syncMerchantsFromProducts(items);
      return items;
    } catch (err) {
      if (!_disposed && reqId == _productsReqId) {
        _errorMessage = _extractErrorMessage(err);
      }
      return _products;
    } finally {
      _activeFilteredLoads = (_activeFilteredLoads - 1).clamp(0, 999);
      if (!_disposed) _safeNotify();
    }
  }

  /// Loads full service detail, reviews, and provider reputation into controller cache.
  Future<ServiceItemModel?> loadServiceDetail(
    String id, {
    double? lat,
    double? lng,
    String? cityCode,
  }) => _runDetailLoad<ServiceDetailResult, ServiceItemModel>(
    fetch: () => _service.fetchServiceDetail(id, lat: lat, lng: lng, cityCode: cityCode),
    apply: (result) {
      _serviceDetailsById[id] = result.service;
      _serviceReviews[id] = result.reviews;
      _serviceRatings[id] = result.ratingSummary;
      if (result.providerReputation != null && result.service.providerId.isNotEmpty) {
        _businessRatings[result.service.providerId] = result.providerReputation!;
      }
      _services = _upsertById(_services, result.service, (s) => s.id);
      return result.service;
    },
    fallback: () => findServiceById(id),
  );

  /// Loads full product detail, variants, reviews, and merchant reputation into cache.
  Future<ProductItemModel?> loadProductDetail(String id) =>
      _runDetailLoad<ProductDetailResult, ProductItemModel>(
        fetch: () => _service.fetchProductDetail(id),
        apply: (result) {
          _productDetailsById[id] = result.product;
          _productReviews[id] = result.reviews;
          _productRatings[id] = result.ratingSummary;
          if (result.merchantReputation != null && result.product.merchantId.isNotEmpty) {
            _businessRatings[result.product.merchantId] = result.merchantReputation!;
          }
          _products = _upsertById(_products, result.product, (p) => p.id);
          return result.product;
        },
        fallback: () => findProductById(id),
      );

  /// Loads provider storefront profile, offerings, and `:8008` reputation/reviews.
  Future<ProviderStorefrontModel?> loadProviderStorefront(String id, {String? cityCode}) =>
      _runDetailLoad<ProviderStorefrontResult, ProviderStorefrontModel>(
        fetch: () => _service.fetchProviderStorefront(id, cityCode: cityCode),
        apply: (result) {
          _providers = _upsertById(_providers, result.provider, (p) => p.id);
          _businessReviews[id] = result.reviews;
          _businessRatings[id] = result.ratingSummary;
          for (final s in result.services) {
            _services = _upsertById(_services, s, (x) => x.id);
          }
          return result.provider;
        },
        fallback: () => findProviderById(id),
      );

  /// Loads merchant storefront profile, products, and `:8008` reputation/reviews.
  Future<MerchantStorefrontModel?> loadMerchantStorefront(String id) =>
      _runDetailLoad<MerchantStorefrontResult, MerchantStorefrontModel>(
        fetch: () => _service.fetchMerchantStorefront(id),
        apply: (result) {
          _merchants = _upsertById(_merchants, result.merchant, (m) => m.id);
          _businessReviews[id] = result.reviews;
          _businessRatings[id] = result.ratingSummary;
          for (final p in result.products) {
            _products = _upsertById(_products, p, (x) => x.id);
          }
          return result.merchant;
        },
        fallback: () => findMerchantById(id),
      );

  Future<T?> _runDetailLoad<R, T>({
    required Future<R> Function() fetch,
    required T Function(R result) apply,
    required T? Function() fallback,
  }) async {
    if (_disposed) return null;
    if (!useRemoteApi) return fallback();
    final reqId = ++_detailReqId;
    _isLoadingDetail = true;
    _safeNotify();
    try {
      final fetched = await fetch();
      if (_disposed || reqId != _detailReqId) return fallback();
      final applied = apply(fetched);
      _isLoadingDetail = false;
      _safeNotify();
      return applied;
    } catch (err) {
      if (!_disposed && reqId == _detailReqId) {
        _errorMessage = _extractErrorMessage(err);
        _isLoadingDetail = false;
        _safeNotify();
      }
      return fallback();
    }
  }

  /// Checks merchant delivery availability via `:8005` with Haversine offline fallback.
  Future<DeliveryCheckResult?> checkDelivery(
    String merchantOrgId, {
    double? destLat,
    double? destLng,
    String? destCity,
  }) async {
    if (useRemoteApi) {
      try {
        final result = await _service.checkMerchantDelivery(
          merchantOrgId,
          destLat: destLat,
          destLng: destLng,
          destCity: destCity,
        );
        if (_disposed) return result;
        _deliveryChecksByMerchant[merchantOrgId] = result;
        _safeNotify();
        return result;
      } catch (_) {
        // Fall through to deterministic Haversine fallback when offline.
      }
    }

    final merchant = findMerchantById(merchantOrgId);
    if (merchant == null) return null;
    final distanceKm = (destLat != null && destLng != null)
        ? DistanceCalculator.calculateKm(
            merchant.latitude,
            merchant.longitude,
            destLat,
            destLng,
          )
        : 0.0;
    final withinRange = distanceKm <= merchant.maxDeliveryRadiusKm;
    final deliverable = merchant.deliveryEnabled && withinRange;
    final fallback = DeliveryCheckResult(
      merchantOrgId: merchantOrgId,
      isEnabled: merchant.deliveryEnabled,
      isDeliverable: deliverable,
      isWithinRange: withinRange,
      distanceKm: double.parse(distanceKm.toStringAsFixed(1)),
      maximumDistanceKm: merchant.maxDeliveryRadiusKm,
      reason: deliverable
          ? null
          : 'Lokasi di luar jangkauan pengiriman ${merchant.name}.',
      storeName: merchant.name,
      originCity: merchant.city,
    );
    _deliveryChecksByMerchant[merchantOrgId] = fallback;
    return fallback;
  }

  DeliveryCheckResult? cachedDeliveryForMerchant(String merchantOrgId) =>
      _deliveryChecksByMerchant[merchantOrgId];

  ServiceItemModel? findServiceById(String id) {
    final detailed = _serviceDetailsById[id];
    if (detailed != null) return detailed;
    for (final s in _services) {
      if (s.id == id) return s;
    }
    final filtered = _filteredServicesById[id];
    if (filtered != null) return filtered;
    return MockServices.findById(id);
  }

  ProductItemModel? findProductById(String id) {
    final detailed = _productDetailsById[id];
    if (detailed != null) return detailed;
    for (final p in _products) {
      if (p.id == id) return p;
    }
    final filtered = _filteredProductsById[id];
    if (filtered != null) return filtered;
    return MockProducts.findById(id);
  }

  ProviderStorefrontModel? findProviderById(String id) {
    for (final p in _providers) {
      if (p.id == id) return p;
    }
    return MockProvidersMerchants.findProviderById(id);
  }

  MerchantStorefrontModel? findMerchantById(String id) {
    for (final m in _merchants) {
      if (m.id == id) return m;
    }
    return MockProvidersMerchants.findMerchantById(id);
  }

  List<ReviewItemModel> reviewsForService(String serviceId) =>
      _serviceReviews[serviceId] ?? MockProvidersMerchants.reviewsForService(serviceId);

  List<ReviewItemModel> reviewsForProduct(String productId) =>
      _productReviews[productId] ?? MockProvidersMerchants.reviewsForProduct(productId);

  List<ReviewItemModel> reviewsForBusiness(String businessId) =>
      _businessReviews[businessId] ?? MockProvidersMerchants.reviewsForBusiness(businessId);

  RatingDistributionSummary ratingSummaryForService(String serviceId) =>
      _serviceRatings[serviceId] ??
      RatingDistributionSummary.fromReviews(reviewsForService(serviceId));

  RatingDistributionSummary ratingSummaryForProduct(String productId) =>
      _productRatings[productId] ??
      RatingDistributionSummary.fromReviews(reviewsForProduct(productId));

  RatingDistributionSummary ratingSummaryForBusiness(String businessId) =>
      _businessRatings[businessId] ??
      RatingDistributionSummary.fromReviews(reviewsForBusiness(businessId));

  List<ProductItemModel> relatedProductsForService(ServiceItemModel service) {
    final cached = _relatedProductsByService[service.id];
    if (cached != null && cached.isNotEmpty) return cached;
    final matches = _products
        .where((p) => p.domainId == service.domainId)
        .take(4)
        .toList(growable: false);
    return matches.isNotEmpty ? matches : MockProducts.relatedToService(service);
  }

  List<ServiceItemModel> relatedServicesForProduct(ProductItemModel product) {
    final cached = _relatedServicesByProduct[product.id];
    if (cached != null && cached.isNotEmpty) return cached;
    final matches = _services
        .where((s) => s.domainId == product.domainId)
        .take(4)
        .toList(growable: false);
    return matches.isNotEmpty ? matches : MockServices.byDomain(product.domainId);
  }

  List<ServiceCategoryModel> categoriesForMaster(String masterCode) {
    final normalized = masterCode.trim().toUpperCase();
    return _categories
        .where((c) => c.masterCode == normalized)
        .toList(growable: false);
  }

  List<ServiceCategoryModel> categoriesForDomain(
    String domainId, {
    String masterCode = 'JASA',
  }) {
    final normalized = masterCode.trim().toUpperCase();
    return _categories
        .where((c) => c.masterCode == normalized && c.domainId == domainId)
        .toList(growable: false);
  }

  ServiceCategoryModel? findCategoryById(String id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return MockCategoriesDomains.findById(id);
  }

  ServiceSubcategoryModel? findSubcategoryById(String id) {
    for (final c in _categories) {
      for (final s in c.subcategories) {
        if (s.id == id) return s;
      }
    }
    return MockCategoriesDomains.findSubcategoryById(id);
  }

  List<T> _upsertById<T>(List<T> current, T item, String Function(T) idOf) {
    final targetId = idOf(item);
    final list = List<T>.from(current);
    final idx = list.indexWhere((e) => idOf(e) == targetId);
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.add(item);
    }
    return list;
  }

  void _syncProvidersFromServices(List<ServiceItemModel> items) {
    final existing = {for (final p in _providers) p.id: p};
    for (final s in items) {
      if (s.providerId.isEmpty || existing.containsKey(s.providerId)) continue;
      existing[s.providerId] = ProviderStorefrontModel(
        id: s.providerId, name: s.providerName,
        avatarInitials: DiscoveryReviewMappers.initials(s.providerName),
        cityCode: DiscoveryReviewMappers.toCityCode(s.providerCity),
        city: s.providerCity, address: s.providerCity, operatingHours: '08:00 - 18:00 WIB',
        rating: s.rating, reviewCount: 0, completedJobs: s.completedJobs, workRadiusKm: 25.0,
        latitude: s.latitude, longitude: s.longitude, specialties: const ['Layanan Terverifikasi'],
        phoneDisplay: '', description: 'Mitra penyedia jasa terverifikasi SERVIO.',
        domainIds: [s.domainId],
      );
    }
    _providers = existing.values.toList(growable: false);
  }

  void _syncMerchantsFromProducts(List<ProductItemModel> items) {
    final existing = {for (final m in _merchants) m.id: m};
    for (final p in items) {
      if (p.merchantId.isEmpty || existing.containsKey(p.merchantId)) continue;
      existing[p.merchantId] = MerchantStorefrontModel(
        id: p.merchantId, name: p.merchantName,
        avatarInitials: DiscoveryReviewMappers.initials(p.merchantName),
        cityCode: DiscoveryReviewMappers.toCityCode(p.merchantCity),
        city: p.merchantCity, address: p.merchantCity, operatingHours: '08:00 - 18:00 WIB',
        rating: p.rating, reviewCount: p.reviewCount, soldCount: p.soldCount,
        maxDeliveryRadiusKm: p.maxDeliveryRadiusKm, latitude: p.latitude,
        longitude: p.longitude, brandSpecialties: [p.brandName], phoneDisplay: '',
        description: 'Merchant suku cadang resmi SERVIO.',
      );
    }
    _merchants = existing.values.toList(growable: false);
  }

  String _extractErrorMessage(Object error) {
    if (error is ApiException) return error.message;
    return 'Gagal terhubung ke server.';
  }
}
