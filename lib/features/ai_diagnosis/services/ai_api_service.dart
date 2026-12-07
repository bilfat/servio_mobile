import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/api_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../account/models/account_feature_models.dart';
import '../../discovery/models/product_model.dart';
import '../../discovery/models/service_model.dart';
import '../../discovery/services/discovery_review_mappers.dart';
import '../models/ai_diagnosis_models.dart';
import 'ai_response_mappers.dart';

/// Parsed response returned by `POST /api/ai/diagnose`.
class AiDiagnoseResult {
  const AiDiagnoseResult({
    required this.sessionId,
    this.messageId,
    this.fallbackNotice,
    this.aiProvider,
    required this.summary,
    required this.diagnosis,
    this.userMediaUrls = const [],
    this.embeddedServices = const [],
    this.embeddedProducts = const [],
  });

  final String sessionId;
  final String? messageId;
  final String? fallbackNotice;
  final String? aiProvider;
  final String summary;
  final AiStructuredDiagnosis diagnosis;
  final List<String> userMediaUrls;
  final List<ServiceItemModel> embeddedServices;
  final List<ProductItemModel> embeddedProducts;
}

/// Parsed response returned by `GET|POST /api/ai/recommendations`.
class SmartRecommendationsResult {
  const SmartRecommendationsResult({
    required this.providerMode,
    required this.items,
  });

  final String providerMode;
  final List<SmartRecommendationModel> items;
}

/// HTTP client for SERVIO Next.js AI Diagnosis & Smart Recommendations (`/api/ai/*`).
class AiApiService {
  AiApiService({
    http.Client? httpClient,
    TokenStorage? tokenStorage,
    String? aiBaseUrl,
    String? webBaseUrl,
    Duration timeout = const Duration(seconds: 25),
  }) : _client = ApiClient(
         httpClient: httpClient,
         tokenStorage: tokenStorage,
         timeout: timeout,
       ),
       _aiBaseUrl = _cleanBase(aiBaseUrl ?? ApiConfig.aiBaseUrl),
       _webBaseUrl = _cleanBase(
         webBaseUrl ??
             (aiBaseUrl != null
                 ? ApiConfig.resolveServiceOrigin(aiBaseUrl)
                 : ApiConfig.webBaseUrl),
       );

  final ApiClient _client;
  final String _aiBaseUrl;
  final String _webBaseUrl;

  static String _cleanBase(String url) =>
      url.trim().replaceFirst(RegExp(r'/+$'), '');

  /// Closes the underlying HTTP client when owned by this instance.
  void close() => _client.close();

  /// Submits a symptom message and optional attachments to `POST /api/ai/diagnose`.
  Future<AiDiagnoseResult> diagnose({
    String? sessionId,
    required String message,
    String? customerUserId,
    List<AiAttachmentItem> attachments = const [],
  }) async {
    final payload = <String, dynamic>{'message': message};
    if (sessionId != null && sessionId.trim().isNotEmpty) {
      payload['sessionId'] = sessionId.trim();
    }
    if (customerUserId != null && customerUserId.trim().isNotEmpty) {
      payload['customerUserId'] = customerUserId.trim();
    }
    if (attachments.isNotEmpty) {
      payload['attachments'] = attachments
          .map(
            (att) => <String, dynamic>{
              'id': att.id,
              'name': att.name,
              'mediaType': att.type == AiAttachmentType.videoKeyframe
                  ? 'VIDEO_KEYFRAME'
                  : 'IMAGE',
              if (att.mimeType != null && att.mimeType!.isNotEmpty)
                'mimeType': att.mimeType,
              if (att.base64Data != null && att.base64Data!.isNotEmpty)
                'base64Data': att.base64Data,
              if (att.frameTimestampSec != null)
                'frameTimestampSec': att.frameTimestampSec,
            },
          )
          .toList(growable: false);
    }

    final response = await _client.post(
      '$_aiBaseUrl/diagnose',
      body: payload,
      authenticated: true,
    );

    if (response['ok'] == false) {
      throw ApiException(
        statusCode: 500,
        code: DiscoveryReviewMappers.str(response['error'], fallback: 'AI_ERROR'),
        message: DiscoveryReviewMappers.str(
          response['message'],
          fallback: 'Gagal memproses diagnosa AI.',
        ),
      );
    }

    final resolvedSessionId = DiscoveryReviewMappers.str(
      response['sessionId'],
      fallback: sessionId?.trim() ?? '',
    );
    final userMsg = DiscoveryReviewMappers.asMap(response['userMessage']);
    final userMediaUrls = DiscoveryReviewMappers.asList(userMsg['media'])
        .map((m) => DiscoveryReviewMappers.asMap(m))
        .map(
          (m) => ApiConfig.resolveMediaUrl(
            DiscoveryReviewMappers.nullableStr(m['url']),
            baseUrl: _webBaseUrl,
          ),
        )
        .whereType<String>()
        .toList(growable: false);

    final assistantMsg = DiscoveryReviewMappers.asMap(
      response['assistantMessage'],
    );
    final structured = DiscoveryReviewMappers.asMap(
      assistantMsg['structuredResponse'] ?? response['structuredResponse'],
    );
    final summary = DiscoveryReviewMappers.str(
      structured['summary'] ?? assistantMsg['contentText'],
      fallback: 'Analisa AI selesai.',
    );

    final rawServices = DiscoveryReviewMappers.asList(
      structured['recommendedServices'],
    );
    final embeddedServices = rawServices
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => DiscoveryReviewMappers.str(m['id']).isNotEmpty)
        .map(
          (m) => AiResponseMappers.mapEmbeddedService(m, webBaseUrl: _webBaseUrl),
        )
        .toList(growable: false);

    final rawProducts = DiscoveryReviewMappers.asList(
      structured['recommendedProducts'],
    );
    final embeddedProducts = rawProducts
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => DiscoveryReviewMappers.str(m['id']).isNotEmpty)
        .map(
          (m) => AiResponseMappers.mapEmbeddedProduct(m, webBaseUrl: _webBaseUrl),
        )
        .toList(growable: false);

    final explicitPriceLabel = DiscoveryReviewMappers.nullableStr(
      structured['estimatedPriceLabel'],
    );
    final fallbackPriceLabel = rawServices.isNotEmpty
        ? DiscoveryReviewMappers.nullableStr(
            DiscoveryReviewMappers.asMap(rawServices.first)['estimatedCostLabel'],
          )
        : null;

    final diagnosis = AiStructuredDiagnosis(
      deviceCategory: DiscoveryReviewMappers.str(
        structured['deviceCategory'],
        fallback: 'Perangkat & Utilitas Rumah Tangga',
      ),
      urgency: AiResponseMappers.parseUrgency(structured['urgency']),
      summary: summary,
      causes: DiscoveryReviewMappers.stringList(structured['causes']),
      solutions: DiscoveryReviewMappers.stringList(structured['solutions']),
      safetyWarning: DiscoveryReviewMappers.nullableStr(
        structured['safetyWarning'],
      ),
      clarifyingQuestion: DiscoveryReviewMappers.nullableStr(
        structured['clarifyingQuestion'],
      ),
      quickReplies: DiscoveryReviewMappers.stringList(
        structured['quickReplies'],
      ),
      recommendedServiceIds: AiResponseMappers.mergeIds(
        explicitIds: DiscoveryReviewMappers.stringList(
          structured['recommendedServiceIds'],
        ),
        embeddedIds: embeddedServices.map((s) => s.id),
      ),
      recommendedProductIds: AiResponseMappers.mergeIds(
        explicitIds: DiscoveryReviewMappers.stringList(
          structured['recommendedProductIds'],
        ),
        embeddedIds: embeddedProducts.map((p) => p.id),
      ),
      estimatedPriceLabel: explicitPriceLabel ?? fallbackPriceLabel,
      embeddedServices: embeddedServices,
      embeddedProducts: embeddedProducts,
    );

    return AiDiagnoseResult(
      sessionId: resolvedSessionId,
      messageId: DiscoveryReviewMappers.nullableStr(assistantMsg['id']),
      fallbackNotice: DiscoveryReviewMappers.nullableStr(
        response['fallbackNotice'],
      ),
      aiProvider: DiscoveryReviewMappers.nullableStr(assistantMsg['aiProvider']),
      summary: summary,
      diagnosis: diagnosis,
      userMediaUrls: userMediaUrls,
      embeddedServices: embeddedServices,
      embeddedProducts: embeddedProducts,
    );
  }

  /// Sends thumbs feedback or conversion selection to `POST /api/ai/feedback`.
  Future<bool> sendFeedback({
    required String sessionId,
    String? messageId,
    AiFeedbackVote? feedback,
    String? selectedServiceId,
    String? selectedProductId,
  }) async {
    final feedbackValue = switch (feedback) {
      AiFeedbackVote.up => 'UP',
      AiFeedbackVote.down => 'DOWN',
      null => null,
    };

    final body = <String, dynamic>{
      'sessionId': sessionId,
      if (messageId != null && messageId.trim().isNotEmpty)
        'messageId': messageId.trim(),
      'feedback': feedbackValue,
      if (selectedServiceId != null && selectedServiceId.trim().isNotEmpty)
        'selectedServiceId': selectedServiceId.trim(),
      if (selectedProductId != null && selectedProductId.trim().isNotEmpty)
        'selectedProductId': selectedProductId.trim(),
    };

    final response = await _client.post(
      '$_aiBaseUrl/feedback',
      body: body,
      authenticated: true,
    );
    return response['ok'] == true;
  }

  /// Fetches personalized preventive recommendations along with provider mode metadata.
  Future<SmartRecommendationsResult> fetchRecommendationsResult({
    String? city,
    String? symptoms,
    List<String>? recentServiceIds,
    List<String>? recentProductIds,
    List<String>? favoriteTargetIds,
    int limit = 6,
  }) async {
    final hasExtraContext =
        (symptoms != null && symptoms.trim().isNotEmpty) ||
        recentServiceIds != null ||
        recentProductIds != null ||
        favoriteTargetIds != null;

    final Map<String, dynamic> response;
    if (hasExtraContext) {
      response = await _client.post(
        '$_aiBaseUrl/recommendations',
        body: <String, dynamic>{
          if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
          if (symptoms != null && symptoms.trim().isNotEmpty)
            'symptoms': symptoms.trim(),
          if (recentServiceIds != null) 'recentServiceIds': recentServiceIds,
          if (recentProductIds != null) 'recentProductIds': recentProductIds,
          if (favoriteTargetIds != null) 'favoriteTargetIds': favoriteTargetIds,
          'limit': limit,
        },
        authenticated: true,
      );
    } else {
      final query = <String, String>{'limit': '$limit'};
      if (city != null && city.trim().isNotEmpty) {
        query['city'] = city.trim();
      }
      response = await _client.get(
        '$_aiBaseUrl/recommendations',
        queryParameters: query,
        authenticated: true,
      );
    }

    if (response['ok'] == false) {
      throw ApiException(
        statusCode: 500,
        code: DiscoveryReviewMappers.str(
          response['error'],
          fallback: 'RECOMMENDATIONS_ERROR',
        ),
        message: DiscoveryReviewMappers.str(
          response['message'],
          fallback: 'Gagal memuat rekomendasi pintar.',
        ),
      );
    }

    final rawItems = DiscoveryReviewMappers.asList(response['items']);
    final items = rawItems
        .map((e) => DiscoveryReviewMappers.asMap(e))
        .where((m) => m.isNotEmpty)
        .map(SmartRecommendationModel.fromBackendJson)
        .where((item) => item.id.isNotEmpty)
        .toList(growable: false);

    return SmartRecommendationsResult(
      providerMode: DiscoveryReviewMappers.str(
        response['providerMode'],
        fallback: 'RULE_FALLBACK',
      ),
      items: items,
    );
  }

  /// Fetches personalized preventive recommendations as a flat model list.
  Future<List<SmartRecommendationModel>> fetchRecommendations({
    String? city,
    String? symptoms,
    List<String>? recentServiceIds,
    List<String>? recentProductIds,
    List<String>? favoriteTargetIds,
    int limit = 6,
  }) async {
    final result = await fetchRecommendationsResult(
      city: city,
      symptoms: symptoms,
      recentServiceIds: recentServiceIds,
      recentProductIds: recentProductIds,
      favoriteTargetIds: favoriteTargetIds,
      limit: limit,
    );
    return result.items;
  }

  /// Persists customer helpfulness feedback on a recommendation card.
  Future<bool> sendRecommendationFeedback({
    required String recommendationId,
    required bool isHelpful,
  }) async {
    final response = await _client.post(
      '$_aiBaseUrl/recommendations/feedback',
      body: <String, dynamic>{
        'recommendationId': recommendationId,
        'isHelpful': isHelpful,
      },
      authenticated: true,
    );
    return response['ok'] == true;
  }
}
