import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'theme_provider.dart';
import 'stop.dart';

/// Data class for live ride tracking
class RideTrackingData {
  final LatLng driverLocation;
  final LatLng? studentLocation;
  final LatLng? destinationLocation;
  final Duration? eta;
  final String status;

  const RideTrackingData({
    required this.driverLocation,
    this.studentLocation,
    this.destinationLocation,
    this.eta,
    required this.status,
  });
}

/// A collapsible bottom sheet for live ride tracking.
/// 
/// Features two states:
/// - Collapsed (Footer): ~15% height, shows ETA and status
/// - Expanded (Workspace): ~60-80% height, shows full UI
class LiveTrackingBottomSheet extends StatefulWidget {
  /// Content shown in collapsed state (ETA, status text)
  final Widget collapsedContent;
  
  /// Content shown in expanded state (full UI)
  final Widget expandedContent;
  
  /// Height ratio when collapsed (default: 0.15 = 15% of screen)
  final double collapsedHeightRatio;
  
  /// Height ratio when expanded (default: 0.70 = 70% of screen)
  final double expandedHeightRatio;
  
  /// Animation duration
  final Duration animationDuration;
  
  /// Initial expanded state
  final bool initiallyExpanded;
  
  /// Callback when sheet state changes
  final ValueChanged<bool>? onToggle;
  
  /// Background color of the sheet
  final Color? backgroundColor;

  const LiveTrackingBottomSheet({
    super.key,
    required this.collapsedContent,
    required this.expandedContent,
    this.collapsedHeightRatio = 0.15,
    this.expandedHeightRatio = 0.70,
    this.animationDuration = const Duration(milliseconds: 300),
    this.initiallyExpanded = false,
    this.onToggle,
    this.backgroundColor,
  });

  @override
  State<LiveTrackingBottomSheet> createState() => _LiveTrackingBottomSheetState();
}

class _LiveTrackingBottomSheetState extends State<LiveTrackingBottomSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _heightAnimation;
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
    
    _controller = AnimationController(
      duration: widget.animationDuration,
      vsync: this,
    );
    
    if (_isExpanded) {
      _controller.value = 1.0;
    }
  }
  
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateAnimation();
  }
  
  void _updateAnimation() {
    final screenHeight = MediaQuery.of(context).size.height;
    final collapsedHeight = screenHeight * widget.collapsedHeightRatio;
    final expandedHeight = screenHeight * widget.expandedHeightRatio;
    
    _heightAnimation = Tween<double>(
      begin: collapsedHeight,
      end: expandedHeight,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
  }

  void _toggle() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
      widget.onToggle?.call(_isExpanded);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = widget.backgroundColor ?? theme.colorScheme.surface;
    
    return AnimatedBuilder(
      animation: _heightAnimation,
      builder: (context, child) {
        return Container(
          height: _heightAnimation.value,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            children: [
              // Drag handle and chevron
              GestureDetector(
                onTap: _toggle,
                onVerticalDragEnd: (details) {
                  if (details.primaryVelocity != null) {
                    if (details.primaryVelocity! < 0 && !_isExpanded) {
                      _toggle(); // Swipe up to expand
                    } else if (details.primaryVelocity! > 0 && _isExpanded) {
                      _toggle(); // Swipe down to collapse
                    }
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  color: Colors.transparent,
                  child: Column(
                    children: [
                      // Pill handle
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade400,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Chevron icon
                      Icon(
                        _isExpanded 
                            ? Icons.keyboard_arrow_down 
                            : Icons.keyboard_arrow_up,
                        color: Colors.grey.shade600,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
              // Content area
              Expanded(
                child: SingleChildScrollView(
                  physics: _isExpanded 
                      ? const AlwaysScrollableScrollPhysics()
                      : const NeverScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _isExpanded 
                        ? widget.expandedContent 
                        : widget.collapsedContent,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A reusable footer widget showing ETA and status (for collapsed state)
class RideStatusFooter extends StatelessWidget {
  final Duration eta;
  final String status;
  final IconData? icon;
  
  const RideStatusFooter({
    super.key,
    required this.eta,
    required this.status,
    this.icon,
  });

  String _formatEta(Duration duration) {
    if (duration.inMinutes < 1) {
      return 'Arriving now';
    } else if (duration.inMinutes == 1) {
      return '1 min away';
    } else {
      return '${duration.inMinutes} mins away';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        // ETA circle
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: theme.colorScheme.primary,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  eta.inMinutes < 1 ? '<1' : '${eta.inMinutes}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'min',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        // Status text
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatEta(eta),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                status,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        // Optional icon
        if (icon != null)
          Icon(icon, color: theme.colorScheme.primary, size: 28),
      ],
    );
  }
}

/// A full-screen map view with bottom sheet overlay
class LiveTrackingMapScreen extends StatefulWidget {
  /// Stream of location data for live updates
  final Stream<RideTrackingData?> locationStream;
  
  /// Initial camera position
  final LatLng initialPosition;
  
  /// Initial zoom level
  final double initialZoom;
  
  /// Content for collapsed bottom sheet state
  final Widget Function(RideTrackingData? data) collapsedContentBuilder;
  
  /// Content for expanded bottom sheet state
  final Widget Function(RideTrackingData? data) expandedContentBuilder;
  
  /// Google Maps API Key (required for production)
  final String? googleMapsApiKey;

  final String title;
  final VoidCallback? onLogout;
  final bool isDriver; 

  // New parameters for interactive stops
  final List<Stop> stops;
  final Function(Stop)? onStopSelected;
  final Stop? selectedPickup;
  final Stop? selectedDrop;
  
  // Heatmap Data (Stop Name -> Count)
  final Map<String, int>? heatmapData;

  const LiveTrackingMapScreen({
    super.key,
    required this.locationStream,
    this.initialPosition = const LatLng(31.3966, 75.5351), // NITJ default
    this.initialZoom = 15.0,
    required this.collapsedContentBuilder,
    required this.expandedContentBuilder,
    this.googleMapsApiKey,
    this.title = 'CampusEV',
    this.onLogout,
    this.isDriver = false, 
    this.stops = const [],
    this.onStopSelected,
    this.selectedPickup,
    this.selectedDrop,
    this.heatmapData,
  });

  @override
  State<LiveTrackingMapScreen> createState() => _LiveTrackingMapScreenState();
}

class _LiveTrackingMapScreenState extends State<LiveTrackingMapScreen> {
  GoogleMapController? _mapController;
  RideTrackingData? _currentData;
  StreamSubscription<RideTrackingData?>? _locationSubscription;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  Set<Circle> _circles = {};
  bool _isOutsidePremises = false;

  // NITJ Campus Center (Approximation)
  static const _nitjCenter = LatLng(31.3966, 75.5351);
  static const _maxRadiusKm = 2.0;

  @override
  void initState() {
    super.initState();
    _startLocationUpdates();
  }
  
  void _startLocationUpdates() {
    _locationSubscription = widget.locationStream.listen((data) {
      if (!mounted) return;
      if (data == null) {
        // If data is null, maybe we should clear things?
        // setState(() => _currentData = null);
        return;
      }
      
      // Geofencing Check
      final locationToCheck = widget.isDriver ? data.driverLocation : (data.studentLocation ?? data.driverLocation);
      final distance = _calculateDistance(_nitjCenter, locationToCheck);
      final isOutside = distance > _maxRadiusKm;

      setState(() {
        _currentData = data;
        _isOutsidePremises = isOutside;
      });
      
      // Update visuals on data change
      _updateVisuals(data);
    });
  }

  @override
  void didUpdateWidget(LiveTrackingMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stops != oldWidget.stops || 
        widget.selectedPickup != oldWidget.selectedPickup || 
        widget.selectedDrop != oldWidget.selectedDrop ||
        widget.heatmapData != oldWidget.heatmapData ||
        widget.locationStream != oldWidget.locationStream) {
       
       if (widget.locationStream != oldWidget.locationStream) {
         _locationSubscription?.cancel();
         _startLocationUpdates();
       }
       _updateVisuals(_currentData);
    }
    
    // Always update visuals when data changes (handled in listener) but also when props change
    _updateVisuals(_currentData);
  }

  // Haversine formula to calculate distance in km
  // Haversine formula to calculate distance in km
  double _calculateDistance(LatLng p1, LatLng? p2) {
    if (p2 == null) return 0;
    if (p1.latitude == 0 && p1.longitude == 0) return 0;
    if (p2.latitude == 0 && p2.longitude == 0) return 0;

    var p = 0.017453292519943295; // Math.PI / 180
    var c = math.cos;
    var a = 0.5 - c((p2.latitude - p1.latitude) * p)/2 + 
          c(p1.latitude * p) * c(p2.latitude * p) * 
          (1 - c((p2.longitude - p1.longitude) * p))/2;
    return 12742 * math.asin(math.sqrt(a)); // 2 * R; R = 6371 km
  }
  
  void _updateVisuals(RideTrackingData? data) {
    _updateMarkers(data);
    _updateHeatmap();
  }

  void _updateHeatmap() {
    if (widget.heatmapData == null) {
      setState(() => _circles = {});
      return;
    }

    Set<Circle> newCircles = {};
    for (var stop in widget.stops) {
      final count = widget.heatmapData![stop.name] ?? 0;
      if (count > 0) {
        Color color;
        if (count < 3) color = Colors.yellow.withOpacity(0.5);
        else if (count < 6) color = Colors.orange.withOpacity(0.5);
        else color = Colors.red.withOpacity(0.5);

        newCircles.add(
          Circle(
            circleId: CircleId('heat_${stop.id}'),
            center: LatLng(stop.lat, stop.lng),
            radius: 20 + (count * 5.0), // Base radius 20m + 5m per student
            fillColor: color,
            strokeColor: color.withOpacity(0.8),
            strokeWidth: 1,
            zIndex: 1,
          ),
        );
      }
    }
    setState(() => _circles = newCircles);
  }

  void _updateMarkers(RideTrackingData? data) {
    Set<Marker> newMarkers = {};

    // 1. Add Stop Markers
    for (var stop in widget.stops) {
      BitmapDescriptor icon;
      double zIndex = 1.0;

      if (widget.selectedPickup?.id == stop.id) {
        icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
        zIndex = 2.0;
      } else if (widget.selectedDrop?.id == stop.id) {
        icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
        zIndex = 2.0;
      } else {
        icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet);
      }

      newMarkers.add(
        Marker(
          markerId: MarkerId('stop_${stop.id}'),
          position: LatLng(stop.lat, stop.lng),
          icon: icon,
          infoWindow: InfoWindow(title: stop.name),
          zIndex: zIndex,
          onTap: () => widget.onStopSelected?.call(stop),
        ),
      );
    }

    if (data != null) {
      // 2. Add Driver/Student Markers
       newMarkers.add(
        Marker(
          markerId: const MarkerId('driver'),
          position: data.driverLocation,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          infoWindow: const InfoWindow(title: 'Driver'),
        ),
      );
      
      if (data.studentLocation != null) {
        newMarkers.add(
           Marker(
            markerId: const MarkerId('student'),
            position: data.studentLocation!,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
             // Use Azure for user location to differentiate from pickups
            infoWindow: const InfoWindow(title: 'You'),
          ),
        );
      }
    }
    
    // We update the state, but we don't want to trigger a rebuild loop if markers are identical.
    // However, Sets equality check might be expensive or not work as expected with new instances.
    // We'll rely on setState optimization.
    setState(() {
      _markers = newMarkers;
    });
  }
  
  void _updatePolyline(RideTrackingData data) {
    if (data.studentLocation == null || data.destinationLocation == null) {
      setState(() => _polylines = {});
      return;
    }

    // Basic polyline (straight line) for now
    setState(() {
      _polylines = {
        Polyline(
          polylineId: const PolylineId('route'),
          points: [
            data.driverLocation,
            data.studentLocation!, // Or destination?
            data.destinationLocation!,
          ],
          color: Colors.blue,
          width: 4,
        ),
      };
    });
  }

  @override
  void dispose() {
    _locationSubscription?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          // Theme Toggle
          Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(themeModeProvider);
              return IconButton(
                icon: Icon(mode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
                onPressed: () {
                  ref.read(themeModeProvider.notifier).state = 
                      mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
                },
              );
            },
          ),
          if (widget.onLogout != null)
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: widget.onLogout,
            ),
        ],
      ),
      body: Stack(
        children: [
          // Full-screen Google Map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: widget.initialPosition,
              zoom: widget.initialZoom,
              tilt: 45.0, // Skewed 3D view
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            markers: _markers,
            polylines: _polylines,
            circles: _circles,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),
          
          // Floating action buttons (top right)
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'my_location',
                  onPressed: () {
                    if (_currentData != null) {
                      _mapController?.animateCamera(
                        CameraUpdate.newLatLngZoom(
                          _currentData!.driverLocation,
                          15,
                        ),
                      );
                    }
                  },
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_fit',
                  onPressed: () {
                    if (_currentData != null && 
                        _currentData!.destinationLocation != null) {
                      final bounds = LatLngBounds(
                        southwest: LatLng(
                          math.min(_currentData!.driverLocation.latitude,
                              _currentData!.destinationLocation!.latitude),
                          math.min(_currentData!.driverLocation.longitude,
                              _currentData!.destinationLocation!.longitude),
                        ),
                        northeast: LatLng(
                          math.max(_currentData!.driverLocation.latitude,
                              _currentData!.destinationLocation!.latitude),
                          math.max(_currentData!.driverLocation.longitude,
                              _currentData!.destinationLocation!.longitude),
                        ),
                      );
                      _mapController?.animateCamera(
                        CameraUpdate.newLatLngBounds(bounds, 80),
                      );
                    }
                  },
                  child: const Icon(Icons.zoom_out_map),
                ),
              ],
            ),
          ),
          
          // Bottom sheet overlay (Only show if inside premises)
          if (!_isOutsidePremises)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LiveTrackingBottomSheet(
                collapsedContent: widget.collapsedContentBuilder(_currentData),
                expandedContent: widget.expandedContentBuilder(_currentData),
              ),
            ),

          // Out-of-premises Overlay
          if (_isOutsidePremises)
            Positioned.fill(
              child: Container(
                color: Colors.black.withOpacity(0.7),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Card(
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.location_off, size: 48, color: Colors.orange),
                            const SizedBox(height: 16),
                            const Text(
                              'Service Unavailable',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'You are outside the NITJ campus area. Service is only available within the premises.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: () {
                                // In a real app, maybe retry or open settings
                                // For now, just a visual action
                              },
                              child: const Text('Retry Location'),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
