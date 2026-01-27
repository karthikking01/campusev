import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../services/ride_service.dart';

class RideQueueScreen extends ConsumerStatefulWidget {
  const RideQueueScreen({super.key});

  @override
  ConsumerState<RideQueueScreen> createState() => _RideQueueScreenState();
}

class _RideQueueScreenState extends ConsumerState<RideQueueScreen> {
  StreamSubscription<Position>? _positionStream;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  Future<void> _startLocationTracking() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return;
    }

    // Start listening
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((Position position) {
      ref.read(rideServiceProvider).updateDriverLocation(
            position.latitude,
            position.longitude,
          );
    });
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(authProvider);
    final isAmbulance = loginState.driverType == DriverType.ambulance;
    final themeColor = isAmbulance ? Colors.red : Colors.blue;
    
    return Scaffold(
      appBar: AppBar(
        backgroundColor: themeColor,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            Icon(isAmbulance ? Icons.local_hospital : Icons.electric_car),
            const SizedBox(width: 8),
            Text(isAmbulance ? 'Ambulance Queue' : 'EV Ride Queue'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          // Active Rides Section
          _buildActiveRidesSection(isAmbulance),
          // Pending Requests Section
          _buildPendingRequestsSection(isAmbulance),
        ],
      ),
    );
  }

  Widget _buildActiveRidesSection(bool isAmbulance) {
    final activeRidesAsync = ref.watch(activeRidesStreamProvider);

    return SliverToBoxAdapter(
      child: activeRidesAsync.when(
        data: (activeRides) {
          if (activeRides.isEmpty) {
            return const SizedBox.shrink();
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Active Rides (${activeRides.length})',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              ...activeRides.map((req) => Card(
                    margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    color: Colors.green.shade50,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.green,
                        child: const Icon(Icons.directions_car, color: Colors.white),
                      ),
                      title: Text('${req.pickup} → ${req.drop}'),
                      subtitle: Text(req.studentName),
                      trailing: FilledButton.icon(
                        icon: const Icon(Icons.check),
                        label: const Text('Complete'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Complete Ride'),
                              content: Text(
                                  'Mark ride for ${req.studentName} as completed?'),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Complete'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref.read(rideServiceProvider).completeRide(req.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Ride Completed!')));
                            }
                          }
                        },
                      ),
                    ),
                  )),
              const Divider(height: 32),
            ],
          );
        },
        loading: () => const Padding(
          padding: EdgeInsets.all(16.0),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, stack) => Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Error loading active rides: $err'),
        ),
      ),
    );
  }

  Widget _buildPendingRequestsSection(bool isAmbulance) {
    final requestsAsyncValue = ref.watch(rideRequestsStreamProvider(isAmbulance));

    return requestsAsyncValue.when(
      data: (requests) {
        if (requests.isEmpty) {
          return const SliverFillRemaining(
            child: Center(child: Text("No pending ride requests.")),
          );
        }

        // Sort by Priority Score Descending
        final sortedRequests = List<RideRequest>.from(requests)
          ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

        return SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        'Pending Requests (${sortedRequests.length})',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    _buildPendingRequestCard(sortedRequests[index]),
                  ],
                );
              }
              return _buildPendingRequestCard(sortedRequests[index]);
            },
            childCount: sortedRequests.length,
          ),
        );
      },
      loading: () => const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (err, stack) => SliverFillRemaining(
        child: Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildPendingRequestCard(RideRequest req) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      color: req.priorityScore > 100 ? Colors.red.shade50 : null,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: req.isMedical ? Colors.red : Colors.blue,
          child: Icon(
              req.isMedical ? Icons.medical_services : Icons.person,
              color: Colors.white),
        ),
        title: Text('${req.pickup} → ${req.drop}'),
        subtitle: Text(
            '${req.studentName} • Score: ${req.priorityScore.toInt()}'
            '${req.hasLuggage ? " • Luggage" : ""}'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Accept Ride',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Accept Ride'),
                    content: Text(
                        'Accept ride for ${req.studentName} from ${req.pickup} to ${req.drop}?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Accept'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(rideServiceProvider).acceptRide(req.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Ride Accepted')));
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject Ride',
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Reject Ride'),
                    content: Text(
                        'Reject ride request from ${req.studentName}?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Reject'),
                      ),
                    ],
                  ),
                );
                if (confirmed == true) {
                  await ref.read(rideServiceProvider).rejectRide(req.id);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Ride Rejected')));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
