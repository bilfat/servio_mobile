import '../../../core/network/api_config.dart';
import '../../discovery/models/product_model.dart';
import '../../discovery/models/service_model.dart';
import '../../discovery/services/discovery_review_mappers.dart';
import '../models/ai_diagnosis_models.dart';

/// Defensive JSON mappers for `/api/ai/diagnose` structured diagnosis & embedded cards.
class AiResponseMappers {
  const AiResponseMappers._();

  /// Maps backend urgency string (`HIGH` | `MEDIUM` | `ROUTINE`) to [AiDiagnosisUrgency].
  static AiDiagnosisUrgency parseUrgency(Object? raw) {
    final normalized = raw?.toString().trim().toUpperCase() ?? '';
    return switch (normalized) {
      'HIGH' => AiDiagnosisUrgency.high,
      'MEDIUM' => AiDiagnosisUrgency.medium,
      _ => AiDiagnosisUrgency.routine,
    };
  }

  /// Merges and deduplicates explicit ID arrays and IDs extracted from embedded card lists.
  static List<String> mergeIds({
    required List<String> explicitIds,
    required Iterable<String> embeddedIds,
  }) {
    final ordered = <String>[];
    final seen = <String>{};
    for (final id in [...explicitIds, ...embeddedIds]) {
      final clean = id.trim();
      if (clean.isNotEmpty && seen.add(clean)) {
        ordered.add(clean);
      }
    }
    return List<String>.unmodifiable(ordered);
  }

  /// Maps an embedded `recommendedServices[]` entry into [ServiceItemModel] fallback metadata.
  static ServiceItemModel mapEmbeddedService(
    Map<String, dynamic> map, {
    required String webBaseUrl,
  }) {
    final title = DiscoveryReviewMappers.str(
      map['title'],
      fallback: 'Layanan Teknisi Servio',
    );
    final categoryName = DiscoveryReviewMappers.str(map['categoryName']);
    final domainId = DiscoveryReviewMappers.inferDomainId(
      categoryName: categoryName,
      title: title,
      description: DiscoveryReviewMappers.nullableStr(map['description']),
    );
    final minPrice = DiscoveryReviewMappers.intVal(
      map['minPriceIdr'] ?? map['minPrice'],
    );
    final maxPriceRaw = DiscoveryReviewMappers.intVal(
      map['maxPriceIdr'] ?? map['maxPrice'],
    );
    final resolvedMedia = ApiConfig.resolveMediaUrl(
      DiscoveryReviewMappers.nullableStr(map['primaryMediaUrl']),
      baseUrl: webBaseUrl,
    );

    return ServiceItemModel(
      id: DiscoveryReviewMappers.str(map['id']),
      categoryId: DiscoveryReviewMappers.str(map['categoryId']),
      subcategoryId: DiscoveryReviewMappers.str(map['subcategoryId']),
      domainId: domainId,
      title: title,
      description: DiscoveryReviewMappers.str(map['description']),
      providerId: DiscoveryReviewMappers.str(map['providerOrgId']),
      providerName: DiscoveryReviewMappers.str(
        map['providerName'],
        fallback: 'Mitra Resmi SERVIO',
      ),
      providerCity: 'Jabodetabek',
      minPrice: minPrice,
      maxPrice: maxPriceRaw < minPrice ? minPrice : maxPriceRaw,
      surveyFee: 0,
      surveyRequirement: SurveyRequirement.optional,
      durationLabel: DiscoveryReviewMappers.str(
        map['durationLabel'],
        fallback: '60 Menit',
      ),
      rating: 4.8,
      completedJobs: 0,
      warrantyDays: 14,
      warrantyName: DiscoveryReviewMappers.str(map['warrantyLabel']),
      warrantyCoverage: '',
      warrantyExclusions: '',
      warrantyTerms: '',
      sopSteps: const [],
      includedItems: const [],
      excludedItems: const [],
      customerRequirements: const [],
      supportedCities: const ['JKT'],
      serviceModes: const [ServiceExecutionModes.homeService],
      latitude: DiscoveryReviewMappers.defaultLat,
      longitude: DiscoveryReviewMappers.defaultLng,
      imageIconKey:
          resolvedMedia ??
          DiscoveryReviewMappers.inferIconKey(
            categoryName: categoryName,
            title: title,
            domainId: domainId,
          ),
    );
  }

  /// Maps an embedded `recommendedProducts[]` entry into [ProductItemModel] fallback metadata.
  static ProductItemModel mapEmbeddedProduct(
    Map<String, dynamic> map, {
    required String webBaseUrl,
  }) {
    final id = DiscoveryReviewMappers.str(map['id']);
    final title = DiscoveryReviewMappers.str(
      map['name'] ?? map['title'],
      fallback: 'Suku Cadang Servio',
    );
    final minPrice = DiscoveryReviewMappers.intVal(
      map['priceMinIdr'] ?? map['minPrice'],
    );
    final stock = DiscoveryReviewMappers.intVal(map['totalStock'], fallback: 1);
    final resolvedMedia = ApiConfig.resolveMediaUrl(
      DiscoveryReviewMappers.nullableStr(map['primaryMediaUrl']),
      baseUrl: webBaseUrl,
    );

    return ProductItemModel(
      id: id,
      title: title,
      brandName: DiscoveryReviewMappers.str(
        map['brandName'],
        fallback: 'SERVIO Official',
      ),
      categoryId: DiscoveryReviewMappers.str(map['categoryId']),
      subcategoryId: DiscoveryReviewMappers.str(map['subcategoryId']),
      merchantId: DiscoveryReviewMappers.str(map['merchantOrgId']),
      merchantName: DiscoveryReviewMappers.str(
        map['merchantName'],
        fallback: 'Merchant Resmi SERVIO',
      ),
      merchantCity: 'Jabodetabek',
      description: DiscoveryReviewMappers.str(map['description']),
      specs: const {},
      variants: [
        ProductVariantModel(
          id: 'default-$id',
          name: DiscoveryReviewMappers.str(
            map['variantSummary'],
            fallback: 'Standar',
          ),
          price: minPrice,
          stock: stock,
          sku: '',
          imageIndex: 0,
          compatibilities: const [],
        ),
      ],
      media: resolvedMedia != null
          ? [
              ProductMediaItem(
                urlOrKey: resolvedMedia,
                type: ProductMediaType.general,
                caption: title,
              ),
            ]
          : const [],
      warrantyDays: 30,
      warrantySummary: 'Garansi Produk Resmi',
      rating: 4.8,
      reviewCount: 0,
      soldCount: 0,
      maxDeliveryRadiusKm: 25,
      latitude: DiscoveryReviewMappers.defaultLat,
      longitude: DiscoveryReviewMappers.defaultLng,
    );
  }
}
