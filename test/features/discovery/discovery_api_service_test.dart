import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:servio_mobile/core/network/api_config.dart';
import 'package:servio_mobile/features/discovery/controllers/discovery_catalog_controller.dart';
import 'package:servio_mobile/features/discovery/models/product_model.dart';
import 'package:servio_mobile/features/discovery/models/service_model.dart';
import 'package:servio_mobile/features/discovery/services/discovery_api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ApiConfig AI & Media URLs', () {
    test('exposes webBaseUrl, aiBaseUrl, resolveServiceOrigin, and resolveMediaUrl', () {
      expect(
        ApiConfig.webBaseUrl,
        'http://${ApiConfig.defaultHost}:3000',
      );
      expect(
        ApiConfig.aiBaseUrl,
        'http://${ApiConfig.defaultHost}:3000/api/ai',
      );
      expect(
        ApiConfig.resolveServiceOrigin('http://10.0.2.2:8003/api/v1'),
        'http://10.0.2.2:8003',
      );
      expect(
        ApiConfig.resolveMediaUrl(
          '/api/v1/product-media/m-123',
          baseUrl: 'http://10.0.2.2:8003/api/v1',
        ),
        'http://10.0.2.2:8003/api/v1/product-media/m-123',
      );
      expect(
        ApiConfig.resolveMediaUrl(
          '/storage/avatars/mitra.jpg',
          baseUrl: 'http://127.0.0.1:8004/api/v1',
        ),
        'http://127.0.0.1:8004/storage/avatars/mitra.jpg',
      );
      expect(
        ApiConfig.resolveMediaUrl(
          'https://cdn.servio.id/img.png',
          baseUrl: 'http://127.0.0.1:8003/api/v1',
        ),
        'https://cdn.servio.id/img.png',
      );
      expect(
        ApiConfig.resolveMediaUrl(
          'freon_r32_main',
          baseUrl: 'http://127.0.0.1:8003/api/v1',
        ),
        'freon_r32_main',
      );
      expect(
        ApiConfig.resolveMediaUrl(null, baseUrl: 'http://127.0.0.1:8003/api/v1'),
        isNull,
      );
    });
  });

  group('DiscoveryApiService', () {
    test('parses :8002 category tree into domain buckets and subcategories', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.toString(), 'http://127.0.0.1:8002/api/v1/categories/tree');
        expect(request.headers.containsKey('X-Gateway-Key'), isFalse);
        return http.Response(
          jsonEncode({
            'success': true,
            'code': 'CATEGORY_TREE_LOADED',
            'data': [
              {
                'id': 'mst-jasa',
                'code': 'JASA',
                'name': 'Jasa',
                'categories': [
                  {
                    'id': 'cat-ac-1',
                    'master_code': 'JASA',
                    'name': 'Servis & Instalasi AC',
                    'description': 'Cuci AC dan isi freon',
                    'icon_name': 'fan',
                    'subcategories': [
                      {
                        'id': 'sub-ac-1',
                        'category_id': 'cat-ac-1',
                        'name': 'Cuci AC Split',
                        'description': 'Pembersihan unit indoor outdoor',
                      },
                    ],
                  },
                  {
                    'id': 'cat-plumb-1',
                    'master_code': 'JASA',
                    'name': 'Plumbing & Pipa Air',
                    'description': 'Perbaikan pipa bocor dan saluran',
                    'subcategories': [],
                  },
                  {
                    'id': 'cat-clean-1',
                    'master_code': 'JASA',
                    'name': 'Deep Cleaning Sofa & Karpet',
                    'description': 'Sanitasi rumah dan furnitur',
                    'subcategories': [],
                  },
                  {
                    'id': 'cat-maint-1',
                    'master_code': 'JASA',
                    'name': 'Kontrak Perawatan Berkala & Kuras Toren',
                    'description': 'Paket servis rutin',
                    'subcategories': [],
                  },
                  {
                    'id': 'cat-env-1',
                    'master_code': 'JASA',
                    'name': 'Anti Rayap & Pengendalian Hama',
                    'description': 'Pest control dan sterilisasi',
                    'subcategories': [],
                  },
                  {
                    'id': 'cat-auto-1',
                    'master_code': 'JASA',
                    'name': 'Tune Up & Servis Mobil',
                    'description': 'Ganti oli dan aki darurat',
                    'subcategories': [],
                  },
                ],
              },
              {
                'id': 'mst-prod',
                'code': 'PRODUK',
                'name': 'Produk',
                'categories': [
                  {
                    'id': 'cat-prod-1',
                    'master_code': 'PRODUK',
                    'name': 'Suku Cadang AC',
                    'description': 'Freon R32 dan filter',
                    'subcategories': [],
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final service = _createService(mockClient);
      final categories = await service.fetchCategoryTree();

      expect(categories.length, 7);
      expect(categories[0].domainId, 'repair');
      expect(categories[0].masterCode, 'JASA');
      expect(categories[0].subcategories.single.id, 'sub-ac-1');
      expect(categories[1].domainId, 'home');
      expect(categories[2].domainId, 'cleaning');
      expect(categories[3].domainId, 'maintenance');
      expect(categories[4].domainId, 'environment');
      expect(categories[5].domainId, 'automotive');
      expect(categories[6].masterCode, 'PRODUK');
      expect(categories[6].domainId, 'repair');
    });

    test('fetches :8004 services with GPS/city filters, resolves media URL, and merges :8008 ratings', () async {
      late Uri capturedServicesUri;
      late Uri capturedRatingsUri;

      final mockClient = MockClient((request) async {
        if (request.url.port == 8004 && request.url.path == '/api/v1/services') {
          capturedServicesUri = request.url;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'items': [
                  {
                    'id': 'srv-live-1',
                    'display_name': 'Cuci AC Split Pro',
                    'description': 'Cuci menyeluruh indoor outdoor',
                    'primary_media': {
                      'id': 'sm-1',
                      'url': '/api/v1/service-media/sm-1',
                    },
                    'pricing': {
                      'model': 'RANGE',
                      'min_price_idr': 85000,
                      'max_price_idr': 150000,
                    },
                    'survey_summary': {
                      'available': false,
                      'required': false,
                      'fee_model': 'FREE',
                      'fee_idr': 0,
                    },
                    'provider': {
                      'organization_id': 'prv-live-1',
                      'store_name': 'Sejuk Nusantara',
                      'office_city': 'Jakarta Selatan',
                      'latitude': -6.26,
                      'longitude': 106.81,
                    },
                    'category': {'id': 'cat-ac', 'name': 'Servis AC'},
                    'subcategory': {'id': 'sub-ac', 'name': 'Cuci AC'},
                    'duration': {'min': 1, 'max': 2, 'unit': 'HOUR'},
                    'warranty_config': {
                      'days': 30,
                      'name': 'Garansi Dingin 30 Hari',
                    },
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.url.port == 8008 &&
            request.url.path == '/api/v1/after-sales/catalog/ratings/summary') {
          capturedRatingsUri = request.url;
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'srv-live-1': {
                  'target_type': 'SERVICE',
                  'target_id': 'srv-live-1',
                  'total_reviews': 14,
                  'average_rating': 4.85,
                },
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final service = _createService(mockClient);
      final items = await service.fetchServices(
        search: 'cuci ac',
        lat: -6.25,
        lng: 106.80,
        cityCode: 'JKT-SELATAN',
        sort: 'price_asc',
      );

      expect(capturedServicesUri.queryParameters['search'], 'cuci ac');
      expect(capturedServicesUri.queryParameters['lat'], '-6.25');
      expect(capturedServicesUri.queryParameters['lng'], '106.8');
      expect(capturedServicesUri.queryParameters['city_code'], 'JKT-SELATAN');
      expect(capturedServicesUri.queryParameters['sort'], 'price_asc');
      expect(capturedRatingsUri.queryParameters['target_type'], 'SERVICE');
      expect(capturedRatingsUri.queryParameters['target_ids'], 'srv-live-1');

      expect(items.length, 1);
      final item = items.single;
      expect(item.id, 'srv-live-1');
      expect(item.title, 'Cuci AC Split Pro');
      expect(item.minPrice, 85000);
      expect(item.maxPrice, 150000);
      expect(item.surveyRequirement, SurveyRequirement.gratis);
      expect(item.rating, 4.85);
      expect(item.warrantyDays, 30);
      expect(
        item.imageIconKey,
        'http://127.0.0.1:8004/api/v1/service-media/sm-1',
      );
    });

    test('fetches :8003 products + variants + merchant storefront + :8008 ratings/reviews', () async {
      final mockClient = MockClient((request) async {
        if (request.url.port == 8003 && request.url.path == '/api/v1/products') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'prd-live-1',
                  'name': 'Freon R32 Kaleng',
                  'brand_name': 'Chemours',
                  'primary_image': {
                    'url': '/api/v1/product-media/pm-1',
                    'alt': 'Freon R32',
                  },
                  'display_price': {
                    'currency': 'IDR',
                    'kind': 'RANGE',
                    'min': 125000,
                    'max': 390000,
                  },
                  'total_stock': 18,
                  'availability': 'IN_STOCK',
                  'merchant': {
                    'organization_id': 'mrc-live-1',
                    'store_name': 'Sentra HVAC',
                    'city': 'Jakarta Selatan',
                    'latitude': -6.26,
                    'longitude': 106.82,
                  },
                  'category_id': 'cat-prod-ac',
                  'category_name': 'Suku Cadang AC',
                  'subcategory_id': 'sub-prod-freon',
                  'warranty_policy': 'Garansi segel 30 hari',
                },
              ],
            }),
            200,
          );
        }

        if (request.url.port == 8003 &&
            request.url.path == '/api/v1/products/prd-live-1') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'prd-live-1',
                'name': 'Freon R32 Kaleng',
                'description': 'Refrigeran murni untuk AC Inverter',
                'brand': 'Chemours',
                'category': {'id': 'cat-prod-ac', 'name': 'Suku Cadang AC'},
                'subcategory': {'id': 'sub-prod-freon', 'name': 'Freon'},
                'media': [
                  {
                    'id': 'pm-1',
                    'scope': 'GENERAL',
                    'variant_id': null,
                    'url': '/api/v1/product-media/pm-1',
                  },
                  {
                    'id': 'pm-2',
                    'scope': 'VARIANT',
                    'variant_id': 'var-1',
                    'url': '/api/v1/product-media/pm-2',
                  },
                ],
                'variants': [
                  {
                    'id': 'var-1',
                    'display_name': 'Kaleng 800g',
                    'price_idr': 125000,
                    'stock_qty': 12,
                    'attributes': {'Kemasan': '800g'},
                  },
                  {
                    'id': 'var-2',
                    'display_name': 'Tabung 3kg',
                    'price_idr': 390000,
                    'stock_qty': 6,
                  },
                ],
                'merchant': {
                  'organization_id': 'mrc-live-1',
                  'store_name': 'Sentra HVAC',
                  'city': 'Jakarta Selatan',
                },
                'related_products': [],
                'same_store_products': [],
              },
            }),
            200,
          );
        }

        if (request.url.port == 8003 &&
            request.url.path == '/api/v1/merchants/mrc-live-1/storefront') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'merchant': {
                  'organization_id': 'mrc-live-1',
                  'store_name': 'Sentra HVAC',
                  'city': 'Jakarta Selatan',
                  'street_address': 'Jl. Radio Dalam No. 1',
                  'operational_status': 'ACTIVE',
                },
                'products': [
                  {
                    'id': 'prd-live-1',
                    'name': 'Freon R32 Kaleng',
                    'brand_name': 'Chemours',
                    'primary_image': {'url': '/api/v1/product-media/pm-1'},
                    'display_price': {'min': 125000, 'max': 390000},
                    'total_stock': 18,
                    'merchant': {
                      'organization_id': 'mrc-live-1',
                      'store_name': 'Sentra HVAC',
                      'city': 'Jakarta Selatan',
                    },
                    'category_id': 'cat-prod-ac',
                    'subcategory_id': 'sub-prod-freon',
                  },
                ],
              },
            }),
            200,
          );
        }

        if (request.url.port == 8008 &&
            request.url.path == '/api/v1/after-sales/catalog/ratings/summary') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'prd-live-1': {
                  'target_type': 'PRODUCT',
                  'target_id': 'prd-live-1',
                  'total_reviews': 22,
                  'average_rating': 4.9,
                },
              },
            }),
            200,
          );
        }

        if (request.url.port == 8008 &&
            request.url.path ==
                '/api/v1/after-sales/catalog/products/prd-live-1/reviews') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'rev-1',
                  'rating': 5,
                  'review_text': 'Produk ori dan dingin mantap.',
                  'customer_display_name': 'Budi S.',
                  'ordered_at': '2026-11-12T10:00:00Z',
                  'submitted_at': '2026-11-13T11:00:00Z',
                  'reply': {'reply_text': 'Terima kasih Pak Budi!'},
                },
              ],
              'meta': {
                'summary': {
                  'total_reviews': 22,
                  'average_rating': 4.9,
                  'distribution': {'5': 20, '4': 2, '3': 0, '2': 0, '1': 0},
                },
              },
            }),
            200,
          );
        }

        if (request.url.port == 8008 &&
            request.url.path ==
                '/api/v1/after-sales/businesses/merchant/mrc-live-1/reputation') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'total_reviews': 45,
                'average_rating': 4.8,
                'distribution': {'5': 38, '4': 7, '3': 0, '2': 0, '1': 0},
              },
            }),
            200,
          );
        }

        if (request.url.port == 8008 &&
            request.url.path ==
                '/api/v1/after-sales/businesses/merchant/mrc-live-1/reviews') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': [
                {
                  'id': 'rev-m-1',
                  'rating': 5,
                  'text': 'Toko fast response.',
                  'customer_display_name': 'Sari W.',
                },
              ],
              'meta': {
                'summary': {
                  'total_reviews': 45,
                  'average_rating': 4.8,
                  'distribution': {'5': 38, '4': 7, '3': 0, '2': 0, '1': 0},
                },
              },
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final service = _createService(mockClient);

      final products = await service.fetchProducts(search: 'freon');
      expect(products.single.rating, 4.9);
      expect(products.single.reviewCount, 22);
      expect(products.single.minPrice, 125000);
      expect(products.single.maxPrice, 390000);
      expect(
        products.single.media.first.urlOrKey,
        'http://127.0.0.1:8003/api/v1/product-media/pm-1',
      );

      final detail = await service.fetchProductDetail('prd-live-1');
      expect(detail.product.variants.length, 2);
      expect(detail.product.variants.first.name, 'Kaleng 800g');
      expect(detail.product.variants.first.imageIndex, 1);
      expect(detail.product.media[1].type, ProductMediaType.variant);
      expect(
        detail.product.media[1].urlOrKey,
        'http://127.0.0.1:8003/api/v1/product-media/pm-2',
      );
      expect(detail.reviews.single.comment, 'Produk ori dan dingin mantap.');
      expect(detail.reviews.single.hasReply, isTrue);
      expect(detail.ratingSummary.average, 4.9);
      expect(detail.ratingSummary.starCounts[5], 20);

      final storefront = await service.fetchMerchantStorefront('mrc-live-1');
      expect(storefront.merchant.name, 'Sentra HVAC');
      expect(storefront.merchant.rating, 4.8);
      expect(storefront.merchant.reviewCount, 45);
      expect(storefront.products.length, 1);
      expect(storefront.reviews.single.authorName, 'Sari W.');
    });

    test('parses :8005 delivery-check response defensively', () async {
      final mockClient = MockClient((request) async {
        expect(
          request.url.path,
          '/api/v1/order-barang/delivery-check',
        );
        expect(request.url.queryParameters['merchant_org_id'], 'mrc-1');
        expect(request.url.queryParameters['dest_lat'], '-6.24');
        expect(request.url.queryParameters['dest_lng'], '106.8');
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'merchant_org_id': 'mrc-1',
              'is_enabled': true,
              'is_deliverable': false,
              'is_within_range': false,
              'distance_km': 32.5,
              'maximum_distance_km': 25,
              'reason': 'Jarak melebihi radius pengiriman toko.',
            },
          }),
          200,
        );
      });

      final service = _createService(mockClient);
      final delivery = await service.checkMerchantDelivery(
        'mrc-1',
        destLat: -6.24,
        destLng: 106.8,
      );

      expect(delivery.merchantOrgId, 'mrc-1');
      expect(delivery.isEnabled, isTrue);
      expect(delivery.isDeliverable, isFalse);
      expect(delivery.isWithinRange, isFalse);
      expect(delivery.distanceKm, 32.5);
      expect(delivery.maximumDistanceKm, 25.0);
      expect(delivery.reason, 'Jarak melebihi radius pengiriman toko.');
    });

    test('fetches :8004 service detail & provider storefront even when :8008 is unavailable', () async {
      final mockClient = MockClient((request) async {
        if (request.url.port == 8004 &&
            request.url.path == '/api/v1/services/srv-live-9') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'id': 'srv-live-9',
                'display_name': 'Instalasi Stopkontak',
                'description': 'Instalasi aman SNI',
                'gallery': [
                  {'id': 'sm-9', 'url': '/api/v1/service-media/sm-9'},
                ],
                'pricing': {'model': 'RANGE', 'min_price_idr': 110000, 'max_price_idr': 220000},
                'survey': {'requirement': 'OPTIONAL', 'fee_idr': 35000},
                'provider': {
                  'organization_id': 'prv-live-9',
                  'store_name': 'Kilat Teknik',
                  'office_city': 'Jakarta Barat',
                },
                'location': {'serviceable': true},
                'next_action': {'enabled': true, 'reason_code': 'ELIGIBLE'},
                'related_services': [],
                'other_provider_services': [],
              },
            }),
            200,
          );
        }
        if (request.url.port == 8004 &&
            request.url.path == '/api/v1/providers/prv-live-9/services') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'provider_public_profile': {
                  'organization_id': 'prv-live-9',
                  'store_name': 'Kilat Teknik',
                  'city': 'Jakarta Barat',
                },
                'items': [
                  {
                    'id': 'srv-live-9',
                    'display_name': 'Instalasi Stopkontak',
                    'pricing': {'min_price_idr': 110000, 'max_price_idr': 220000},
                  },
                ],
              },
            }),
            200,
          );
        }
        if (request.url.port == 8008) {
          return http.Response('After-sales offline', 503);
        }
        return http.Response('Not found', 404);
      });

      final service = _createService(mockClient);
      final detail = await service.fetchServiceDetail('srv-live-9');
      expect(detail.service.id, 'srv-live-9');
      expect(detail.service.surveyRequirement, SurveyRequirement.optional);
      expect(detail.galleryUrls, ['http://127.0.0.1:8004/api/v1/service-media/sm-9']);
      expect(detail.reviews, isEmpty);
      expect(detail.serviceable, isTrue);

      final storefront = await service.fetchProviderStorefront('prv-live-9');
      expect(storefront.provider.id, 'prv-live-9');
      expect(storefront.provider.name, 'Kilat Teknik');
      expect(storefront.services.single.id, 'srv-live-9');
    });

    test('handles PHP empty array [] from :8008 batch ratings summary', () async {
      final mockClient = MockClient((request) async {
        return http.Response(jsonEncode({'success': true, 'data': []}), 200);
      });

      final service = _createService(mockClient);
      final summary = await service.fetchRatingsSummary('PRODUCT', ['p1']);
      expect(summary, isEmpty);
    });
  });

  group('DiscoveryCatalogController', () {
    test('serves seeded mock data synchronously when useRemoteApi is false', () async {
      final controller = DiscoveryCatalogController(useRemoteApi: false);

      expect(controller.services, isNotEmpty);
      expect(controller.products, isNotEmpty);
      expect(controller.categories, isNotEmpty);
      expect(controller.findServiceById('srv-cuci-ac'), isNotNull);
      expect(controller.findProductById('prd-freon-r32'), isNotNull);
      expect(controller.reviewsForService('srv-cuci-ac'), isNotEmpty);

      await controller.loadInitialCatalog();
      expect(controller.errorMessage, isNull);
    });

    test('protects against out-of-order async filter responses with request sequence counters', () async {
      final slowCompleter = Completer<http.Response>();
      final fastCompleter = Completer<http.Response>();

      final mockClient = MockClient((request) async {
        final search = request.url.queryParameters['search'];
        if (request.url.port == 8004 && search == 'slow') {
          return slowCompleter.future;
        }
        if (request.url.port == 8004 && search == 'fast') {
          return fastCompleter.future;
        }
        return http.Response(jsonEncode({'success': true, 'data': {}}), 200);
      });

      final controller = DiscoveryCatalogController(
        apiService: _createService(mockClient),
        useRemoteApi: true,
      );

      final slowFuture = controller.loadServicesFiltered(search: 'slow');
      final fastFuture = controller.loadServicesFiltered(search: 'fast');

      fastCompleter.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {'id': 'srv-fast', 'display_name': 'Layanan Fast'},
              ],
            },
          }),
          200,
        ),
      );
      await fastFuture;
      expect(controller.services.map((s) => s.id), ['srv-fast']);

      slowCompleter.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {'id': 'srv-slow', 'display_name': 'Layanan Slow'},
              ],
            },
          }),
          200,
        ),
      );
      await slowFuture;
      expect(controller.services.map((s) => s.id), ['srv-fast']);
    });

    test('preserves mock fallback catalog when remote endpoints fail offline', () async {
      final mockClient = MockClient((request) async {
        return http.Response('Service Unavailable', 503);
      });

      final controller = DiscoveryCatalogController(
        apiService: _createService(mockClient),
        useRemoteApi: true,
      );

      await controller.loadInitialCatalog();

      expect(controller.isLoading, isFalse);
      expect(controller.errorMessage, isNotNull);
      expect(controller.services, isNotEmpty);
      expect(controller.products, isNotEmpty);
      expect(controller.findServiceById('srv-cuci-ac'), isNotNull);
      expect(controller.findProductById('prd-freon-r32'), isNotNull);
    });

    test('protects products filter against out-of-order responses and supports offline delivery fallback', () async {
      final slowCompleter = Completer<http.Response>();
      final fastCompleter = Completer<http.Response>();

      final mockClient = MockClient((request) async {
        if (request.url.port == 8003 && request.url.path == '/api/v1/products') {
          final search = request.url.queryParameters['search'];
          if (search == 'slow') return slowCompleter.future;
          if (search == 'fast') return fastCompleter.future;
        }
        return http.Response('Unavailable', 503);
      });

      final controller = DiscoveryCatalogController(
        apiService: _createService(mockClient),
        useRemoteApi: true,
      );

      final slowFuture = controller.loadProductsFiltered(search: 'slow');
      final fastFuture = controller.loadProductsFiltered(search: 'fast');

      fastCompleter.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'prd-fast',
                'name': 'Produk Fast',
                'display_price': {'min': 50000, 'max': 50000},
                'total_stock': 5,
              },
            ],
          }),
          200,
        ),
      );
      await fastFuture;
      expect(controller.products.map((p) => p.id), ['prd-fast']);

      slowCompleter.complete(
        http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 'prd-slow',
                'name': 'Produk Slow',
                'display_price': {'min': 90000, 'max': 90000},
                'total_stock': 5,
              },
            ],
          }),
          200,
        ),
      );
      await slowFuture;
      expect(controller.products.map((p) => p.id), ['prd-fast']);

      // Offline delivery check falls back cleanly to Haversine calculation for mock merchant
      final delivery = await controller.checkDelivery(
        'mrc-sentra-hvac',
        destLat: -6.2600,
        destLng: 106.8150,
      );
      expect(delivery, isNotNull);
      expect(delivery!.isDeliverable, isTrue);
      expect(delivery.isWithinRange, isTrue);
    });
  });
}

DiscoveryApiService _createService(http.Client client) {
  return DiscoveryApiService(
    httpClient: client,
    categoryBaseUrl: 'http://127.0.0.1:8002/api/v1',
    productBaseUrl: 'http://127.0.0.1:8003/api/v1',
    serviceBaseUrl: 'http://127.0.0.1:8004/api/v1',
    orderBarangBaseUrl: 'http://127.0.0.1:8005/api/v1',
    afterSalesBaseUrl: 'http://127.0.0.1:8008/api/v1',
  );
}
