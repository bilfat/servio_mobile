import '../../../core/network/api_config.dart';
import '../models/category_domain_model.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';
import 'discovery_review_mappers.dart';

export 'discovery_review_mappers.dart';

/// Pure defensive JSON mappers translating `:8002`/`:8003`/`:8004`/`:8005`/`:8008`
/// payloads into existing Flutter discovery models.
class DiscoveryJsonMappers {
  const DiscoveryJsonMappers._();

  static String inferDomainId({String? rawDomainId, String? categoryName, String? description, String? title}) =>
      DiscoveryReviewMappers.inferDomainId(rawDomainId: rawDomainId, categoryName: categoryName, description: description, title: title);

  static String inferIconKey({String? rawIconName, String? categoryName, String? title, String? domainId}) =>
      DiscoveryReviewMappers.inferIconKey(rawIconName: rawIconName, categoryName: categoryName, title: title, domainId: domainId);

  /// Maps `:8002 /categories/tree` envelope into [ServiceCategoryModel] items.
  static List<ServiceCategoryModel> mapCategoryTree(Map<String, dynamic> response, {String? masterFilter}) {
    final masters = DiscoveryReviewMappers.asList(response['data'] ?? response['items'] ?? response);
    final result = <ServiceCategoryModel>[];
    final normalizedFilter = masterFilter?.trim().toUpperCase();

    for (final entry in masters) {
      final map = DiscoveryReviewMappers.asMap(entry);
      if (map.isEmpty) continue;
      if (map.containsKey('categories')) {
        final masterCode = DiscoveryReviewMappers.str(map['code'], fallback: 'JASA').trim().toUpperCase();
        if (normalizedFilter != null && normalizedFilter.isNotEmpty && masterCode != normalizedFilter) continue;
        for (final cat in DiscoveryReviewMappers.asList(map['categories'])) {
          final catMap = DiscoveryReviewMappers.asMap(cat);
          if (catMap.isNotEmpty) result.add(_mapSingleCategory(catMap, fallbackMaster: masterCode));
        }
      } else {
        final mapped = _mapSingleCategory(map, fallbackMaster: 'JASA');
        if (normalizedFilter == null || normalizedFilter.isEmpty || mapped.masterCode == normalizedFilter) {
          result.add(mapped);
        }
      }
    }
    return List<ServiceCategoryModel>.unmodifiable(result);
  }

  static ServiceCategoryModel _mapSingleCategory(Map<String, dynamic> map, {required String fallbackMaster}) {
    final id = DiscoveryReviewMappers.str(map['id']);
    final name = DiscoveryReviewMappers.str(map['name'], fallback: 'Kategori Servio');
    final description = DiscoveryReviewMappers.str(map['description']);
    final masterCode = DiscoveryReviewMappers.str(map['master_code'], fallback: fallbackMaster).trim().toUpperCase();
    final domainId = inferDomainId(rawDomainId: DiscoveryReviewMappers.nullableStr(map['domain_id']), categoryName: name, description: description);
    final iconKey = inferIconKey(rawIconName: DiscoveryReviewMappers.nullableStr(map['icon_name'] ?? map['icon_key']), categoryName: name, domainId: domainId);

    final subs = DiscoveryReviewMappers.asList(map['subcategories']).map((rawSub) {
      final s = DiscoveryReviewMappers.asMap(rawSub);
      final subName = DiscoveryReviewMappers.str(s['name'], fallback: 'Subkategori');
      return ServiceSubcategoryModel(
        id: DiscoveryReviewMappers.str(s['id']),
        categoryId: DiscoveryReviewMappers.str(s['category_id'], fallback: id),
        name: subName,
        description: DiscoveryReviewMappers.str(s['description']),
        iconKey: inferIconKey(rawIconName: DiscoveryReviewMappers.nullableStr(s['icon_name'] ?? s['icon_key']), title: subName, domainId: domainId),
      );
    }).where((s) => s.id.isNotEmpty).toList(growable: false);

    return ServiceCategoryModel(
      id: id, domainId: domainId, name: name, description: description,
      iconKey: iconKey, masterCode: masterCode,
      badgeLabel: DiscoveryReviewMappers.nullableStr(map['badge_label']), subcategories: subs,
    );
  }

  /// Maps a `:8004 /services` or `/services/{id}` item into [ServiceItemModel].
  static ServiceItemModel mapService(Map<String, dynamic> json, {required String serviceBaseUrl}) {
    final provider = DiscoveryReviewMappers.asMap(json['provider']);
    final category = DiscoveryReviewMappers.asMap(json['category']);
    final subcategory = DiscoveryReviewMappers.asMap(json['subcategory']);
    final definition = DiscoveryReviewMappers.asMap(json['service_definition']);
    final pricing = DiscoveryReviewMappers.asMap(json['pricing']);
    final survey = DiscoveryReviewMappers.asMap(json['survey'] ?? json['survey_summary']);
    final warranty = DiscoveryReviewMappers.parseJsonMap(json['warranty_config']);
    final primaryMedia = DiscoveryReviewMappers.asMap(json['primary_media']);
    final gallery = DiscoveryReviewMappers.asList(json['gallery']);

    final title = DiscoveryReviewMappers.str(json['display_name'] ?? json['title'] ?? json['name'], fallback: 'Layanan Servio');
    final description = DiscoveryReviewMappers.str(json['description']);
    final catName = DiscoveryReviewMappers.nullableStr(category['name']);
    final domainId = inferDomainId(rawDomainId: DiscoveryReviewMappers.nullableStr(json['domain_id']), categoryName: catName, title: title, description: description);

    final minPrice = DiscoveryReviewMappers.intVal(pricing['min_price_idr'] ?? json['min_price_idr'] ?? json['min_price'] ?? json['price_min']);
    final maxPriceRaw = DiscoveryReviewMappers.intVal(pricing['max_price_idr'] ?? json['max_price_idr'] ?? json['max_price'] ?? json['price_max']);
    final surveyFee = DiscoveryReviewMappers.intVal(survey['fee_idr'] ?? json['survey_fee_idr'] ?? json['survey_fee']);

    var rawMediaUrl = DiscoveryReviewMappers.nullableStr(primaryMedia['url']);
    if (rawMediaUrl == null && gallery.isNotEmpty) {
      rawMediaUrl = DiscoveryReviewMappers.nullableStr(DiscoveryReviewMappers.asMap(gallery.first)['url']);
    }
    final resolvedMedia = ApiConfig.resolveMediaUrl(rawMediaUrl, baseUrl: serviceBaseUrl);
    final warrantyDays = DiscoveryReviewMappers.intVal(
      warranty['durationDays'] ?? warranty['days'] ?? warranty['duration_days'] ?? json['warranty_days'],
    );
    final serviceModes = DiscoveryReviewMappers.stringList(json['service_modes']);

    return ServiceItemModel(
      id: DiscoveryReviewMappers.str(json['id']),
      categoryId: DiscoveryReviewMappers.str(category['id'] ?? json['category_id'] ?? definition['category_id']),
      subcategoryId: DiscoveryReviewMappers.str(subcategory['id'] ?? json['subcategory_id'] ?? definition['subcategory_id']),
      domainId: domainId, title: title, description: description,
      providerId: DiscoveryReviewMappers.str(provider['organization_id'] ?? provider['id'] ?? json['provider_id']),
      providerName: DiscoveryReviewMappers.str(provider['store_name'] ?? provider['display_name'] ?? provider['name'] ?? json['provider_name'], fallback: 'Mitra Resmi SERVIO'),
      providerCity: DiscoveryReviewMappers.str(provider['office_city'] ?? provider['city'] ?? json['provider_city'], fallback: 'Jabodetabek'),
      minPrice: minPrice, maxPrice: maxPriceRaw < minPrice ? minPrice : maxPriceRaw, surveyFee: surveyFee,
      surveyRequirement: DiscoveryReviewMappers.parseSurveyRequirement(survey, json, surveyFee),
      durationLabel: DiscoveryReviewMappers.formatDuration(DiscoveryReviewMappers.asMap(json['duration'])),
      rating: DiscoveryReviewMappers.doubleVal(json['rating'] ?? json['average_rating']),
      completedJobs: DiscoveryReviewMappers.intVal(json['completed_jobs'] ?? json['completedJobs']),
      warrantyDays: warrantyDays,
      warrantyName: DiscoveryReviewMappers.str(warranty['presetName'] ?? warranty['name'] ?? warranty['title'], fallback: warrantyDays > 0 ? 'Garansi Layanan $warrantyDays Hari' : ''),
      warrantyCoverage: DiscoveryReviewMappers.str(warranty['coverage_text'] ?? warranty['coverage']),
      warrantyExclusions: DiscoveryReviewMappers.str(warranty['exclusion_text'] ?? warranty['exclusions']),
      warrantyTerms: DiscoveryReviewMappers.str(warranty['terms_text'] ?? warranty['terms']),
      sopSteps: DiscoveryReviewMappers.stringList(json['sop_steps']),
      includedItems: DiscoveryReviewMappers.stringList(json['included_items']),
      excludedItems: DiscoveryReviewMappers.stringList(json['excluded_items']),
      customerRequirements: DiscoveryReviewMappers.stringList(json['customer_requirements']),
      supportedCities: DiscoveryReviewMappers.extractCityCodes(json, provider),
      serviceModes: serviceModes.isNotEmpty ? serviceModes : const [ServiceExecutionModes.homeService],
      latitude: DiscoveryReviewMappers.doubleVal(provider['latitude'] ?? json['latitude'], fallback: DiscoveryReviewMappers.defaultLat),
      longitude: DiscoveryReviewMappers.doubleVal(provider['longitude'] ?? json['longitude'], fallback: DiscoveryReviewMappers.defaultLng),
      imageIconKey: resolvedMedia ?? inferIconKey(categoryName: catName, title: title, domainId: domainId),
      isActive: DiscoveryReviewMappers.str(json['status'], fallback: 'ACTIVE').toUpperCase() == 'ACTIVE',
      isFeatured: json['is_featured'] == true,
    );
  }

  /// Maps `:8004 /providers/{id}/services` payload into [ProviderStorefrontModel].
  static ProviderStorefrontModel mapProviderStorefront(Map<String, dynamic> data, {required String fallbackId}) {
    final profile = DiscoveryReviewMappers.asMap(data['provider_public_profile'] ?? data['provider'] ?? data);
    final name = DiscoveryReviewMappers.str(profile['store_name'] ?? profile['display_name'] ?? profile['name'], fallback: 'Mitra Resmi SERVIO');
    final city = DiscoveryReviewMappers.str(profile['city'] ?? profile['office_city'], fallback: 'Jakarta');
    final serviceArea = DiscoveryReviewMappers.asMap(profile['service_area']);
    final specialties = DiscoveryReviewMappers.stringList(profile['specialties']);
    final domains = DiscoveryReviewMappers.stringList(profile['domain_ids']);

    return ProviderStorefrontModel(
      id: DiscoveryReviewMappers.str(profile['organization_id'] ?? profile['id'], fallback: fallbackId),
      name: name, avatarInitials: DiscoveryReviewMappers.initials(name),
      cityCode: DiscoveryReviewMappers.str(profile['city_code'], fallback: DiscoveryReviewMappers.toCityCode(city)),
      city: city, address: DiscoveryReviewMappers.formatAddress(profile['address'], profile, fallback: city),
      operatingHours: DiscoveryReviewMappers.formatOperatingHours(profile['operational_hours']),
      isOpenNow: profile['is_open_now'] is bool ? profile['is_open_now'] as bool : true,
      isVerified: profile['is_verified'] is bool ? profile['is_verified'] as bool : true,
      rating: DiscoveryReviewMappers.doubleVal(profile['rating'] ?? profile['average_rating']),
      reviewCount: DiscoveryReviewMappers.intVal(profile['review_count'] ?? profile['total_reviews']),
      completedJobs: DiscoveryReviewMappers.intVal(profile['completed_jobs']),
      workRadiusKm: DiscoveryReviewMappers.doubleVal(serviceArea['coverageRadiusKm'] ?? serviceArea['radius_km'] ?? profile['work_radius_km'], fallback: 25.0),
      latitude: DiscoveryReviewMappers.doubleVal(profile['latitude'], fallback: DiscoveryReviewMappers.defaultLat),
      longitude: DiscoveryReviewMappers.doubleVal(profile['longitude'], fallback: DiscoveryReviewMappers.defaultLng),
      specialties: specialties.isNotEmpty ? specialties : const ['Layanan Terverifikasi'],
      phoneDisplay: DiscoveryReviewMappers.str(profile['phone_display'] ?? profile['phone']),
      description: DiscoveryReviewMappers.str(profile['public_description'] ?? profile['description'], fallback: 'Mitra penyedia jasa terverifikasi SERVIO.'),
      domainIds: domains.isNotEmpty ? domains : const ['repair'],
    );
  }

  /// Maps `:8003 /products` or `/products/{id}` JSON into [ProductItemModel].
  static ProductItemModel mapProduct(Map<String, dynamic> json, {required String productBaseUrl}) {
    final merchant = DiscoveryReviewMappers.asMap(json['merchant']);
    final category = DiscoveryReviewMappers.asMap(json['category']);
    final subcategory = DiscoveryReviewMappers.asMap(json['subcategory']);
    final displayPrice = DiscoveryReviewMappers.asMap(json['display_price']);
    final title = DiscoveryReviewMappers.str(json['name'] ?? json['title'], fallback: 'Produk Servio');
    final catName = DiscoveryReviewMappers.nullableStr(category['name'] ?? json['category_name']);
    final description = DiscoveryReviewMappers.str(json['description']);
    final domainId = inferDomainId(rawDomainId: DiscoveryReviewMappers.nullableStr(json['domain_id']), categoryName: catName, title: title, description: description);
    final fallbackIconKey = inferIconKey(categoryName: catName, title: title, domainId: domainId);
    final media = _mapProductMedia(json, title: title, productBaseUrl: productBaseUrl, fallbackIconKey: fallbackIconKey);
    final variants = _mapProductVariants(json, media: media, displayPrice: displayPrice);
    final warranty = DiscoveryReviewMappers.parseProductWarranty(json['warranty_policy'], json);

    return ProductItemModel(
      id: DiscoveryReviewMappers.str(json['id']), title: title,
      brandName: DiscoveryReviewMappers.str(json['brand_name'] ?? json['brand'], fallback: 'SERVIO'),
      categoryId: DiscoveryReviewMappers.str(category['id'] ?? json['category_id']),
      subcategoryId: DiscoveryReviewMappers.str(subcategory['id'] ?? json['subcategory_id']),
      merchantId: DiscoveryReviewMappers.str(merchant['organization_id'] ?? merchant['id'] ?? json['merchant_id']),
      merchantName: DiscoveryReviewMappers.str(merchant['store_name'] ?? merchant['name'] ?? json['merchant_name'], fallback: 'Toko Mitra SERVIO'),
      merchantCity: DiscoveryReviewMappers.str(merchant['city'] ?? json['merchant_city'], fallback: 'Jakarta'),
      description: description, specs: DiscoveryReviewMappers.parseSpecs(json['specs'] ?? json['specifications']),
      variants: variants, media: media, warrantyDays: warranty.days, warrantySummary: warranty.summary,
      rating: DiscoveryReviewMappers.doubleVal(json['rating'] ?? json['average_rating']),
      reviewCount: DiscoveryReviewMappers.intVal(json['review_count'] ?? json['total_reviews']),
      soldCount: DiscoveryReviewMappers.intVal(json['sold_count'] ?? json['total_sold']),
      maxDeliveryRadiusKm: DiscoveryReviewMappers.doubleVal(merchant['max_delivery_radius_km'] ?? json['max_delivery_radius_km'], fallback: 25.0),
      latitude: DiscoveryReviewMappers.doubleVal(merchant['latitude'] ?? json['latitude'], fallback: DiscoveryReviewMappers.defaultLat),
      longitude: DiscoveryReviewMappers.doubleVal(merchant['longitude'] ?? json['longitude'], fallback: DiscoveryReviewMappers.defaultLng),
      domainId: domainId, imageIconKey: fallbackIconKey, isFeatured: json['is_featured'] == true,
    );
  }

  /// Maps `:8003 /merchants/{id}/storefront` payload into [MerchantStorefrontModel].
  static MerchantStorefrontModel mapMerchantStorefront(Map<String, dynamic> data, {required String fallbackId}) {
    final m = DiscoveryReviewMappers.asMap(data['merchant'] ?? data);
    final name = DiscoveryReviewMappers.str(m['store_name'] ?? m['display_name'] ?? m['name'], fallback: 'Toko Mitra SERVIO');
    final city = DiscoveryReviewMappers.str(m['city'], fallback: 'Jakarta');
    final opStatus = DiscoveryReviewMappers.str(m['operational_status'], fallback: 'ACTIVE').toUpperCase();
    final bizStatus = DiscoveryReviewMappers.str(m['business_status'], fallback: 'ACTIVE').toUpperCase();

    return MerchantStorefrontModel(
      id: DiscoveryReviewMappers.str(m['organization_id'] ?? m['id'], fallback: fallbackId),
      name: name, avatarInitials: DiscoveryReviewMappers.initials(name),
      cityCode: DiscoveryReviewMappers.str(m['city_code'], fallback: DiscoveryReviewMappers.toCityCode(city)),
      city: city, address: DiscoveryReviewMappers.formatAddress(m['address'], m, fallback: city),
      operatingHours: DiscoveryReviewMappers.formatOperatingHours(m['operational_hours']),
      isOpenNow: m['is_open_now'] is bool ? m['is_open_now'] as bool : opStatus == 'ACTIVE',
      isVerified: m['is_verified'] is bool ? m['is_verified'] as bool : bizStatus == 'ACTIVE',
      deliveryEnabled: m['delivery_enabled'] is bool ? m['delivery_enabled'] as bool : true,
      rating: DiscoveryReviewMappers.doubleVal(m['rating'] ?? m['average_rating']),
      reviewCount: DiscoveryReviewMappers.intVal(m['review_count'] ?? m['total_reviews']),
      soldCount: DiscoveryReviewMappers.intVal(m['sold_count'] ?? m['total_sold']),
      maxDeliveryRadiusKm: DiscoveryReviewMappers.doubleVal(m['max_delivery_radius_km'], fallback: 25.0),
      latitude: DiscoveryReviewMappers.doubleVal(m['latitude'], fallback: DiscoveryReviewMappers.defaultLat),
      longitude: DiscoveryReviewMappers.doubleVal(m['longitude'], fallback: DiscoveryReviewMappers.defaultLng),
      brandSpecialties: DiscoveryReviewMappers.stringList(m['brand_specialties']),
      phoneDisplay: DiscoveryReviewMappers.str(m['phone_display'] ?? m['phone']),
      description: DiscoveryReviewMappers.str(m['public_description'] ?? m['description'], fallback: 'Merchant suku cadang & perlengkapan resmi SERVIO.'),
    );
  }

  static ReviewItemModel mapReview(Map<String, dynamic> json, {String? fallbackTargetId, String? fallbackBusinessId, String? afterSalesBaseUrl}) =>
      DiscoveryReviewMappers.mapReview(json, fallbackTargetId: fallbackTargetId, fallbackBusinessId: fallbackBusinessId, afterSalesBaseUrl: afterSalesBaseUrl);

  static RatingDistributionSummary mapRatingDistribution(Map<String, dynamic> json) =>
      DiscoveryReviewMappers.mapRatingDistribution(json);

  static Map<String, RatingSummaryEntry> mapBatchRatingsSummary(Map<String, dynamic> response) =>
      DiscoveryReviewMappers.mapBatchRatingsSummary(response);

  static DeliveryCheckResult mapDeliveryCheck(Map<String, dynamic> response, {required String fallbackMerchantOrgId}) =>
      DiscoveryReviewMappers.mapDeliveryCheck(response, fallbackMerchantOrgId: fallbackMerchantOrgId);

  static ServiceItemModel mergeServiceRating(ServiceItemModel s, RatingSummaryEntry? summary) =>
      DiscoveryReviewMappers.mergeServiceRating(s, summary);

  static ProductItemModel mergeProductRating(ProductItemModel p, RatingSummaryEntry? summary) =>
      DiscoveryReviewMappers.mergeProductRating(p, summary);

  static ProviderStorefrontModel mergeProviderRating(ProviderStorefrontModel p, RatingDistributionSummary? summary) =>
      DiscoveryReviewMappers.mergeProviderRating(p, summary);

  static MerchantStorefrontModel mergeMerchantRating(MerchantStorefrontModel m, RatingDistributionSummary? summary) =>
      DiscoveryReviewMappers.mergeMerchantRating(m, summary);

  static List<ProductMediaItem> _mapProductMedia(
    Map<String, dynamic> json, {
    required String title,
    required String productBaseUrl,
    required String fallbackIconKey,
  }) {
    final rawMedia = DiscoveryReviewMappers.asList(json['media']).isNotEmpty
        ? DiscoveryReviewMappers.asList(json['media'])
        : DiscoveryReviewMappers.asList(json['general_media']);
    final items = <ProductMediaItem>[];
    final seenUrls = <String>{};
    for (final entry in rawMedia) {
      final m = DiscoveryReviewMappers.asMap(entry);
      if (m.isEmpty) continue;
      final scope = DiscoveryReviewMappers.str(m['scope'], fallback: 'GENERAL').toUpperCase();
      final type = scope == 'VARIANT' ? ProductMediaType.variant : ProductMediaType.general;
      final resolvedUrl = ApiConfig.resolveMediaUrl(DiscoveryReviewMappers.nullableStr(m['url']), baseUrl: productBaseUrl) ?? fallbackIconKey;
      seenUrls.add(resolvedUrl);
      items.add(ProductMediaItem(
        urlOrKey: resolvedUrl, type: type, variantId: DiscoveryReviewMappers.nullableStr(m['variant_id']),
        caption: DiscoveryReviewMappers.str(m['caption'] ?? m['alt'], fallback: type == ProductMediaType.variant ? 'Foto Varian' : 'Foto Produk: $title'),
      ));
    }
    for (final vEntry in DiscoveryReviewMappers.asList(json['variants'])) {
      final v = DiscoveryReviewMappers.asMap(vEntry);
      final variantId = DiscoveryReviewMappers.nullableStr(v['id']);
      final variantName = DiscoveryReviewMappers.str(v['display_name'] ?? v['name'], fallback: 'Foto Varian');
      for (final mEntry in DiscoveryReviewMappers.asList(v['media'])) {
        final m = DiscoveryReviewMappers.asMap(mEntry);
        final resolvedUrl = ApiConfig.resolveMediaUrl(DiscoveryReviewMappers.nullableStr(m['url']), baseUrl: productBaseUrl);
        if (resolvedUrl != null && !seenUrls.contains(resolvedUrl)) {
          seenUrls.add(resolvedUrl);
          items.add(ProductMediaItem(
            urlOrKey: resolvedUrl,
            type: ProductMediaType.variant,
            variantId: variantId,
            caption: DiscoveryReviewMappers.str(m['caption'] ?? m['alt'], fallback: variantName),
          ));
        }
      }
    }
    if (items.isEmpty) {
      final primary = DiscoveryReviewMappers.asMap(json['primary_image']);
      final resolvedPrimary = ApiConfig.resolveMediaUrl(DiscoveryReviewMappers.nullableStr(primary['url']), baseUrl: productBaseUrl);
      items.add(ProductMediaItem(
        urlOrKey: resolvedPrimary ?? fallbackIconKey, type: ProductMediaType.general,
        caption: DiscoveryReviewMappers.str(primary['alt'], fallback: 'Foto Produk: $title'),
      ));
    }
    return List<ProductMediaItem>.unmodifiable(items);
  }

  static List<ProductVariantModel> _mapProductVariants(
    Map<String, dynamic> json, {
    required List<ProductMediaItem> media,
    required Map<String, dynamic> displayPrice,
  }) {
    final rawVariants = DiscoveryReviewMappers.asList(json['variants']);
    if (rawVariants.isNotEmpty) {
      return rawVariants.map((entry) {
        final v = DiscoveryReviewMappers.asMap(entry);
        final id = DiscoveryReviewMappers.str(v['id']);
        final mediaIdx = media.indexWhere((m) => m.variantId == id);
        final attrs = DiscoveryReviewMappers.asMap(v['attributes']);
        final compatList = DiscoveryReviewMappers.stringList(v['compatibilities']);
        final compat = compatList.isNotEmpty ? compatList : attrs.entries.map((e) => '${e.key}: ${e.value}').toList(growable: false);
        return ProductVariantModel(
          id: id, name: DiscoveryReviewMappers.str(v['display_name'] ?? v['name'], fallback: 'Varian Standar'),
          price: DiscoveryReviewMappers.intVal(v['price_idr'] ?? v['price']),
          stock: DiscoveryReviewMappers.intVal(v['stock_qty'] ?? v['stock']),
          sku: DiscoveryReviewMappers.str(v['sku'], fallback: id.isEmpty ? 'SKU' : id),
          imageIndex: mediaIdx >= 0 ? mediaIdx : 0, compatibilities: compat,
        );
      }).toList(growable: false);
    }
    final minPrice = DiscoveryReviewMappers.intVal(displayPrice['min'] ?? json['min_price']);
    final maxPrice = DiscoveryReviewMappers.intVal(displayPrice['max'] ?? json['max_price'], fallback: minPrice);
    final totalStock = DiscoveryReviewMappers.intVal(json['total_stock'], fallback: DiscoveryReviewMappers.str(json['availability']).toUpperCase() == 'IN_STOCK' ? 1 : 0);
    final baseId = DiscoveryReviewMappers.str(json['id'], fallback: 'prd');
    if (maxPrice > minPrice) {
      return [
        ProductVariantModel(id: '$baseId-min', name: 'Standar', price: minPrice, stock: totalStock, sku: baseId, imageIndex: 0, compatibilities: const []),
        ProductVariantModel(id: '$baseId-max', name: 'Varian Tertinggi', price: maxPrice, stock: 0, sku: baseId, imageIndex: 0, compatibilities: const []),
      ];
    }
    return [ProductVariantModel(id: '$baseId-std', name: 'Standar', price: minPrice, stock: totalStock, sku: baseId, imageIndex: 0, compatibilities: const [])];
  }
}
