import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/constants/app_constants.dart';
import 'package:servio_mobile/core/constants/indonesia_regions_mock.dart';
import 'package:servio_mobile/core/utils/distance_calculator.dart';
import 'package:servio_mobile/data/mock/mock_ai_diagnosis.dart';
import 'package:servio_mobile/data/mock/mock_categories_domains.dart';
import 'package:servio_mobile/data/mock/mock_products.dart';
import 'package:servio_mobile/data/mock/mock_providers_merchants.dart';
import 'package:servio_mobile/data/mock/mock_services.dart';
import 'package:servio_mobile/features/ai_diagnosis/models/ai_diagnosis_models.dart';
import 'package:servio_mobile/features/discovery/models/product_model.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';

void main() {
  group('MockCategoriesDomains', () {
    test('provides all 6 big domains with valid metadata and subcategories', () {
      const expectedIds = <String>[
        'repair',
        'home',
        'cleaning',
        'maintenance',
        'environment',
        'automotive',
      ];

      expect(MockCategoriesDomains.bigDomains.length, 6);
      for (final id in expectedIds) {
        final domain = MockCategoriesDomains.findDomainById(id);
        expect(domain, isNotNull, reason: 'Missing domain $id');
        expect(domain!.name, isNotEmpty);
        expect(domain.shortLabel, isNotEmpty);
        expect(domain.tagline, isNotEmpty);
        expect(domain.iconKey, isNotEmpty);

        final domainCategories = MockCategoriesDomains.categoriesForDomain(id);
        expect(
          domainCategories,
          isNotEmpty,
          reason: 'Domain $id must have categories',
        );
        for (final cat in domainCategories) {
          expect(
            MockCategoriesDomains.subcategoriesForCategory(cat.id),
            isNotEmpty,
            reason: 'Category ${cat.id} must have subcategories',
          );
        }
      }

      expect(MockCategoriesDomains.categoriesForMaster('JASA'), isNotEmpty);
      expect(MockCategoriesDomains.categoriesForMaster('PRODUK'), isNotEmpty);
      expect(MockCategoriesDomains.findDomainById('unknown'), isNull);
      expect(MockCategoriesDomains.findById('unknown'), isNull);
      expect(MockCategoriesDomains.findSubcategoryById('unknown'), isNull);
    });
  });

  group('MockServices & MockProvidersMerchants interconnectivity', () {
    test('covers all 6 domains and resolves providers, categories, and reviews', () {
      for (final domain in MockCategoriesDomains.bigDomains) {
        final services = MockServices.byDomain(domain.id);
        expect(
          services,
          isNotEmpty,
          reason: 'Domain ${domain.id} must have at least one service',
        );
      }

      final surveyTypes = <SurveyRequirement>{};
      final modesSeen = <String>{};

      for (final service in MockServices.all) {
        expect(MockServices.findById(service.id), isNotNull);
        expect(
          MockCategoriesDomains.findDomainById(service.domainId),
          isNotNull,
          reason: 'Invalid domainId on ${service.id}',
        );
        expect(
          MockCategoriesDomains.findById(service.categoryId),
          isNotNull,
          reason: 'Invalid categoryId on ${service.id}',
        );
        expect(
          MockCategoriesDomains.findSubcategoryById(service.subcategoryId),
          isNotNull,
          reason: 'Invalid subcategoryId on ${service.id}',
        );

        final provider = MockProvidersMerchants.findProviderById(
          service.providerId,
        );
        expect(
          provider,
          isNotNull,
          reason: 'Missing provider ${service.providerId} for ${service.id}',
        );
        expect(service.providerName, provider!.name);
        expect(service.sopSteps.length, greaterThanOrEqualTo(3));
        expect(service.includedItems, isNotEmpty);
        expect(service.supportedCities, isNotEmpty);
        expect(service.serviceModes, isNotEmpty);
        expect(service.minPrice, greaterThan(0));
        expect(service.maxPrice, greaterThanOrEqualTo(service.minPrice));

        for (final cityCode in service.supportedCities) {
          expect(
            IndonesiaRegionsMock.findCityByCode(cityCode),
            isNotNull,
            reason: 'Unknown cityCode $cityCode in ${service.id}',
          );
        }

        surveyTypes.add(service.surveyRequirement);
        modesSeen.addAll(service.serviceModes);

        final reviews = MockProvidersMerchants.reviewsForService(service.id);
        expect(
          reviews,
          isNotEmpty,
          reason: 'Expected verified reviews for service ${service.id}',
        );
        expect(
          MockProvidersMerchants.reviewsForBusiness(provider.id),
          isNotEmpty,
          reason: 'Expected business reviews for provider ${provider.id}',
        );
      }

      expect(surveyTypes, containsAll(SurveyRequirement.values));
      expect(
        modesSeen,
        containsAll(<String>[
          ServiceExecutionModes.homeService,
          ServiceExecutionModes.workshop,
        ]),
      );

      // Verify at least one service does not cover Jakarta Selatan (city coverage edge case)
      expect(
        MockServices.all.any((s) => !s.supportsCity('JKT-SELATAN')),
        isTrue,
      );
      expect(MockServices.search('AC'), isNotEmpty);
    });
  });

  group('MockProducts & out-of-range merchant coverage', () {
    test('every product has variants, general & variant media, merchant, and reviews', () {
      expect(MockProducts.all.length, greaterThanOrEqualTo(6));
      expect(MockProducts.availableBrands, isNotEmpty);

      for (final product in MockProducts.all) {
        expect(MockProducts.findById(product.id), isNotNull);
        expect(
          MockCategoriesDomains.findById(product.categoryId),
          isNotNull,
          reason: 'Invalid categoryId on ${product.id}',
        );
        expect(
          MockCategoriesDomains.findSubcategoryById(product.subcategoryId),
          isNotNull,
          reason: 'Invalid subcategoryId on ${product.id}',
        );

        final merchant = MockProvidersMerchants.findMerchantById(
          product.merchantId,
        );
        expect(
          merchant,
          isNotNull,
          reason: 'Missing merchant ${product.merchantId} for ${product.id}',
        );
        expect(product.merchantName, merchant!.name);
        expect(product.specs, isNotEmpty);
        expect(product.variants.length, greaterThanOrEqualTo(2));

        final hasGeneral = product.media.any(
          (m) => m.type == ProductMediaType.general,
        );
        final hasVariant = product.media.any(
          (m) => m.type == ProductMediaType.variant && m.variantId != null,
        );
        expect(hasGeneral, isTrue, reason: '${product.id} needs general media');
        expect(hasVariant, isTrue, reason: '${product.id} needs variant media');

        for (final variant in product.variants) {
          expect(variant.price, greaterThan(0));
          expect(variant.sku, isNotEmpty);
          expect(variant.compatibilities, isNotEmpty);
          expect(
            variant.imageIndex,
            inInclusiveRange(0, product.media.length - 1),
          );
          final linkedMedia = product.media[variant.imageIndex];
          expect(linkedMedia.type, ProductMediaType.variant);
          expect(linkedMedia.variantId, variant.id);
        }

        final reviews = MockProvidersMerchants.reviewsForProduct(product.id);
        expect(
          reviews,
          isNotEmpty,
          reason: 'Expected verified reviews for product ${product.id}',
        );
        expect(
          reviews.any((r) => r.replyText != null && r.replyText!.isNotEmpty),
          isTrue,
          reason: 'Expected merchant reply on ${product.id} reviews',
        );
        expect(
          MockProvidersMerchants.reviewsForBusiness(merchant.id),
          isNotEmpty,
        );
      }
    });

    test('includes out-of-range merchant exceeding 80 km from Jakarta Selatan', () {
      final jaksel = IndonesiaRegionsMock.findCityByCode('JKT-SELATAN')!;
      final outOfRangeMerchants = MockProvidersMerchants.merchants.where((m) {
        final distKm = DistanceCalculator.calculateKm(
          jaksel.latitude,
          jaksel.longitude,
          m.latitude,
          m.longitude,
        );
        return distKm > AppConstants.maxCoverageRadiusKm;
      }).toList();

      expect(outOfRangeMerchants, isNotEmpty);
      final outOfRangeProducts = MockProducts.byMerchant(
        outOfRangeMerchants.first.id,
      );
      expect(outOfRangeProducts, isNotEmpty);

      // Verify ProductItemModel computed getters & 2-way variant media mapping
      final filterAc = MockProducts.findById('prd-filter-ac')!;
      expect(filterAc.minPrice, 75000);
      expect(filterAc.maxPrice, 98000);
      expect(filterAc.totalStock, 24);
      expect(filterAc.hasStock, isTrue);
      expect(filterAc.hasWarranty, isTrue);
      expect(filterAc.mediaIndexForVariant('var-flt-std'), 1);
      expect(filterAc.mediaIndexForVariant('var-flt-lrg'), 2);
      expect(filterAc.mediaIndexForVariant('non-existent'), -1);

      final summary = MockProvidersMerchants.ratingSummaryForProduct(
        'prd-filter-ac',
      );
      expect(summary.totalCount, greaterThan(0));
      expect(summary.average, greaterThanOrEqualTo(4.0));

      final cuciAc = MockServices.findById('srv-cuci-ac')!;
      expect(MockProducts.relatedToService(cuciAc), isNotEmpty);
      expect(MockServices.byCategory('cat-rep-ac'), isNotEmpty);
      expect(MockServices.byProvider('prv-sejuk-jaya'), isNotEmpty);
    });
  });

  group('MockAiDiagnosis', () {
    test('analyzes symptoms deterministically and maps to valid catalog IDs', () {
      expect(MockAiDiagnosis.maxAttachmentsPerTurn, 8);
      expect(MockAiDiagnosis.quickSymptomChips.length, greaterThanOrEqualTo(4));

      final queries = <String>[
        'AC kamar netes air dan tidak dingin',
        'MCB listrik sering turun saat nyalakan pompa',
        'Kulkas 2 pintu atas dingin bawah tidak dingin',
        'Pipa air kamar mandi bocor rembes ke tembok',
        'Ban mobil kempes bocor halus dan butuh tune up',
        'Banyak rayap di lemari kayu dan sofa berdebu',
        'Keluhan umum peralatan rumah tangga',
      ];

      for (final query in queries) {
        final result = MockAiDiagnosis.analyzeSymptom(query);
        expect(result.deviceCategory, isNotEmpty);
        expect(result.summary, isNotEmpty);
        expect(result.causes, isNotEmpty);
        expect(result.solutions, isNotEmpty);
        expect(result.quickReplies, isNotEmpty);
        expect(
          result.recommendedServiceIds,
          isNotEmpty,
          reason: 'Expected service recommendations for "$query"',
        );
        expect(
          result.recommendedProductIds,
          isNotEmpty,
          reason: 'Expected product recommendations for "$query"',
        );

        for (final srvId in result.recommendedServiceIds) {
          expect(
            MockServices.findById(srvId),
            isNotNull,
            reason: 'AI recommended unknown service $srvId for "$query"',
          );
        }
        for (final prdId in result.recommendedProductIds) {
          expect(
            MockProducts.findById(prdId),
            isNotNull,
            reason: 'AI recommended unknown product $prdId for "$query"',
          );
        }
      }

      final electrical = MockAiDiagnosis.analyzeSymptom(
        'MCB listrik sering turun dan bau hangus',
        attachments: const [
          AiAttachmentItem(
            id: 'att-1',
            name: 'panel_mcb.jpg',
            type: AiAttachmentType.photo,
          ),
          AiAttachmentItem(
            id: 'att-2',
            name: 'video_frame_1.jpg',
            type: AiAttachmentType.videoKeyframe,
          ),
        ],
      );
      expect(electrical.urgency, AiDiagnosisUrgency.high);
      expect(electrical.safetyWarning, isNotNull);
      expect(electrical.safetyWarning, isNotEmpty);
      expect(electrical.summary, contains('2'));
    });
  });
}
