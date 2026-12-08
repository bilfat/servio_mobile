import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/token_storage.dart';
import '../models/category_domain_model.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import 'discovery_api_models.dart';
import 'discovery_json_mappers.dart';

export 'discovery_api_models.dart';

/// Client for public SERVIO Discovery endpoints across `:8002`, `:8003`, `:8004`, `:8005`, `:8008`.
class DiscoveryApiService {
  DiscoveryApiService({
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? categoryBaseUrl,
    String? productBaseUrl,
    String? serviceBaseUrl,
    String? afterSalesBaseUrl,
    String? orderBarangBaseUrl,
    Duration timeout = const Duration(seconds: 20),
  }) : _client = ApiClient(
         httpClient: httpClient,
         tokenStorage: tokenStorage,
         timeout: timeout,
       ),
       _categoryBaseUrl = _cleanBase(categoryBaseUrl ?? ApiConfig.categoryBaseUrl),
       _productBaseUrl = _cleanBase(productBaseUrl ?? ApiConfig.productBaseUrl),
       _serviceBaseUrl = _cleanBase(serviceBaseUrl ?? ApiConfig.serviceBaseUrl),
       _afterSalesBaseUrl = _cleanBase(afterSalesBaseUrl ?? ApiConfig.afterSalesBaseUrl),
       _orderBarangBaseUrl = _cleanBase(orderBarangBaseUrl ?? ApiConfig.orderBarangBaseUrl);

  final ApiClient _client;
  final String _categoryBaseUrl;
  final String _productBaseUrl;
  final String _serviceBaseUrl;
  final String _afterSalesBaseUrl;
  final String _orderBarangBaseUrl;

  static String _cleanBase(String url) => url.trim().replaceFirst(RegExp(r'/+$'), '');

  void close() => _client.close();

  /// Fetches `:8002 /categories/tree` optionally filtered by [master] (`JASA` / `PRODUK`).
  Future<List<ServiceCategoryModel>> fetchCategoryTree({String? master}) async {
    final query = <String, String>{};
    if (master != null && master.trim().isNotEmpty) {
      query['master'] = master.trim().toUpperCase();
    }
    final response = await _client.get(
      '$_categoryBaseUrl/categories/tree',
      queryParameters: query.isEmpty ? null : query,
      authenticated: false,
    );
    return DiscoveryJsonMappers.mapCategoryTree(response, masterFilter: master);
  }

  /// Fetches `:8004 /services` and enriches items with `:8008` batch ratings best-effort.
  Future<List<ServiceItemModel>> fetchServices({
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
    bool enrichRatings = true,
  }) async {
    final query = <String, String>{'limit': '$limit'};
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (categoryIds != null && categoryIds.isNotEmpty) query['categories'] = categoryIds.join(',');
    if (subcategoryIds != null && subcategoryIds.isNotEmpty) query['subcategories'] = subcategoryIds.join(',');
    if (priceModel != null && priceModel.trim().isNotEmpty) query['price_model'] = priceModel.trim().toUpperCase();
    if (surveyRequirement != null && surveyRequirement.trim().isNotEmpty) {
      query['survey_requirement'] = surveyRequirement.trim().toUpperCase();
    }
    if (minPrice != null) query['price_min'] = '$minPrice';
    if (maxPrice != null) query['price_max'] = '$maxPrice';
    if (lat != null) query['lat'] = '$lat';
    if (lng != null) query['lng'] = '$lng';
    if (cityCode != null && cityCode.trim().isNotEmpty) query['city_code'] = cityCode.trim();
    if (sort != null && sort.trim().isNotEmpty) query['sort'] = sort.trim();

    final response = await _client.get(
      '$_serviceBaseUrl/services',
      queryParameters: query,
      authenticated: false,
    );
    final data = DiscoveryReviewMappers.asMap(response['data']);
    final rawItems = DiscoveryReviewMappers.asList(
      data['items'] ?? response['data'] ?? response['items'],
    );
    final parsed = rawItems
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map((m) => DiscoveryJsonMappers.mapService(m, serviceBaseUrl: _serviceBaseUrl))
        .toList(growable: false);

    if (!enrichRatings || parsed.isEmpty) return parsed;
    final ratings = await _safeBatchRatings('SERVICE', parsed.map((s) => s.id).toList());
    return parsed
        .map((s) => DiscoveryJsonMappers.mergeServiceRating(s, ratings[s.id]))
        .toList(growable: false);
  }

  /// Fetches `:8004 /services/{id}` + best-effort `:8008` reviews & provider reputation.
  Future<ServiceDetailResult> fetchServiceDetail(
    String id, {
    double? lat,
    double? lng,
    String? cityCode,
  }) async {
    final query = <String, String>{'include': 'related,same_provider'};
    if (lat != null) query['lat'] = '$lat';
    if (lng != null) query['lng'] = '$lng';
    if (cityCode != null && cityCode.trim().isNotEmpty) query['city_code'] = cityCode.trim();

    final detailFuture = _client.get(
      '$_serviceBaseUrl/services/$id',
      queryParameters: query,
      authenticated: false,
    );
    final reviewsFuture = _safeReviews(() => fetchServiceReviews(id));

    final response = await detailFuture;
    final reviewsResult = await reviewsFuture;

    final data = DiscoveryReviewMappers.asMap(response['data'] ?? response);
    var service = DiscoveryJsonMappers.mapService(data, serviceBaseUrl: _serviceBaseUrl);
    if (service.rating <= 0 && reviewsResult.summary.totalCount > 0) {
      service = DiscoveryJsonMappers.mergeServiceRating(
        service,
        (average: reviewsResult.summary.average, count: reviewsResult.summary.totalCount),
      );
    }

    RatingDistributionSummary? providerRep;
    if (service.providerId.isNotEmpty) {
      providerRep = await _safeReputation('PROVIDER', service.providerId);
    }

    final location = DiscoveryReviewMappers.asMap(data['location']);
    final nextAction = DiscoveryReviewMappers.asMap(data['next_action']);
    final serviceable = location['serviceable'] is bool
        ? location['serviceable'] as bool
        : (nextAction['enabled'] is bool ? nextAction['enabled'] as bool : true);
    final reasonCode = DiscoveryReviewMappers.str(nextAction['reason_code'], fallback: 'ELIGIBLE');
    final galleryUrls = DiscoveryReviewMappers.asList(data['gallery'])
        .map((g) => ApiConfig.resolveMediaUrl(
              DiscoveryReviewMappers.nullableStr(DiscoveryReviewMappers.asMap(g)['url']),
              baseUrl: _serviceBaseUrl,
            ))
        .whereType<String>()
        .toList(growable: false);

    final related = DiscoveryReviewMappers.asList(data['related_services'])
        .map((e) => DiscoveryJsonMappers.mapService(DiscoveryReviewMappers.asMap(e), serviceBaseUrl: _serviceBaseUrl))
        .toList(growable: false);
    final sameProvider = DiscoveryReviewMappers.asList(data['other_provider_services'])
        .map((e) => DiscoveryJsonMappers.mapService(DiscoveryReviewMappers.asMap(e), serviceBaseUrl: _serviceBaseUrl))
        .toList(growable: false);

    return ServiceDetailResult(
      service: service,
      relatedServices: related,
      sameProviderServices: sameProvider,
      reviews: reviewsResult.items,
      ratingSummary: reviewsResult.summary,
      providerReputation: providerRep,
      serviceable: serviceable,
      reasonCode: reasonCode,
      galleryUrls: galleryUrls,
    );
  }

  /// Fetches `:8004 /providers/{providerOrgId}/services` + best-effort `:8008` reputation & reviews.
  Future<ProviderStorefrontResult> fetchProviderStorefront(
    String providerOrgId, {
    String? cityCode,
  }) async {
    final query = <String, String>{};
    if (cityCode != null && cityCode.trim().isNotEmpty) query['city_code'] = cityCode.trim();

    final storefrontFuture = _client.get(
      '$_serviceBaseUrl/providers/$providerOrgId/services',
      queryParameters: query.isEmpty ? null : query,
      authenticated: false,
    );
    final reviewsFuture = _safeReviews(
      () => fetchBusinessReviews('PROVIDER', providerOrgId),
    );
    final repFuture = _safeReputation('PROVIDER', providerOrgId);

    final response = await storefrontFuture;
    final reviewsResult = await reviewsFuture;
    final rep = await repFuture;

    final data = DiscoveryReviewMappers.asMap(response['data'] ?? response);
    var provider = DiscoveryJsonMappers.mapProviderStorefront(data, fallbackId: providerOrgId);
    final effectiveSummary = (rep != null && rep.totalCount > 0) ? rep : reviewsResult.summary;
    provider = DiscoveryJsonMappers.mergeProviderRating(provider, effectiveSummary);

    var services = DiscoveryReviewMappers.asList(data['items'])
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map((m) => DiscoveryJsonMappers.mapService(
              <String, dynamic>{
                ...m,
                'provider': <String, dynamic>{
                  'organization_id': provider.id,
                  'store_name': provider.name,
                  'office_city': provider.city,
                  'latitude': provider.latitude,
                  'longitude': provider.longitude,
                },
              },
              serviceBaseUrl: _serviceBaseUrl,
            ))
        .toList(growable: false);

    if (services.isNotEmpty) {
      final ratings = await _safeBatchRatings('SERVICE', services.map((s) => s.id).toList());
      services = services
          .map((s) => DiscoveryJsonMappers.mergeServiceRating(s, ratings[s.id]))
          .toList(growable: false);
    }

    return ProviderStorefrontResult(
      provider: provider,
      services: services,
      reviews: reviewsResult.items,
      ratingSummary: effectiveSummary,
    );
  }

  /// Fetches `:8003 /products` together with optional live brand facets.
  Future<({List<ProductItemModel> products, List<String> brandFacets})>
  fetchProductsWithFacets({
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
    bool enrichRatings = true,
    bool includeFacets = true,
  }) async {
    final query = <String, String>{
      'limit': '$limit',
      if (includeFacets) 'include_facets': '1',
    };
    if (search != null && search.trim().isNotEmpty) query['search'] = search.trim();
    if (categoryIds != null && categoryIds.isNotEmpty) query['categories'] = categoryIds.join(',');
    if (subcategoryIds != null && subcategoryIds.isNotEmpty) query['subcategories'] = subcategoryIds.join(',');
    if (brands != null && brands.isNotEmpty) query['brands'] = brands.join(',');
    if (priceMin != null) query['price_min'] = '$priceMin';
    if (priceMax != null) query['price_max'] = '$priceMax';
    if (merchantId != null && merchantId.trim().isNotEmpty) query['merchant_id'] = merchantId.trim();
    if (availability != null && availability.trim().isNotEmpty) query['availability'] = availability.trim().toUpperCase();
    if (sort != null && sort.trim().isNotEmpty) query['sort'] = sort.trim();

    final response = await _client.get(
      '$_productBaseUrl/products',
      queryParameters: query,
      authenticated: false,
    );
    final rawItems = DiscoveryReviewMappers.asList(response['data'] ?? response['items']);
    var parsed = rawItems
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map((m) => DiscoveryJsonMappers.mapProduct(m, productBaseUrl: _productBaseUrl))
        .toList(growable: false);

    final meta = DiscoveryReviewMappers.asMap(response['meta']);
    final facets = DiscoveryReviewMappers.asMap(meta['facets']);
    final brandFacets = DiscoveryReviewMappers.asList(facets['brands'])
        .map((e) {
          if (e is Map) {
            return (e['value'] ?? e['label'] ?? e['name'] ?? '').toString().trim();
          }
          return e.toString().trim();
        })
        .where((b) => b.isNotEmpty)
        .toSet()
        .toList(growable: false)
      ..sort();

    if (enrichRatings && parsed.isNotEmpty) {
      final ratings = await _safeBatchRatings('PRODUCT', parsed.map((p) => p.id).toList());
      parsed = parsed
          .map((p) => DiscoveryJsonMappers.mergeProductRating(p, ratings[p.id]))
          .toList(growable: false);
    }
    return (products: parsed, brandFacets: brandFacets);
  }

  /// Fetches `:8003 /products` and enriches items with `:8008` batch ratings best-effort.
  Future<List<ProductItemModel>> fetchProducts({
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
    bool enrichRatings = true,
  }) async {
    final result = await fetchProductsWithFacets(
      search: search,
      categoryIds: categoryIds,
      subcategoryIds: subcategoryIds,
      brands: brands,
      priceMin: priceMin,
      priceMax: priceMax,
      merchantId: merchantId,
      availability: availability,
      sort: sort,
      limit: limit,
      enrichRatings: enrichRatings,
      includeFacets: false,
    );
    return result.products;
  }

  /// Fetches `:8003 /products/{id}` + best-effort `:8008` reviews & merchant reputation.
  Future<ProductDetailResult> fetchProductDetail(String id) async {
    final detailFuture = _client.get(
      '$_productBaseUrl/products/$id',
      queryParameters: const {'include': 'related,same_store'},
      authenticated: false,
    );
    final reviewsFuture = _safeReviews(() => fetchProductReviews(id));

    final response = await detailFuture;
    final reviewsResult = await reviewsFuture;

    final data = DiscoveryReviewMappers.asMap(response['data'] ?? response);
    var product = DiscoveryJsonMappers.mapProduct(data, productBaseUrl: _productBaseUrl);
    if (product.rating <= 0 && reviewsResult.summary.totalCount > 0) {
      product = DiscoveryJsonMappers.mergeProductRating(
        product,
        (average: reviewsResult.summary.average, count: reviewsResult.summary.totalCount),
      );
    }

    RatingDistributionSummary? merchantRep;
    if (product.merchantId.isNotEmpty) {
      merchantRep = await _safeReputation('MERCHANT', product.merchantId);
    }

    final related = DiscoveryReviewMappers.asList(data['related_products'])
        .map((e) => DiscoveryJsonMappers.mapProduct(DiscoveryReviewMappers.asMap(e), productBaseUrl: _productBaseUrl))
        .toList(growable: false);
    final sameStore = DiscoveryReviewMappers.asList(data['same_store_products'])
        .map((e) => DiscoveryJsonMappers.mapProduct(DiscoveryReviewMappers.asMap(e), productBaseUrl: _productBaseUrl))
        .toList(growable: false);

    return ProductDetailResult(
      product: product,
      relatedProducts: related,
      sameStoreProducts: sameStore,
      reviews: reviewsResult.items,
      ratingSummary: reviewsResult.summary,
      merchantReputation: merchantRep,
    );
  }

  /// Fetches `:8003 /merchants/{merchantOrgId}/storefront` + best-effort `:8008` reputation & reviews.
  Future<MerchantStorefrontResult> fetchMerchantStorefront(String merchantOrgId) async {
    final storefrontFuture = _client.get(
      '$_productBaseUrl/merchants/$merchantOrgId/storefront',
      authenticated: false,
    );
    final reviewsFuture = _safeReviews(
      () => fetchBusinessReviews('MERCHANT', merchantOrgId),
    );
    final repFuture = _safeReputation('MERCHANT', merchantOrgId);

    final response = await storefrontFuture;
    final reviewsResult = await reviewsFuture;
    final rep = await repFuture;

    final data = DiscoveryReviewMappers.asMap(response['data'] ?? response);
    var merchant = DiscoveryJsonMappers.mapMerchantStorefront(data, fallbackId: merchantOrgId);
    final effectiveSummary = (rep != null && rep.totalCount > 0) ? rep : reviewsResult.summary;
    merchant = DiscoveryJsonMappers.mergeMerchantRating(merchant, effectiveSummary);

    var products = DiscoveryReviewMappers.asList(data['products'] ?? data['items'])
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map((m) => DiscoveryJsonMappers.mapProduct(m, productBaseUrl: _productBaseUrl))
        .toList(growable: false);

    if (products.isNotEmpty) {
      final ratings = await _safeBatchRatings('PRODUCT', products.map((p) => p.id).toList());
      products = products
          .map((p) => DiscoveryJsonMappers.mergeProductRating(p, ratings[p.id]))
          .toList(growable: false);
    }

    return MerchantStorefrontResult(
      merchant: merchant,
      products: products,
      reviews: reviewsResult.items,
      ratingSummary: effectiveSummary,
    );
  }

  /// Fetches `:8008 /after-sales/catalog/services/{serviceId}/reviews`.
  Future<ReviewsResult> fetchServiceReviews(String serviceId, {int perPage = 10}) =>
      _fetchReviews('$_afterSalesBaseUrl/after-sales/catalog/services/$serviceId/reviews', targetId: serviceId, perPage: perPage);

  /// Fetches `:8008 /after-sales/catalog/products/{productId}/reviews`.
  Future<ReviewsResult> fetchProductReviews(String productId, {int perPage = 10}) =>
      _fetchReviews('$_afterSalesBaseUrl/after-sales/catalog/products/$productId/reviews', targetId: productId, perPage: perPage);

  /// Fetches `:8008 /after-sales/businesses/{type}/{orgId}/reputation`.
  Future<RatingDistributionSummary> fetchBusinessReputation(String type, String orgId) async {
    final normType = type.trim().toUpperCase() == 'MERCHANT' ? 'merchant' : 'provider';
    final response = await _client.get(
      '$_afterSalesBaseUrl/after-sales/businesses/$normType/$orgId/reputation',
      authenticated: false,
    );
    return DiscoveryJsonMappers.mapRatingDistribution(
      DiscoveryReviewMappers.asMap(response['data'] ?? response),
    );
  }

  /// Fetches `:8008 /after-sales/businesses/{type}/{orgId}/reviews`.
  Future<ReviewsResult> fetchBusinessReviews(String type, String orgId, {int perPage = 10}) {
    final normType = type.trim().toUpperCase() == 'MERCHANT' ? 'merchant' : 'provider';
    return _fetchReviews(
      '$_afterSalesBaseUrl/after-sales/businesses/$normType/$orgId/reviews',
      businessId: orgId,
      perPage: perPage,
    );
  }

  /// Fetches `:8008 /after-sales/catalog/ratings/summary` for a batch of IDs.
  Future<Map<String, RatingSummaryEntry>> fetchRatingsSummary(
    String targetType,
    List<String> targetIds,
  ) async {
    final cleanIds = targetIds.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList();
    if (cleanIds.isEmpty) return const {};
    final response = await _client.get(
      '$_afterSalesBaseUrl/after-sales/catalog/ratings/summary',
      queryParameters: {
        'target_type': targetType.trim().toUpperCase(),
        'target_ids': cleanIds.join(','),
      },
      authenticated: false,
    );
    return DiscoveryJsonMappers.mapBatchRatingsSummary(response);
  }

  /// Checks merchant delivery availability & radius via `:8005 /order-barang/delivery-check`.
  Future<DeliveryCheckResult> checkMerchantDelivery(
    String merchantOrgId, {
    double? destLat,
    double? destLng,
    String? destCity,
  }) async {
    final query = <String, String>{'merchant_org_id': merchantOrgId};
    if (destLat != null) query['dest_lat'] = '$destLat';
    if (destLng != null) query['dest_lng'] = '$destLng';
    if (destCity != null && destCity.trim().isNotEmpty) query['dest_city'] = destCity.trim();

    final response = await _client.get(
      '$_orderBarangBaseUrl/order-barang/delivery-check',
      queryParameters: query,
      authenticated: false,
    );
    return DiscoveryJsonMappers.mapDeliveryCheck(response, fallbackMerchantOrgId: merchantOrgId);
  }

  Future<ReviewsResult> _fetchReviews(
    String url, {
    String? targetId,
    String? businessId,
    int perPage = 10,
  }) async {
    final response = await _client.get(
      url,
      queryParameters: {'per_page': '$perPage'},
      authenticated: false,
    );
    final rawItems = DiscoveryReviewMappers.asList(response['data'] ?? response['items']);
    final items = rawItems
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map((m) => DiscoveryJsonMappers.mapReview(
              m,
              fallbackTargetId: targetId,
              fallbackBusinessId: businessId,
              afterSalesBaseUrl: _afterSalesBaseUrl,
            ))
        .toList(growable: false);
    final metaSummary = DiscoveryReviewMappers.asMap(
      DiscoveryReviewMappers.asMap(response['meta'])['summary'],
    );
    final summary = metaSummary.isNotEmpty
        ? DiscoveryJsonMappers.mapRatingDistribution(metaSummary)
        : RatingDistributionSummary.fromReviews(items);
    return ReviewsResult(items: items, summary: summary);
  }

  Future<Map<String, RatingSummaryEntry>> _safeBatchRatings(String targetType, List<String> ids) async {
    try {
      return await fetchRatingsSummary(targetType, ids);
    } catch (_) {
      return const {};
    }
  }

  Future<ReviewsResult> _safeReviews(Future<ReviewsResult> Function() loader) async {
    try {
      return await loader();
    } catch (_) {
      return ReviewsResult(items: const [], summary: RatingDistributionSummary.fromReviews(const []));
    }
  }

  Future<RatingDistributionSummary?> _safeReputation(String type, String orgId) async {
    try {
      return await fetchBusinessReputation(type, orgId);
    } catch (_) {
      return null;
    }
  }
}
