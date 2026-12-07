import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';

/// Paginated reviews and aggregated distribution returned by `:8008`.
class ReviewsResult {
  const ReviewsResult({
    required this.items,
    required this.summary,
  });

  final List<ReviewItemModel> items;
  final RatingDistributionSummary summary;
}

/// Composite result returned by `DiscoveryApiService.fetchServiceDetail`.
class ServiceDetailResult {
  const ServiceDetailResult({
    required this.service,
    required this.relatedServices,
    required this.sameProviderServices,
    required this.reviews,
    required this.ratingSummary,
    this.providerReputation,
    this.serviceable = true,
    this.reasonCode = 'ELIGIBLE',
    this.galleryUrls = const [],
  });

  final ServiceItemModel service;
  final List<ServiceItemModel> relatedServices;
  final List<ServiceItemModel> sameProviderServices;
  final List<ReviewItemModel> reviews;
  final RatingDistributionSummary ratingSummary;
  final RatingDistributionSummary? providerReputation;
  final bool serviceable;
  final String reasonCode;
  final List<String> galleryUrls;
}

/// Composite result returned by `DiscoveryApiService.fetchProviderStorefront`.
class ProviderStorefrontResult {
  const ProviderStorefrontResult({
    required this.provider,
    required this.services,
    required this.reviews,
    required this.ratingSummary,
  });

  final ProviderStorefrontModel provider;
  final List<ServiceItemModel> services;
  final List<ReviewItemModel> reviews;
  final RatingDistributionSummary ratingSummary;
}

/// Composite result returned by `DiscoveryApiService.fetchProductDetail`.
class ProductDetailResult {
  const ProductDetailResult({
    required this.product,
    required this.relatedProducts,
    required this.sameStoreProducts,
    required this.reviews,
    required this.ratingSummary,
    this.merchantReputation,
  });

  final ProductItemModel product;
  final List<ProductItemModel> relatedProducts;
  final List<ProductItemModel> sameStoreProducts;
  final List<ReviewItemModel> reviews;
  final RatingDistributionSummary ratingSummary;
  final RatingDistributionSummary? merchantReputation;
}

/// Composite result returned by `DiscoveryApiService.fetchMerchantStorefront`.
class MerchantStorefrontResult {
  const MerchantStorefrontResult({
    required this.merchant,
    required this.products,
    required this.reviews,
    required this.ratingSummary,
  });

  final MerchantStorefrontModel merchant;
  final List<ProductItemModel> products;
  final List<ReviewItemModel> reviews;
  final RatingDistributionSummary ratingSummary;
}
