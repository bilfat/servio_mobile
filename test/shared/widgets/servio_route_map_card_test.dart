import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:servio_mobile/core/theme/app_theme.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/shared/services/osrm_route_service.dart';
import 'package:servio_mobile/shared/widgets/floating_toast.dart';
import 'package:servio_mobile/shared/widgets/servio_route_map_card.dart';

class _MemoryTestTileProvider extends TileProvider {
  _MemoryTestTileProvider() : super(headers: <String, String>{});

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) {
    return MemoryImage(TileProvider.transparentImage);
  }
}

void main() {
  const origin = LatLng(-6.2615, 106.8106);
  const destination = LatLng(-6.2750, 106.8250);

  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
    ServioRouteMapCard.debugTileProvider = _MemoryTestTileProvider();
    ServioRouteMapCard.debugRouteFetcher = (from, to) async => OsrmRouteResult(
          points: <LatLng>[
            from,
            const LatLng(-6.2680, 106.8180),
            to,
          ],
          distanceKm: 2.6,
          durationMinutes: 9,
          isFallbackStraightLine: false,
        );
  });

  tearDown(() {
    ServioRouteMapCard.debugTileProvider = null;
    ServioRouteMapCard.debugRouteFetcher = null;
    FloatingToast.dismiss();
  });

  group('OsrmRouteService', () {
    test('parses valid OSRM GeoJSON route into LatLng polyline, km, and minutes', () async {
      final client = MockClient((req) async {
        expect(req.url.host, 'router.project-osrm.org');
        expect(req.url.queryParameters['overview'], 'full');
        expect(req.url.queryParameters['geometries'], 'geojson');
        return http.Response(
          jsonEncode(<String, dynamic>{
            'code': 'Ok',
            'routes': <Map<String, dynamic>>[
              <String, dynamic>{
                'distance': 3420.0,
                'duration': 510.0,
                'geometry': <String, dynamic>{
                  'type': 'LineString',
                  'coordinates': <List<double>>[
                    <double>[106.8106, -6.2615],
                    <double>[106.8180, -6.2680],
                    <double>[106.8250, -6.2750],
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final result = await OsrmRouteService.fetchRoute(
        origin: origin,
        destination: destination,
        client: client,
      );

      expect(result.isFallbackStraightLine, isFalse);
      expect(result.points, hasLength(3));
      expect(result.points[0].latitude, closeTo(-6.2615, 0.0001));
      expect(result.points[0].longitude, closeTo(106.8106, 0.0001));
      expect(result.points[1].latitude, closeTo(-6.2680, 0.0001));
      expect(result.distanceKm, closeTo(3.42, 0.01));
      expect(result.durationMinutes, 9);
    });

    test('falls back to straight line + Haversine on HTTP 500 or timeout', () async {
      final serverErrorClient = MockClient(
        (_) async => http.Response('Internal Server Error', 500),
      );
      final errorFallback = await OsrmRouteService.fetchRoute(
        origin: origin,
        destination: destination,
        client: serverErrorClient,
      );

      expect(errorFallback.isFallbackStraightLine, isTrue);
      expect(errorFallback.points, equals(<LatLng>[origin, destination]));
      expect(errorFallback.distanceKm, greaterThan(1.5));
      expect(errorFallback.durationMinutes, greaterThanOrEqualTo(1));

      final throwingClient = MockClient(
        (_) => Future<http.Response>.error(TimeoutException('OSRM timeout')),
      );
      final timeoutFallback = await OsrmRouteService.fetchRoute(
        origin: origin,
        destination: destination,
        client: throwingClient,
      );

      expect(timeoutFallback.isFallbackStraightLine, isTrue);
      expect(timeoutFallback.points, equals(<LatLng>[origin, destination]));
    });
  });

  group('ServioRouteMapCard', () {
    Widget buildCard({
      bool isFallback = false,
      Future<bool> Function(Uri)? urlLauncher,
      ThemeData? theme,
      double width = 390,
      double textScale = 1.0,
    }) {
      if (isFallback) {
        ServioRouteMapCard.debugRouteFetcher = (from, to) async =>
            OsrmRouteService.fallbackRoute(origin: from, destination: to);
      }

      return MediaQuery(
        data: MediaQueryData(
          size: Size(width, 844),
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp(
          theme: theme ?? AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ServioRouteMapCard(
                origin: origin,
                destination: destination,
                trackingStatus: TrackingStatus.departed,
                originLabel: 'Sejuk Jaya Teknik',
                destinationLabel: 'Jl. Kemang Selatan VIII No. 22',
                workerName: 'Teknisi Hendra',
                lastUpdatedLabel: '13:18 WIB',
                urlLauncher: urlLauncher,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'renders FlutterMap, PolylineLayer, MarkerLayer, stats, and launches Google Maps URI',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        Uri? launchedUri;
        await tester.pumpWidget(
          buildCard(
            urlLauncher: (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.byType(PolylineLayer), findsOneWidget);
        expect(find.byType(MarkerLayer), findsOneWidget);
        expect(find.textContaining('Teknisi Sedang OTW'), findsOneWidget);
        expect(find.textContaining('Update: 13:18 WIB'), findsOneWidget);
        expect(find.textContaining('Jarak: 2.6 km'), findsOneWidget);
        expect(find.textContaining('Estimasi: 9 menit'), findsOneWidget);
        expect(find.textContaining('Rute perkiraan'), findsNothing);

        final gmapsBtn = find.byKey(const Key('servio_open_gmaps_btn'));
        expect(gmapsBtn, findsOneWidget);
        await tester.ensureVisible(gmapsBtn);
        await tester.tap(gmapsBtn);
        await tester.pumpAndSettle();

        expect(launchedUri, isNotNull);
        expect(launchedUri.toString(), contains('google.com/maps/dir/'));
        expect(launchedUri.toString(), contains('-6.275'));
        expect(launchedUri.toString(), contains('106.825'));
      },
    );

    testWidgets(
      'displays straight-line fallback caption when OSRM falls back and has zero overflow at 360px 1.3x dark',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          buildCard(
            isFallback: true,
            theme: AppTheme.dark(),
            width: 360,
            textScale: 1.3,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(FlutterMap), findsOneWidget);
        expect(find.textContaining('Rute perkiraan (garis lurus)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      're-fits camera cleanly via MapController when origin or async OSRM route updates',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final routeCompleter = Completer<OsrmRouteResult>();
        var useExpandedAsync = true;
        final originNotifier = ValueNotifier<LatLng>(origin);
        addTearDown(originNotifier.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(),
            home: Scaffold(
              body: ValueListenableBuilder<LatLng>(
                valueListenable: originNotifier,
                builder: (context, currentOrigin, _) => ServioRouteMapCard(
                  origin: currentOrigin,
                  destination: destination,
                  trackingStatus: TrackingStatus.departed,
                  originLabel: 'Sejuk Jaya Teknik',
                  destinationLabel: 'Jl. Kemang Selatan VIII No. 22',
                  routeFetcher: (from, to) {
                    if (useExpandedAsync) {
                      return routeCompleter.future;
                    }
                    return Future<OsrmRouteResult>.value(
                      OsrmRouteResult(
                        points: <LatLng>[from, to],
                        distanceKm: 9.8,
                        durationMinutes: 24,
                        isFallbackStraightLine: false,
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final flutterMap = tester.widget<FlutterMap>(find.byType(FlutterMap));
        final mapController = flutterMap.mapController;
        expect(mapController, isNotNull);
        final initialCenter = mapController!.camera.center;

        // Async OSRM response shifts bounds north-east -> camera re-fits
        routeCompleter.complete(
          const OsrmRouteResult(
            points: <LatLng>[
              origin,
              LatLng(-6.2200, 106.8600),
              destination,
            ],
            distanceKm: 6.4,
            durationMinutes: 17,
            isFallbackStraightLine: false,
          ),
        );
        await tester.pumpAndSettle();

        final afterAsyncCenter = mapController.camera.center;
        expect(afterAsyncCenter.latitude, greaterThan(initialCenter.latitude));
        expect(
          afterAsyncCenter.longitude,
          greaterThan(initialCenter.longitude),
        );

        // Rebuild with moved origin -> camera re-fits again cleanly without errors
        useExpandedAsync = false;
        originNotifier.value = const LatLng(-6.1800, 106.8900);
        await tester.pumpAndSettle();

        final afterOriginMoveCenter = mapController.camera.center;
        expect(
          afterOriginMoveCenter.latitude,
          greaterThan(afterAsyncCenter.latitude),
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
