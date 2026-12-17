import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/models/place.dart';
import '../../../shared/widgets/app_page_header.dart';
import '../../../shared/widgets/feedback.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../../shared/widgets/state_views.dart';
import '../data/location_service.dart';
import '../data/service_area.dart';
import '../providers/location_providers.dart';
import 'place_search_screen.dart';

class MapPickerArgs {
  const MapPickerArgs({
    this.target = PlaceSearchTarget.destination,
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    this.restrictToRamanathapuram,
  });

  final PlaceSearchTarget target;
  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final bool? restrictToRamanathapuram;

  bool get isRestrictedToRamanathapuram =>
      restrictToRamanathapuram ?? (target == PlaceSearchTarget.pickup);

  String get title => target == PlaceSearchTarget.pickup
      ? 'Set pickup point'
      : 'Set destination';

  String get confirmLabel => target == PlaceSearchTarget.pickup
      ? 'Confirm pickup'
      : 'Confirm destination';
}

/// Drop a pin on the map.
///
/// Uses OpenStreetMap tiles (matching the customer web picker) so map previews
/// render reliably without requiring a billed native Google Maps SDK key.
///
/// The pin is fixed in the centre of the map viewport and the *map* moves
/// beneath it, which is how every mapping app does this - dragging a marker
/// with a thumb hides the very spot being chosen.
///
/// Reverse geocoding is deferred until the map settles (`MapEventMoveEnd` /
/// `MapEventFlingAnimationEnd`) rather than run on every frame, so panning stays
/// smooth and we make one lookup instead of hundreds.
class MapPickerScreen extends ConsumerStatefulWidget {
  const MapPickerScreen({super.key, required this.args});

  final MapPickerArgs args;

  @override
  ConsumerState<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends ConsumerState<MapPickerScreen> {
  // Ramanathapuram center fallback (matches customer-web LocationMapPicker)
  // when GPS is unavailable so the customer can still browse and pin manually.
  static const LatLng _fallbackCenter = ServiceArea.ramanathapuramCenter;

  final MapController _mapController = MapController();

  LatLng? _target;
  LatLng? _currentLocation;
  String? _address;
  bool _isGeocoding = false;
  bool _isMoving = false;
  bool _isLocating = false;
  bool _usedFallbackCenter = false;
  bool _wasOutsideDistrict = false;

  Timer? _idleDebounce;

  /// Guards against an in-flight geocode for a position the customer has
  /// already panned away from overwriting the current address.
  int _geocodeGeneration = 0;

  bool get _restrictToRamanathapuram =>
      widget.args.isRestrictedToRamanathapuram;

  bool _isPointAllowed(LatLng point) =>
      !_restrictToRamanathapuram ||
      ServiceArea.isWithinRamanathapuramCoordinates(
        point.latitude,
        point.longitude,
      );

  @override
  void initState() {
    super.initState();

    final latitude = widget.args.initialLatitude;
    final longitude = widget.args.initialLongitude;
    final initialIsUsable =
        latitude != null &&
        longitude != null &&
        (!_restrictToRamanathapuram ||
            ServiceArea.isWithinRamanathapuramCoordinates(latitude, longitude));

    if (!initialIsUsable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _moveToCurrentLocation(silent: true);
      });
    } else {
      _target = LatLng(latitude, longitude);
      _wasOutsideDistrict = false;
      _address = widget.args.initialAddress;
      if ((_address ?? '').trim().isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _resolveAddress();
        });
      }
    }
  }

  @override
  void dispose() {
    _idleDebounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _resolveAddress() async {
    final target = _target;
    if (target == null) return;
    final generation = ++_geocodeGeneration;
    setState(() => _isGeocoding = true);

    final address = await ref
        .read(locationServiceProvider)
        .reverseGeocode(latitude: target.latitude, longitude: target.longitude);

    // A newer pan already started its own lookup; discard this one.
    if (!mounted || generation != _geocodeGeneration) return;

    setState(() {
      _address = address;
      _isGeocoding = false;
    });
  }

  Future<void> _moveToCurrentLocation({bool silent = false}) async {
    _idleDebounce?.cancel();
    setState(() => _isLocating = true);

    try {
      final position = await ref
          .read(locationServiceProvider)
          .getCurrentPosition();
      if (!mounted) return;

      final latLng = LatLng(position.latitude, position.longitude);
      final isInside = _isPointAllowed(latLng);
      final nextTarget = (silent && !isInside) ? _fallbackCenter : latLng;
      final nextZoom = (silent && !isInside) ? 9.5 : 16.5;
      final hadTarget = _target != null;

      setState(() {
        _currentLocation = latLng;
        _target = nextTarget;
        _usedFallbackCenter = silent && !isInside;
        _wasOutsideDistrict = !_isPointAllowed(nextTarget);
        _address = null;
        _isMoving = false;
      });

      if (hadTarget) {
        _mapController.move(nextTarget, nextZoom);
      }
      await _resolveAddress();
    } on LocationException catch (error) {
      if (!mounted) return;

      if (_target == null) {
        setState(() {
          _target = _fallbackCenter;
          _usedFallbackCenter = _restrictToRamanathapuram;
          _wasOutsideDistrict = false;
        });
        unawaited(_resolveAddress());
      }

      if (silent) return;

      AppFeedback.showError(context, error.message);

      if (error.requiresSettings) {
        await ref.read(locationServiceProvider).openSettings();
      } else if (error.failure == LocationFailure.serviceDisabled) {
        await ref.read(locationServiceProvider).openLocationSettings();
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _handleMapEvent(MapEvent event) {
    if (event.source == MapEventSource.mapController) return;

    if (event is MapEventMoveStart ||
        event is MapEventFlingAnimationStart ||
        event is MapEventDoubleTapZoomStart) {
      _idleDebounce?.cancel();
      ++_geocodeGeneration;
      if (!_isMoving || _address != null) {
        setState(() {
          _isMoving = true;
          _address = null;
        });
      }
      return;
    }

    if (event is MapEventWithMove) {
      final nextTarget = event.camera.center;
      _target = nextTarget;
      final outsideNow = !_isPointAllowed(nextTarget);
      if (outsideNow != _wasOutsideDistrict) {
        setState(() => _wasOutsideDistrict = outsideNow);
      }
      return;
    }

    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd) {
      _target = event.camera.center;
      _wasOutsideDistrict = !_isPointAllowed(event.camera.center);
      _idleDebounce?.cancel();
      _idleDebounce = Timer(const Duration(milliseconds: 180), () {
        if (!mounted) return;
        setState(() => _isMoving = false);
        _resolveAddress();
      });
    }
  }

  void _confirm() {
    final target = _target;
    if (target == null) return;
    final place = Place(
      address:
          _address ??
          'Pinned location (${target.latitude.toStringAsFixed(5)}, '
              '${target.longitude.toStringAsFixed(5)})',
      latitude: target.latitude,
      longitude: target.longitude,
    );

    if (!place.hasValidCoordinates) {
      AppFeedback.showError(
        context,
        'That location is not valid. Move the pin and try again.',
      );
      return;
    }

    if (_restrictToRamanathapuram &&
        !ServiceArea.isWithinRamanathapuramDistrict(place)) {
      AppFeedback.showError(context, ServiceArea.outsideDistrictMessage);
      return;
    }

    returnPlaceSelection(
      context,
      ref,
      place,
      widget.args.target,
      restrictToRamanathapuram: _restrictToRamanathapuram,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPickup = widget.args.target == PlaceSearchTarget.pickup;
    final target = _target;
    if (target == null) {
      return Scaffold(
        appBar: AppPageHeader(title: Text(widget.args.title)),
        body: _isLocating
            ? const LoadingView(message: 'Finding your location')
            : EmptyView(
                title: 'No starting location',
                message:
                    'Use your current location, or go back and search for an address.',
                actionLabel: 'Use my location',
                onAction: _moveToCurrentLocation,
              ),
      );
    }

    final isInsideDistrict = _isPointAllowed(target);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final sheetHeightEstimate =
        (isInsideDistrict ? 160.0 : 216.0) + bottomInset;

    return Scaffold(
      appBar: AppPageHeader(title: Text(widget.args.title)),
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: sheetHeightEstimate - 16,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: target,
                    initialZoom: _usedFallbackCenter ? 9.5 : 15.5,
                    minZoom: 3,
                    maxZoom: 19,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onMapEvent: _handleMapEvent,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.yourtaxi.customer_app',
                    ),
                    if (_restrictToRamanathapuram)
                      PolygonLayer(
                        polygons: ServiceArea.ramanathapuramBoundaryRings
                            .map(
                              (ring) => Polygon(
                                points: ring,
                                borderColor: const Color(0xFF0055FD),
                                borderStrokeWidth: 2,
                                color: const Color(0xFF0055FD)
                                    .withValues(alpha: 0.06),
                              ),
                            )
                            .toList(),
                      ),
                    if (_currentLocation != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _currentLocation!,
                            width: 20,
                            height: 20,
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.route,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.25),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),

                // The centre pin. Lifts while the map moves, the way a dropped
                // pin behaves, so it is obvious the map is what is moving.
                IgnorePointer(
                  child: Center(
                    child: Padding(
                      // Offset by half the pin height so its point, not its
                      // middle, marks the exact camera center.
                      padding: const EdgeInsets.only(bottom: 44),
                      child: AnimatedScale(
                        scale: _isMoving ? 1.12 : 1,
                        duration: const Duration(milliseconds: 160),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.place_rounded,
                              size: 48,
                              color: isPickup
                                  ? AppColors.pickupPin
                                  : AppColors.destinationPin,
                            ),
                            Container(
                              height: 6,
                              width: 6,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                Positioned(
                  left: AppSpacing.md,
                  bottom: 24,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        '\u00a9 OpenStreetMap',
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  right: AppSpacing.lg,
                  bottom: 28,
                  child: FloatingActionButton.small(
                    onPressed: _isLocating ? null : _moveToCurrentLocation,
                    tooltip: 'Use my location',
                    child: _isLocating
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.xl,
                AppSpacing.pageGutter,
                AppSpacing.pageGutter + bottomInset,
              ),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isPickup ? 'Pickup point' : 'Destination',
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // A fixed height stops the button jumping as the address text
                  // reflows between one and two lines.
                  SizedBox(
                    height: 46,
                    child: _isMoving || _isGeocoding
                        ? Row(
                            children: [
                              const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Text(
                                _isMoving
                                    ? 'Move the map to adjust'
                                    : 'Looking up this address',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          )
                        : Text(
                            _address ??
                                '${target.latitude.toStringAsFixed(5)}, '
                                    '${target.longitude.toStringAsFixed(5)}',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  if (!isInsideDistrict) ...[
                    const SizedBox(height: AppSpacing.sm),
                    AppBanner(
                      icon: Icons.warning_amber_rounded,
                      accent: AppColors.warning,
                      message:
                          'This pin is outside Ramanathapuram District. Move it inside the outlined boundary to set pickup.',
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: widget.args.confirmLabel,
                    icon: Icons.check_rounded,
                    // Confirming mid-pan would capture a position the customer
                    // is still moving away from.
                    onPressed:
                        _isMoving || _isGeocoding || !isInsideDistrict
                            ? null
                            : _confirm,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
