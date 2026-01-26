import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';

class RideTrackingScreen extends ConsumerStatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  ConsumerState<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends ConsumerState<RideTrackingScreen> {
  @override
  Widget build(BuildContext context) {
    final loginState = ref.watch(authProvider);
    final isAmbulance = loginState.driverType == DriverType.ambulance;

    return LiveTrackingMapScreen(
      title: 'CampusEV Driver',
      onLogout: () => ref.read(authProvider.notifier).signOut(),
      isDriver: true, // Driver app checks driver location
      // We use mock location stream from the widget for now
      // In production, this would be the real driver location stream
      collapsedContentBuilder: (data) => _buildCollapsedContent(data, isAmbulance),
      expandedContentBuilder: (data) => _buildExpandedContent(isAmbulance),
      // Replace with env var in real app
      googleMapsApiKey: 'REPLACE_WITH_REAL_KEY',
    );
  }

  Widget _buildCollapsedContent(MockLocationData? data, bool isAmbulance) {
    // Show summary status
    final activeRidesAsync = ref.watch(activeRidesStreamProvider);
    final pendingRequestsAsync = ref.watch(rideRequestsStreamProvider(isAmbulance));
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isAmbulance ? Icons.local_hospital : Icons.electric_car,
                color: isAmbulance ? Colors.red : Colors.blue,
                size: 28,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAmbulance ? 'Ambulance Driver' : 'EV Driver',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Online',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.green.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          // Stats Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
               _buildStat(
                 activeRidesAsync.valueOrNull?.length ?? 0, 
                 'Active',
                 Colors.green
               ),
               _buildStat(
                 pendingRequestsAsync.valueOrNull?.length ?? 0, 
                 'Pending',
                 Colors.orange
               ),
            ],
          )
        ],
      ),
    );
  }
  
  Widget _buildStat(int count, String label, Color color) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedContent(bool isAmbulance) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          'Ride Requests',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        // Active Rides
        _buildActiveRidesSection(isAmbulance),
        // Pending Requests
        _buildPendingRequestsSection(isAmbulance),
        // Add some bottom padding for the list
        const SizedBox(height: 80),
      ],
    );
  }

  // Copied and adapted from RideQueueScreen
  Widget _buildActiveRidesSection(bool isAmbulance) {
    final activeRidesAsync = ref.watch(activeRidesStreamProvider);

    return activeRidesAsync.when(
      data: (activeRides) {
        if (activeRides.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Active Rides (${activeRides.length})',
              style: TextStyle(
                color: Colors.green.shade700,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            ...activeRides.map((req) => Card(
                  margin: const EdgeInsets.symmetric(vertical: 4.0),
                  color: Colors.green.shade50,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.green.shade200),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Icon(Icons.directions_car, color: Colors.white),
                    ),
                    title: Text('${req.pickup} → ${req.drop}'),
                    subtitle: Text(req.studentName),
                    trailing: FilledButton.icon(
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Done'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.green,
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () async {
                        // ... complete logic ...
                         await ref.read(rideServiceProvider).completeRide(req.id);
                      },
                    ),
                  ),
                )),
            const Divider(height: 32),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Text('Error: $err'),
    );
  }

  Widget _buildPendingRequestsSection(bool isAmbulance) {
    final requestsAsyncValue = ref.watch(rideRequestsStreamProvider(isAmbulance));

    return requestsAsyncValue.when(
      data: (requests) {
        if (requests.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(16.0),
            child: Center(child: Text("No pending ride requests.")),
          );
        }

        // Sort by Priority Score Descending
        final sortedRequests = List<RideRequest>.from(requests)
          ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

        return Column(
          children: sortedRequests.map((req) => _buildPendingRequestCard(req)).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Text('Error: $err'),
    );
  }

  Widget _buildPendingRequestCard(RideRequest req) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      color: req.priorityScore > 100 ? Colors.red.shade50 : Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              children: [
                 CircleAvatar(
                  backgroundColor: req.isMedical ? Colors.red : Colors.blue,
                  child: Icon(
                      req.isMedical ? Icons.medical_services : Icons.person,
                      color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${req.pickup} → ${req.drop}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${req.studentName} • Score: ${req.priorityScore.toInt()}',
                         style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      // Reject logic
                      await ref.read(rideServiceProvider).rejectRide(req.id);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      // Accept logic
                      await ref.read(rideServiceProvider).acceptRide(req.id);
                    },
                    child: const Text('Accept'),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
