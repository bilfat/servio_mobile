import 'dart:convert';

import '../../../core/network/api_config.dart';
import '../models/product_model.dart';
import '../models/review_model.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';

/// Compact batch rating summary tuple returned by `:8008`.
typedef RatingSummaryEntry = ({double average, int count});

/// Delivery eligibility and radius check returned by `:8005 /order-barang/delivery-check`.
class DeliveryCheckResult {
  const DeliveryCheckResult({
    required this.merchantOrgId,
    required this.isEnabled,
    required this.isDeliverable,
    required this.isWithinRange,
    required this.distanceKm,
    required this.maximumDistanceKm,
    this.reason,
    this.storeName,
    this.originCity,
  });

  final String merchantOrgId;
  final bool isEnabled;
  final bool isDeliverable;
  final bool isWithinRange;
  final double? distanceKm;
  final double maximumDistanceKm;
  final String? reason;
  final String? storeName;
  final String? originCity;
}

/// Review, reputation, delivery-check mappers and shared defensive JSON parsers.
class DiscoveryReviewMappers {
  const DiscoveryReviewMappers._();

  static const Set<String> canonicalDomains = {
    'repair',
    'home',
    'cleaning',
    'maintenance',
    'environment',
    'automotive',
  };

  static const double defaultLat = -6.2088;
  static const double defaultLng = 106.8456;

  /// Maps category/service names into one of Servio's 6 canonical domains.
  static String inferDomainId({
    String? rawDomainId,
    String? categoryName,
    String? description,
    String? title,
  }) {
    final normalizedRaw = rawDomainId?.trim().toLowerCase() ?? '';
    if (canonicalDomains.contains(normalizedRaw)) {
      return normalizedRaw;
    }

    final text = '${categoryName ?? ''} ${title ?? ''} ${description ?? ''}'.toLowerCase();
    if (matchesAny(text, const ['otomotif', 'mobil', 'motor', 'oli', 'aki', 'ban', 'tune up', 'bengkel'])) {
      return 'automotive';
    }
    if (matchesAny(text, const ['hama', 'rayap', 'pest', 'fogging', 'lingkungan', 'steril', 'disinfeksi'])) {
      return 'environment';
    }
    if (matchesAny(text, const ['clean', 'bersih', 'sanitasi', 'sofa', 'kasur', 'karpet', 'gorden', 'tungau'])) {
      return 'cleaning';
    }
    if (matchesAny(text, const ['perawatan', 'maintenance', 'berkala', 'kontrak', 'rutin', 'toren', 'filter air'])) {
      return 'maintenance';
    }
    if (matchesAny(text, const [
          'elektronik', 'pendingin', 'freon', 'kulkas', 'freezer',
          'mesin cuci', 'pcb', 'kelistrikan', 'listrik', 'mcb', 'korslet', 'kompresor',
        ]) ||
        RegExp(r'\bac\b').hasMatch(text)) {
      return 'repair';
    }
    if (matchesAny(text, const [
      'plumbing', 'pipa', 'bocor', 'saluran', 'mampet', 'cat ', 'renovasi',
      'atap', 'bangunan', 'rumah', 'kran', 'keramik', 'pompa air',
    ])) {
      return 'home';
    }
    return 'repair';
  }

  /// Maps backend icon hints or keywords to supported [CatalogHeroVisual] keys.
  static String inferIconKey({
    String? rawIconName,
    String? categoryName,
    String? title,
    String? domainId,
  }) {
    final raw = rawIconName?.trim() ?? '';
    if (raw.isNotEmpty) return raw;
    final text = '${categoryName ?? ''} ${title ?? ''}'.toLowerCase();
    if (matchesAny(text, const ['freon', 'refrigeran'])) return 'thermometerCold';
    if (matchesAny(text, const ['ac', 'pendingin', 'hvac'])) return 'fan';
    if (matchesAny(text, const ['kulkas', 'freezer'])) return 'snowflake';
    if (matchesAny(text, const ['mesin cuci'])) return 'washingMachine';
    if (matchesAny(text, const ['pcb', 'modul', 'sensor'])) return 'cpu';
    if (matchesAny(text, const ['listrik', 'mcb', 'korslet', 'daya'])) return 'lightning';
    if (matchesAny(text, const ['pipa', 'plumbing', 'air', 'kran', 'oli'])) return 'drop';
    if (matchesAny(text, const ['cat ', 'dinding'])) return 'paintRoller';
    if (matchesAny(text, const ['clean', 'bersih'])) return 'broom';
    if (matchesAny(text, const ['sofa', 'kasur', 'karpet'])) return 'armchair';
    if (matchesAny(text, const ['hama', 'rayap', 'pest'])) return 'bug';
    if (matchesAny(text, const ['steril', 'garansi'])) return 'shieldCheck';
    if (matchesAny(text, const ['mobil', 'motor', 'ban', 'aki', 'otomotif'])) return 'car';
    if (matchesAny(text, const ['perawatan', 'maintenance'])) return 'gearSix';
    return switch (domainId) {
      'home' => 'houseLine',
      'cleaning' => 'broom',
      'maintenance' => 'gearSix',
      'environment' => 'treeEvergreen',
      'automotive' => 'car',
      _ => 'wrench',
    };
  }

  /// Maps `:8008` review entry JSON into [ReviewItemModel].
  static ReviewItemModel mapReview(
    Map<String, dynamic> json, {
    String? fallbackTargetId,
    String? fallbackBusinessId,
    String? afterSalesBaseUrl,
  }) {
    final reply = asMap(json['reply']);
    final replyText = nullableStr(reply['reply_text'] ?? reply['text'] ?? json['reply_text']);
    final photoKeys = asList(json['media_refs'])
        .map((item) {
          final raw = item is Map ? nullableStr(item['url']) : nullableStr(item);
          if (raw == null) return '';
          if (afterSalesBaseUrl != null && afterSalesBaseUrl.isNotEmpty) {
            return ApiConfig.resolveMediaUrl(raw, baseUrl: afterSalesBaseUrl) ?? raw;
          }
          return raw;
        })
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    return ReviewItemModel(
      id: str(json['id']),
      authorName: str(json['customer_display_name'] ?? json['author_name'], fallback: 'Pelanggan Terverifikasi'),
      rating: intVal(json['rating'], fallback: 5).clamp(1, 5),
      comment: str(json['review_text'] ?? json['text'] ?? json['comment']),
      orderDateLabel: _formatIsoDateLabel(nullableStr(json['ordered_at']), fallback: str(json['order_date_label'], fallback: '-')),
      reviewDateLabel: _formatIsoDateLabel(nullableStr(json['submitted_at'] ?? json['created_at']), fallback: str(json['review_date_label'], fallback: '-')),
      replyText: replyText,
      replyAuthor: replyText != null ? str(reply['author_name'] ?? json['reply_author'], fallback: 'Mitra SERVIO') : null,
      targetId: nullableStr(json['target_id']) ?? fallbackTargetId,
      businessId: nullableStr(json['owner_org_id'] ?? json['business_id']) ?? fallbackBusinessId,
      photoKeys: photoKeys,
    );
  }

  /// Maps `:8008` reputation/summary map into [RatingDistributionSummary].
  static RatingDistributionSummary mapRatingDistribution(Map<String, dynamic> json) {
    final rawDist = json['distribution'] ?? json['rating_distribution'];
    final distMap = rawDist is Map ? rawDist : const {};
    return RatingDistributionSummary(
      average: doubleVal(json['average_rating'] ?? json['average']),
      totalCount: intVal(json['total_reviews'] ?? json['total_count']),
      starCounts: {
        for (var star = 5; star >= 1; star--) star: intVal(distMap['$star'] ?? distMap[star]),
      },
    );
  }

  /// Maps `:8008 /catalog/ratings/summary` into `{ targetId: (average, count) }`.
  static Map<String, RatingSummaryEntry> mapBatchRatingsSummary(Map<String, dynamic> response) {
    final rawData = response['data'];
    if (rawData is! Map) return const {};
    final parsed = <String, RatingSummaryEntry>{};
    rawData.forEach((key, value) {
      final map = asMap(value);
      if (map.isNotEmpty) {
        parsed[key.toString()] = (
          average: doubleVal(map['average_rating']),
          count: intVal(map['total_reviews']),
        );
      }
    });
    return Map<String, RatingSummaryEntry>.unmodifiable(parsed);
  }

  /// Maps `:8005 /order-barang/delivery-check` into [DeliveryCheckResult].
  static DeliveryCheckResult mapDeliveryCheck(
    Map<String, dynamic> response, {
    required String fallbackMerchantOrgId,
  }) {
    final data = asMap(response['data'] ?? response);
    return DeliveryCheckResult(
      merchantOrgId: str(data['merchant_org_id'], fallback: fallbackMerchantOrgId),
      isEnabled: data['is_enabled'] is bool ? data['is_enabled'] as bool : true,
      isDeliverable: data['is_deliverable'] is bool ? data['is_deliverable'] as bool : true,
      isWithinRange: data['is_within_range'] is bool ? data['is_within_range'] as bool : true,
      distanceKm: data['distance_km'] is num ? (data['distance_km'] as num).toDouble() : null,
      maximumDistanceKm: doubleVal(data['maximum_distance_km'], fallback: 25.0),
      reason: nullableStr(data['reason']),
      storeName: nullableStr(data['store_name']),
      originCity: nullableStr(data['origin_city']),
    );
  }

  static ServiceItemModel mergeServiceRating(ServiceItemModel s, RatingSummaryEntry? summary) {
    if (summary == null || summary.count <= 0) return s;
    return ServiceItemModel(
      id: s.id, categoryId: s.categoryId, subcategoryId: s.subcategoryId, domainId: s.domainId,
      title: s.title, description: s.description, providerId: s.providerId,
      providerName: s.providerName, providerCity: s.providerCity, minPrice: s.minPrice,
      maxPrice: s.maxPrice, surveyFee: s.surveyFee, surveyRequirement: s.surveyRequirement,
      durationLabel: s.durationLabel, rating: summary.average, completedJobs: s.completedJobs,
      warrantyDays: s.warrantyDays, warrantyName: s.warrantyName, warrantyCoverage: s.warrantyCoverage,
      warrantyExclusions: s.warrantyExclusions, warrantyTerms: s.warrantyTerms,
      sopSteps: s.sopSteps, includedItems: s.includedItems, excludedItems: s.excludedItems,
      customerRequirements: s.customerRequirements, supportedCities: s.supportedCities,
      serviceModes: s.serviceModes, latitude: s.latitude, longitude: s.longitude,
      imageIconKey: s.imageIconKey, isActive: s.isActive, isFeatured: s.isFeatured,
    );
  }

  static ProductItemModel mergeProductRating(ProductItemModel p, RatingSummaryEntry? summary) {
    if (summary == null || summary.count <= 0) return p;
    return ProductItemModel(
      id: p.id, title: p.title, brandName: p.brandName, categoryId: p.categoryId,
      subcategoryId: p.subcategoryId, merchantId: p.merchantId, merchantName: p.merchantName,
      merchantCity: p.merchantCity, description: p.description, specs: p.specs,
      variants: p.variants, media: p.media, warrantyDays: p.warrantyDays,
      warrantySummary: p.warrantySummary, rating: summary.average, reviewCount: summary.count,
      soldCount: p.soldCount, maxDeliveryRadiusKm: p.maxDeliveryRadiusKm,
      latitude: p.latitude, longitude: p.longitude, domainId: p.domainId,
      imageIconKey: p.imageIconKey, isFeatured: p.isFeatured,
    );
  }

  static ProviderStorefrontModel mergeProviderRating(
    ProviderStorefrontModel p,
    RatingDistributionSummary? summary,
  ) {
    if (summary == null || summary.totalCount <= 0) return p;
    return ProviderStorefrontModel(
      id: p.id, name: p.name, avatarInitials: p.avatarInitials, cityCode: p.cityCode,
      city: p.city, address: p.address, operatingHours: p.operatingHours,
      isOpenNow: p.isOpenNow, isVerified: p.isVerified, rating: summary.average,
      reviewCount: summary.totalCount, completedJobs: p.completedJobs,
      workRadiusKm: p.workRadiusKm, latitude: p.latitude, longitude: p.longitude,
      specialties: p.specialties, phoneDisplay: p.phoneDisplay,
      description: p.description, domainIds: p.domainIds,
    );
  }

  static MerchantStorefrontModel mergeMerchantRating(
    MerchantStorefrontModel m,
    RatingDistributionSummary? summary,
  ) {
    if (summary == null || summary.totalCount <= 0) return m;
    return MerchantStorefrontModel(
      id: m.id, name: m.name, avatarInitials: m.avatarInitials, cityCode: m.cityCode,
      city: m.city, address: m.address, operatingHours: m.operatingHours,
      isOpenNow: m.isOpenNow, isVerified: m.isVerified, deliveryEnabled: m.deliveryEnabled,
      rating: summary.average, reviewCount: summary.totalCount, soldCount: m.soldCount,
      maxDeliveryRadiusKm: m.maxDeliveryRadiusKm, latitude: m.latitude,
      longitude: m.longitude, brandSpecialties: m.brandSpecialties,
      phoneDisplay: m.phoneDisplay, description: m.description,
    );
  }

  static String formatOperatingHours(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    if (raw is Map) {
      final open = nullableStr(raw['open'] ?? raw['open_time']);
      final close = nullableStr(raw['close'] ?? raw['close_time']);
      if (open != null && close != null) return '$open - $close WIB';
    }
    return '08:00 - 18:00 WIB';
  }

  static String _formatIsoDateLabel(String? raw, {required String fallback}) {
    if (raw == null || raw.trim().isEmpty) return fallback;
    final dt = DateTime.tryParse(raw.trim());
    if (dt == null) return raw.trim();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'SV';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  static String toCityCode(String city) => city.trim().toUpperCase().replaceAll(' ', '-');
  static bool matchesAny(String text, List<String> keywords) => keywords.any(text.contains);
  static Map<String, dynamic> asMap(Object? v) => v is Map<String, dynamic> ? v : (v is Map ? Map<String, dynamic>.from(v) : const {});
  static List<dynamic> asList(Object? v) => v is List ? v : const [];

  /// Parses either a [Map] or a JSON-encoded string object safely.
  static Map<String, dynamic> parseJsonMap(Object? raw) {
    if (raw is Map) return asMap(raw);
    if (raw is String) {
      final trimmed = raw.trim();
      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        try {
          return asMap(jsonDecode(trimmed));
        } catch (_) {
          return const {};
        }
      }
    }
    return const {};
  }

  /// Formats either a plain string or nested address object into a readable line.
  static String formatAddress(
    dynamic raw,
    Map<String, dynamic> fallbackParent, {
    String fallback = 'Jakarta',
  }) {
    final direct = raw is String ? nullableStr(raw) : null;
    if (direct != null) return direct;

    final map = raw is Map ? asMap(raw) : fallbackParent;
    final parts = <String>[];
    void addPart(Object? value) {
      if (value is Map) return;
      final s = nullableStr(value);
      if (s != null && !parts.contains(s)) parts.add(s);
    }

    addPart(map['street_address'] ?? map['streetAddress'] ?? map['address_line'] ?? map['address']);
    addPart(map['district']);
    addPart(map['city'] ?? map['office_city']);
    addPart(map['province']);
    addPart(map['postal_code'] ?? map['postalCode']);
    if (parts.isNotEmpty) return parts.join(', ');

    final parentLine = nullableStr(fallbackParent['street_address'] ?? fallbackParent['address_line']);
    return parentLine ?? fallback;
  }
  static List<String> stringList(Object? v) => v is List ? v.map((e) => e?.toString().trim() ?? '').where((e) => e.isNotEmpty).toList(growable: false) : const [];
  static String str(Object? v, {String fallback = ''}) => nullableStr(v) ?? fallback;
  static String? nullableStr(Object? v) { final s = v?.toString().trim(); return (s == null || s.isEmpty) ? null : s; }
  static int intVal(Object? v, {int fallback = 0}) => v is int ? v : (v is num ? v.toInt() : (v is String ? int.tryParse(v.trim()) ?? fallback : fallback));
  static double doubleVal(Object? v, {double fallback = 0.0}) => v is double ? v : (v is num ? v.toDouble() : (v is String ? double.tryParse(v.trim()) ?? fallback : fallback));

  static SurveyRequirement parseSurveyRequirement(Map<String, dynamic> survey, Map<String, dynamic> root, int surveyFee) {
    final req = str(survey['requirement'] ?? root['survey_requirement']).toUpperCase();
    if (survey['required'] == true || req == 'REQUIRED') return SurveyRequirement.required;
    if (req == 'OPTIONAL') return SurveyRequirement.optional;
    final feeModel = str(survey['fee_model']).toUpperCase();
    return (feeModel == 'FREE' || surveyFee <= 0) ? SurveyRequirement.gratis : SurveyRequirement.optional;
  }

  static ({int days, String summary}) parseProductWarranty(Object? rawPolicy, Map<String, dynamic> json) {
    if (rawPolicy is Map) {
      final m = asMap(rawPolicy);
      return (days: intVal(m['days'] ?? m['duration_days'] ?? json['warranty_days']), summary: str(m['summary'] ?? m['description'] ?? m['name']));
    }
    return (days: intVal(json['warranty_days']), summary: str(rawPolicy));
  }

  static Map<String, String> parseSpecs(Object? raw) {
    if (raw is! Map) return const {};
    return {for (final e in raw.entries) if (e.value != null) e.key.toString(): e.value.toString()};
  }

  static List<String> extractCityCodes(Map<String, dynamic> json, Map<String, dynamic> provider) {
    final out = <String>[];
    final serviceArea = asMap(provider['service_area']);
    final location = asMap(json['location']);
    final source = asList(json['coverage_cities']).isNotEmpty ? asList(json['coverage_cities']) : asList(serviceArea['serviceAreas']);
    for (final entry in source) {
      if (entry is String && entry.trim().isNotEmpty) {
        out.add(entry.trim().toUpperCase());
      } else if (entry is Map) {
        final code = nullableStr(entry['code'] ?? entry['city_code']);
        if (code != null) out.add(code.toUpperCase());
      }
    }
    for (final candidate in [serviceArea['selected_city_code'], location['selected_city_code']]) {
      final code = nullableStr(candidate)?.toUpperCase();
      if (code != null && !out.contains(code)) out.add(code);
    }
    return out;
  }

  static String formatDuration(Map<String, dynamic> duration) {
    final explicit = nullableStr(duration['label']);
    if (explicit != null) return explicit;
    final min = intVal(duration['min']);
    final max = intVal(duration['max']);
    final unit = switch (str(duration['unit'], fallback: 'HOUR').toUpperCase()) { 'MINUTE' || 'MINUTES' => 'Menit', 'DAY' || 'DAYS' => 'Hari', _ => 'Jam' };
    if (min > 0 && max > min) return '$min - $max $unit';
    if (min > 0) return '$min $unit';
    if (max > 0) return '$max $unit';
    return '1 - 2 Jam';
  }
}
