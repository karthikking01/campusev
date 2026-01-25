import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';

class RideQueueScreen extends ConsumerStatefulWidget {
  const RideQueueScreen({super.key});

  @override
  ConsumerState<RideQueueScreen> createState() => _RideQueueScreenState();
}

class _RideQueueScreenState extends ConsumerState<RideQueueScreen> {
  // Mock Driver Location (Keep mock for demo validation)
  final double _driverLat = 12.9716;
  final double _driverLng = 77.5946;

  @override
  Widget build(BuildContext context) {
    final requestsAsyncValue = ref.watch(rideRequestsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ride Queue'),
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
      body: requestsAsyncValue.when(
        data: (requests) {
          if (requests.isEmpty) {
            return const Center(child: Text("No active ride requests."));
          }

          // Sort by Priority Score Descending
          final sortedRequests = List<RideRequest>.from(requests)
            ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: sortedRequests.length,
            itemBuilder: (context, index) {
              final req = sortedRequests[index];

              return Card(
                color: req.priorityScore > 100
                    ? Colors.red.shade50
                    : null, // Highlight high priority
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
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        tooltip: 'Cancel Ride',
                        onPressed: () {
                          ref
                              .read(rideServiceProvider)
                              .updateRequestStatus(req.id, 'cancelled');
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Ride Cancelled')));
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.grey),
                        tooltip: 'Clear Ride',
                        onPressed: () {
                          ref
                              .read(rideServiceProvider)
                              .updateRequestStatus(req.id, 'archived');
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
