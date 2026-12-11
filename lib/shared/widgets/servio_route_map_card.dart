import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../features/service_orders/models/service_order_enums.dart';
import '../services/osrm_route_service.dart';
import 'floating_toast.dart';
import 'glass_container.dart';
import 'servio_button.dart';
import 'status_badge.dart';

/// Interactive OpenStreetMap + OSRM route card with Google Maps external navigation handoff.
class ServioRouteMapCard extends StatefulWidget {
  const ServioRouteMapCard({
    super.key,
    required this.origin,
    required this.destination,
    required this.trackingStatus,
    required this.originLabel,
    required this.destinationLabel,
    this.workerName,
    this.lastUpdatedLabel = 'Baru saja',
    this.isTelemetryStale = false,
    this.backendEtaMinutes,
    this.backendDistanceKm,
    this.compact = false,
    this.mapHeight = 220,
    this.routeFetcher,
    this.tileProvider,
    this.urlLauncher,
  });

  /// Optional test override for map tiles so widget tests run with zero HTTP calls.
  @visibleForTesting
  static TileProvider? debugTileProvider;

  /// Optional test override for OSRM route fetching.
  @visibleForTesting
  static Future<OsrmRouteResult> Function(LatLng, LatLng)? debugRouteFetcher;

  final LatLng origin;
  final LatLng destination;
  final TrackingStatus trackingStatus;
  final String originLabel;
  final String destinationLabel;
  final String? workerName;
  final String lastUpdatedLabel;
  final bool isTelemetryStale;
  final int? backendEtaMinutes;
  final double? backendDistanceKm;
  final bool compact;
  final double mapHeight;
  final Future<OsrmRouteResult> Function(LatLng, LatLng)? routeFetcher;
  final TileProvider? tileProvider;
  final Future<bool> Function(Uri)? urlLauncher;

  @override
  State<ServioRouteMapCard> createState() => _ServioRouteMapCardState();
}

class _ServioRouteMapCardState extends State<ServioRouteMapCard> {
  final MapController _mapController = MapController();
  late OsrmRouteResult _route;
  bool _isLoadingRoute = true;
  LatLngBounds? _lastFittedBounds;

  @override
  void initState() {
    super.initState();
    _route = OsrmRouteService.fallbackRoute(
      origin: widget.origin,
      destination: widget.destination,
    );
    _lastFittedBounds = _computeSafeBounds();
    unawaited(_loadRoute());
  }

  @override
  void didUpdateWidget(covariant ServioRouteMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_coordsChanged(oldWidget.origin, widget.origin) ||
        _coordsChanged(oldWidget.destination, widget.destination) ||
        oldWidget.routeFetcher != widget.routeFetcher) {
      _scheduleCameraFit();
      unawaited(_loadRoute());
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  bool _coordsChanged(LatLng a, LatLng b) {
    return (a.latitude - b.latitude).abs() > 1e-5 ||
        (a.longitude - b.longitude).abs() > 1e-5;
  }

  Future<void> _loadRoute() async {
    final origin = widget.origin;
    final destination = widget.destination;
    final fetcher =
        widget.routeFetcher ??
        ServioRouteMapCard.debugRouteFetcher ??
        OsrmRouteService.fetchRoute;

    if (mounted) {
      setState(() => _isLoadingRoute = true);
    }

    OsrmRouteResult result;
    try {
      result = await fetcher(origin, destination);
    } catch (_) {
      result = OsrmRouteService.fallbackRoute(
        origin: origin,
        destination: destination,
      );
    }

    if (!mounted) return;
    if (_coordsChanged(widget.origin, origin) ||
        _coordsChanged(widget.destination, destination)) {
      return;
    }

    setState(() {
      _route = result;
      _isLoadingRoute = false;
    });
    _scheduleCameraFit();
  }

  void _scheduleCameraFit() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fitCameraToRoute();
    });
  }

  void _fitCameraToRoute() {
    if (!mounted) return;
    final bounds = _computeSafeBounds();
    if (_lastFittedBounds != null &&
        !_coordsChanged(_lastFittedBounds!.southWest, bounds.southWest) &&
        !_coordsChanged(_lastFittedBounds!.northEast, bounds.northEast)) {
      return;
    }
    try {
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.all(36),
          maxZoom: 16.0,
        ),
      );
      _lastFittedBounds = bounds;
    } catch (_) {
      // Ignore if FlutterMap has not completed its initial layout pass.
    }
  }

  StatusBadgeTone _statusTone(TrackingStatus status) => switch (status) {
    TrackingStatus.departed => StatusBadgeTone.primary,
    TrackingStatus.nearby => StatusBadgeTone.warning,
    TrackingStatus.arrived => StatusBadgeTone.success,
    TrackingStatus.inactive => StatusBadgeTone.neutral,
  };

  LatLngBounds _computeSafeBounds() {
    final points = <LatLng>[widget.origin, widget.destination, ..._route.points];
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;

    for (final p in points) {
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }

    const minSpan = 0.006;
    if ((maxLat - minLat) < minSpan) {
      final center = (minLat + maxLat) / 2;
      minLat = center - minSpan / 2;
      maxLat = center + minSpan / 2;
    }
    if ((maxLng - minLng) < minSpan) {
      final center = (minLng + maxLng) / 2;
      minLng = center - minSpan / 2;
      maxLng = center + minSpan / 2;
    }

    return LatLngBounds(LatLng(minLat, minLng), LatLng(maxLat, maxLng));
  }

  Future<void> _openGoogleMaps() async {
    AppMotion.lightHaptic();
    final dest = widget.destination;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${dest.latitude},${dest.longitude}&travelmode=driving',
    );
    var launched = false;
    try {
      final launcher =
          widget.urlLauncher ??
          (Uri u) => launchUrl(u, mode: LaunchMode.externalApplication);
      launched = await launcher(uri);
    } catch (_) {
      launched = false;
    }
    if (!mounted || launched) return;
    FloatingToast.show(
      context,
      message: 'Tidak dapat membuka aplikasi Google Maps di perangkat ini.',
      type: ToastType.warning,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final effectiveHeight = widget.compact
        ? math.min(widget.mapHeight, 188.0)
        : widget.mapHeight;

    final useBackendDistance =
        widget.backendDistanceKm != null &&
        (widget.backendDistanceKm! > 0 ||
            widget.trackingStatus == TrackingStatus.arrived);
    final useBackendEta =
        widget.backendEtaMinutes != null &&
        (widget.backendEtaMinutes! > 0 ||
            widget.trackingStatus == TrackingStatus.arrived);

    final displayDistanceKm = useBackendDistance
        ? widget.backendDistanceKm!
        : _route.distanceKm;
    final displayEtaMinutes = useBackendEta
        ? widget.backendEtaMinutes!
        : _route.durationMinutes;

    final tileProvider =
        widget.tileProvider ?? ServioRouteMapCard.debugTileProvider;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                StatusBadge(
                  label: widget.trackingStatus.labelId,
                  tone: _statusTone(widget.trackingStatus),
                  icon: PhosphorIconsFill.mapTrifold,
                  compact: true,
                ),
                StatusBadge(
                  label: 'Update: ${widget.lastUpdatedLabel}',
                  tone: widget.isTelemetryStale
                      ? StatusBadgeTone.warning
                      : StatusBadgeTone.neutral,
                  icon: PhosphorIconsRegular.clock,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.inputAll,
            child: Container(
              height: effectiveHeight,
              decoration: BoxDecoration(
                color: colors.surfaceSubtle,
                border: Border.all(color: colors.border),
                borderRadius: AppRadius.inputAll,
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCameraFit: CameraFit.bounds(
                        bounds: _computeSafeBounds(),
                        padding: const EdgeInsets.all(36),
                        maxZoom: 16.0,
                      ),
                      interactionOptions: const InteractionOptions(
                        flags:
                            InteractiveFlag.pinchZoom |
                            InteractiveFlag.doubleTapZoom,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'id.servio.mobile',
                        tileProvider: tileProvider,
                      ),
                      PolylineLayer(
                        polylines: <Polyline>[
                          Polyline(
                            points: _route.points,
                            strokeWidth: 4.5,
                            color: colors.primaryBright,
                            borderStrokeWidth: 1.5,
                            borderColor: ServioColorTokens.onPrimary,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: <Marker>[
                          Marker(
                            point: widget.origin,
                            width: 36,
                            height: 36,
                            child: _MapPinMarker(
                              icon: PhosphorIconsFill.navigationArrow,
                              fillColor: colors.primaryBright,
                              borderColor: colors.surfaceCard,
                            ),
                          ),
                          Marker(
                            point: widget.destination,
                            width: 36,
                            height: 36,
                            child: _MapPinMarker(
                              icon: PhosphorIconsFill.mapPin,
                              fillColor: colors.secondary,
                              borderColor: colors.surfaceCard,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_isLoadingRoute)
                    Positioned(
                      top: AppSpacing.xs,
                      right: AppSpacing.xs,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceCard.withValues(alpha: 0.92),
                          borderRadius: AppRadius.pillAll,
                          border: Border.all(color: colors.border),
                        ),
                        child: Text(
                          'Memuat rute...',
                          style: textTheme.microLabel.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          PhosphorIconsRegular.path,
                          size: 15,
                          color: colors.primaryBright,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            'Jarak: ${displayDistanceKm.toStringAsFixed(1)} km · Estimasi: $displayEtaMinutes menit',
                            style: AppTypography.tabularStyle(
                              textTheme.caption.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (_route.isFallbackStraightLine) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Rute perkiraan (garis lurus)',
                    style: textTheme.microLabel.copyWith(color: colors.warning),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.workerName?.trim().isNotEmpty == true
                      ? 'Asal: ${widget.originLabel} (${widget.workerName!.trim()})'
                      : 'Asal: ${widget.originLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Tujuan: ${widget.destinationLabel}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            key: const Key('servio_open_gmaps_btn'),
            label: 'Buka Navigasi Google Maps',
            icon: PhosphorIconsRegular.navigationArrow,
            onPressed: _openGoogleMaps,
          ),
        ],
      ),
    );
  }
}

class _MapPinMarker extends StatelessWidget {
  const _MapPinMarker({
    required this.icon,
    required this.fillColor,
    required this.borderColor,
  });

  final IconData icon;
  final Color fillColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: fillColor,
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 2.5),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 16, color: ServioColorTokens.onPrimary),
    );
  }
}
