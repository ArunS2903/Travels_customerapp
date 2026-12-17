import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/polyline_decoder.dart';
import '../../models/booking.dart';

/// The booking's route, drawn from the polyline the backend stored at booking
/// time.
///
/// Uses OpenStreetMap tiles (matching the customer web picker) so the route
/// preview renders reliably without requiring a billed native Google Maps SDK
/// key.
///
/// Using the stored polyline rather than re-requesting directions means the map
/// shows the route the fare was actually based on, costs no API quota, and
/// works for a trip taken months ago. When no polyline was stored (the server
/// had no Maps key) we fall back to a straight line between the two points and
/// label it, so the picture does not imply a precision it lacks.
class BookingRouteMap extends StatefulWidget {
  const BookingRouteMap({super.key, required this.booking, this.height = 180});

  final Booking booking;
  final double height;

  @override
  State<BookingRouteMap> createState() => _BookingRouteMapState();
}

class _BookingRouteMapState extends State<BookingRouteMap> {
  late final List<LatLng> _routePoints;
  late final bool _isStraightLine;
  late final LatLngBounds? _bounds;

  LatLng get _pickup =>
      LatLng(widget.booking.pickup.latitude, widget.booking.pickup.longitude);

  LatLng get _destination => LatLng(
    widget.booking.destination.latitude,
    widget.booking.destination.longitude,
  );

  @override
  void initState() {
    super.initState();

    final decoded = PolylineDecoder.decode(widget.booking.routePolyline);
    _isStraightLine = decoded.length < 2;
    _routePoints = _isStraightLine ? [_pickup, _destination] : decoded;
    _bounds = PolylineDecoder.boundsFor(_routePoints);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bounds = _bounds;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        height: widget.height,
        child: Stack(
          children: [
            FlutterMap(
              options: MapOptions(
                initialCenter: _pickup,
                initialZoom: 13,
                initialCameraFit: bounds != null
                    ? CameraFit.bounds(
                        bounds: bounds,
                        padding: const EdgeInsets.all(46),
                      )
                    : null,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.none,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.yourtaxi.customer_app',
                ),
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      color: AppColors.route,
                      strokeWidth: 4,
                      // A dashed line signals "not the real road route".
                      pattern: _isStraightLine
                          ? StrokePattern.dashed(segments: const [14, 8])
                          : const StrokePattern.solid(),
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    _EndpointMarker.build(
                      point: _pickup,
                      color: AppColors.pickupPin,
                    ),
                    _EndpointMarker.build(
                      point: _destination,
                      color: AppColors.destinationPin,
                    ),
                  ],
                ),
              ],
            ),
            if (_isStraightLine)
              Positioned(
                left: AppSpacing.sm,
                bottom: AppSpacing.sm,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    'Direct line, not the driving route',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ),
            Positioned(
              right: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  '\u00a9 OSM',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EndpointMarker {
  static Marker build({required LatLng point, required Color color}) {
    return Marker(
      point: point,
      width: 22,
      height: 22,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 4,
            ),
          ],
        ),
      ),
    );
  }
}
