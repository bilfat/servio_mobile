import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/utils/distance_calculator.dart';
import '../models/category_domain_model.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import '../services/discovery_api_service.dart';
import '../services/discovery_json_mappers.dart';

/// Shared state controller for Discovery catalogs, storefronts, reviews, and delivery checks.
class DiscoveryCatalogController extends ChangeNotifier {
  DiscoveryCatalogController({
    DiscoveryApiService? apiService,
    this.useRemoteApi = false,
    List<ServiceCategoryModel>? initialCategories,
    List<ServiceItemModel>? initialServices,
    List<ProductItemModel>? initialProducts,
    List<ProviderStorefrontModel>? initialProviders,
    List<MerchantStorefrontModel>? initialMerchants,
    Map<String, List<ReviewItemModel>>? initialServiceReviews,
    Map<String, List<ReviewItemModel>>? initialProductReviews,
    Map<String, List<ReviewItemModel>>? initialBusinessReviews,
  }) : _apiService = apiService,
       _categories = List<ServiceCategoryModel>.of(
         initialCategories ?? const [],
       ),
       _services = List<ServiceItemModel>.of(initialServices ?? const []),
       _products = List<ProductItemModel>.of(initialProducts ?? const []),
       _providers = List<ProviderStorefrontModel>.of(
         initialProviders ?? const [],
       ),
       _merchants = List<MerchantStorefrontModel>.of(
         initialMerchants ?? const [],
       ) {
    if (initialServiceReviews != null) {
      _serviceReviews.addAll(initialServiceReviews);
    }
    if (initialProductReviews != null) {
      _productReviews.addAll(initialProductReviews);
    }
    if (initialBusinessReviews != null) {
      _businessReviews.addAll(initialBusinessReviews);
    }
  }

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

  List<ServiceCategoryModel> _categories;
  List<ServiceItemModel> _services;
  List<ProductItemModel> _products;
  List<ProviderStorefrontModel> _providers;
  List<MerchantStorefrontModel> _merchants;
  List<String> _brandFacets = const [];

  final Map<String, ServiceItemModel> _serviceDetailsById = {};
  final Map<String, List<String>> _serviceGalleryUrlsById = {};
  final Map<String, bool> _serviceServiceableById = {};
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
  final Map<String, List<ProductItemModel>> _relatedProductsByProduct = {};
  final Map<String, List<ServiceItemModel>> _relatedServicesByService = {};
  final Map<String, DeliveryCheckResult> _deliveryChecksByMerchant = {};

  bool get isLoading => _isLoading;
  bool get isLoadingFiltered => _activeFilteredLoads > 0;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get hasLoadedInitial => _hasLoadedInitial;
  String? get errorMessage => _errorMessage;

  List<BigDomainModel> get bigDomains => ServioBigDomains.all;
  List<ServiceCategoryModel> get categories => _categories;
  List<ServiceCategoryModel> get serviceCategories =>
      _categories.where((c) => c.masterCode == 'JASA').toList(growable: false);
  List<ServiceCategoryModel> get productCategories =>
      _categories.where((c) => c.masterCode == 'PRODUK').toList(growable: false);
  List<ServiceItemModel> get services => _services;
  List<ProductItemModel> get products => _products;
  List<ProviderStorefrontModel> get providers => _providers;
  List<MerchantStorefrontModel> get merchants => _merchants;
  List<String> get availableBrands {
    if (_brandFacets.isNotEmpty) return _brandFacets;
    final set = _products
        .map((p) => p.brandName.trim())
        .where((b) => b.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return List<String>.unmodifiable(set);
  }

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
    List<String>? nextBrands;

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
      _service.fetchProductsWithFacets().then((value) {
        nextProducts = value.products;
        nextBrands = value.brandFacets;
      }).catchError((Object err) {
        firstError ??= _extractErrorMessage(err);
      }),
    ]);

    if (_disposed || reqId != _catalogReqId) return;

    if (nextCategories != null) {
      _categories = nextCategories!;
    }
    if (nextServices != null) {
      _services = nextServices!;
      _syncProvidersFromServices(nextServices!, replaceExisting: true);
    }
    if (nextProducts != null) {
      _products = nextProducts!;
      if (nextBrands != null && nextBrands!.isNotEmpty) {
        _brandFacets = nextBrands!;
      }
      _syncMerchantsFromProducts(nextProducts!, replaceExisting: true);
    }

    _errorMessage = (nextCategories == null && nextServices == null && nextProducts == null)
        ? (firstError ?? 'Gagal memuat katalog dari server.')
        : firstError;
    _hasLoadedInitial =
        firstError == null &&
        nextCategories != null &&
        nextServices != null &&
        nextProducts != null;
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
    String? surveyRequirement,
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
        priceModel: priceModel, surveyRequirement: surveyRequirement,
        minPrice: minPrice, maxPrice: maxPrice,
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
      final res = await _service.fetchProductsWithFacets(
        search: search, categoryIds: categoryIds, subcategoryIds: subcategoryIds,
        brands: brands, priceMin: priceMin, priceMax: priceMax,
        merchantId: merchantId, availability: availability, sort: sort, limit: limit,
      );
      if (_disposed || reqId != _productsReqId) return const [];
      if (res.brandFacets.isNotEmpty) {
        _brandFacets = res.brandFacets;
      }
      for (final item in res.products) {
        _filteredProductsById[item.id] = item;
      }
      _syncMerchantsFromProducts(res.products);
      return res.products;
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
      _serviceGalleryUrlsById[id] = result.galleryUrls;
      _serviceServiceableById[id] = result.serviceable;
      _serviceReviews[id] = result.reviews;
      _serviceRatings[id] = result.ratingSummary;
      _relatedServicesByService[id] = [
        ...result.relatedServices,
        ...result.sameProviderServices,
      ];
      if (result.providerReputation != null && result.service.providerId.isNotEmpty) {
        _businessRatings[result.service.providerId] = result.providerReputation!;
      }
      _services = _upsertById(_services, result.service, (s) => s.id);
      _syncProvidersFromServices([result.service, ...result.relatedServices, ...result.sameProviderServices]);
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
          _relatedProductsByProduct[id] = [
            ...result.relatedProducts,
            ...result.sameStoreProducts,
          ];
          if (result.merchantReputation != null && result.product.merchantId.isNotEmpty) {
            _businessRatings[result.product.merchantId] = result.merchantReputation!;
          }
          _products = _upsertById(_products, result.product, (p) => p.id);
          _syncMerchantsFromProducts([result.product, ...result.relatedProducts, ...result.sameStoreProducts]);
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
    return _filteredServicesById[id];
  }

  ProductItemModel? findProductById(String id) {
    final detailed = _productDetailsById[id];
    if (detailed != null) return detailed;
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return _filteredProductsById[id];
  }

  ProviderStorefrontModel? findProviderById(String id) {
    for (final p in _providers) {
      if (p.id == id) return p;
    }
    return null;
  }

  MerchantStorefrontModel? findMerchantById(String id) {
    for (final m in _merchants) {
      if (m.id == id) return m;
    }
    return null;
  }

  List<String> galleryUrlsForService(String serviceId) =>
      _serviceGalleryUrlsById[serviceId] ?? const <String>[];

  bool? serviceServiceableFor(String serviceId) =>
      _serviceServiceableById[serviceId];

  List<ReviewItemModel> reviewsForService(String serviceId) =>
      _serviceReviews[serviceId] ?? const <ReviewItemModel>[];

  List<ReviewItemModel> reviewsForProduct(String productId) =>
      _productReviews[productId] ?? const <ReviewItemModel>[];

  List<ReviewItemModel> reviewsForBusiness(String businessId) =>
      _businessReviews[businessId] ?? const <ReviewItemModel>[];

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
    return _products
        .where((p) => p.domainId == service.domainId)
        .take(4)
        .toList(growable: false);
  }

  List<ServiceItemModel> relatedServicesForProduct(ProductItemModel product) {
    final cached = _relatedServicesByProduct[product.id];
    if (cached != null && cached.isNotEmpty) return cached;
    return _services
        .where((s) => s.domainId == product.domainId)
        .take(4)
        .toList(growable: false);
  }

  List<ProductItemModel> relatedProductsForProduct(ProductItemModel product) {
    final cached = _relatedProductsByProduct[product.id];
    if (cached != null && cached.isNotEmpty) return cached;
    return _products
        .where((p) => p.id != product.id && p.categoryId == product.categoryId)
        .take(4)
        .toList(growable: false);
  }

  List<ServiceItemModel> relatedServicesForService(ServiceItemModel service) {
    final cached = _relatedServicesByService[service.id];
    if (cached != null && cached.isNotEmpty) return cached;
    return _services
        .where((s) => s.id != service.id && s.categoryId == service.categoryId)
        .take(4)
        .toList(growable: false);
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
    return null;
  }

  ServiceSubcategoryModel? findSubcategoryById(String id) {
    for (final c in _categories) {
      for (final s in c.subcategories) {
        if (s.id == id) return s;
      }
    }
    return null;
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

  void _syncProvidersFromServices(
    List<ServiceItemModel> items, {
    bool replaceExisting = false,
  }) {
    final existing = replaceExisting
        ? <String, ProviderStorefrontModel>{}
        : {for (final p in _providers) p.id: p};
    for (final s in items) {
      if (s.providerId.isEmpty) continue;
      final prev = existing[s.providerId];
      if (prev != null) {
        if (!prev.domainIds.contains(s.domainId)) {
          existing[s.providerId] = ProviderStorefrontModel(
            id: prev.id,
            name: prev.name,
            avatarInitials: prev.avatarInitials,
            cityCode: prev.cityCode,
            city: prev.city,
            address: prev.address,
            operatingHours: prev.operatingHours,
            isOpenNow: prev.isOpenNow,
            isVerified: prev.isVerified,
            rating: prev.rating,
            reviewCount: prev.reviewCount,
            completedJobs: prev.completedJobs,
            workRadiusKm: prev.workRadiusKm,
            latitude: prev.latitude,
            longitude: prev.longitude,
            specialties: prev.specialties,
            phoneDisplay: prev.phoneDisplay,
            description: prev.description,
            domainIds: [...prev.domainIds, s.domainId],
          );
        }
        continue;
      }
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

  void _syncMerchantsFromProducts(
    List<ProductItemModel> items, {
    bool replaceExisting = false,
  }) {
    final existing = replaceExisting
        ? <String, MerchantStorefrontModel>{}
        : {for (final m in _merchants) m.id: m};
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
