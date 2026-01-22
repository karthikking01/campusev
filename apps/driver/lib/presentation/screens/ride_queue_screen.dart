import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart'; // Mock usage for now

// Mock model extension for UI
class RideRequest {
  final String id;
  final String studentName;
  final String pickup;
  final String drop;
  final double priorityScore;
  final bool isMedical;
  final bool hasLuggage;
  // Mock locations for geofence check
  final double pickupLat; 
  final double pickupLng;

  RideRequest({
    required this.id,
    required this.studentName,
    required this.pickup,
    required this.drop,
    required this.priorityScore,
    this.isMedical = false,
    this.hasLuggage = false,
    this.pickupLat = 0.0,
    this.pickupLng = 0.0,
  });
}

class RideQueueScreen extends ConsumerStatefulWidget {
  const RideQueueScreen({super.key});

  @override
  ConsumerState<RideQueueScreen> createState() => _RideQueueScreenState();
}

class _RideQueueScreenState extends ConsumerState<RideQueueScreen> {
  // Mock Data
  final List<RideRequest> _requests = [
    RideRequest(id: '1', studentName: 'Alice', pickup: 'Hostel A', drop: 'Main Gate', priorityScore: 120, isMedical: true, pickupLat: 12.9716, pickupLng: 77.5946),
    RideRequest(id: '2', studentName: 'Bob', pickup: 'Library', drop: 'Cafeteria', priorityScore: 20, pickupLat: 12.9718, pickupLng: 77.5948), // Near Alice
    RideRequest(id: '3', studentName: 'Charlie', pickup: 'Sports Complex', drop: 'Hostel B', priorityScore: 40, hasLuggage: true, pickupLat: 12.9800, pickupLng: 77.6000),
  ];

  // Mock Driver Location
  final double _driverLat = 12.9716;
  final double _driverLng = 77.5946;

  bool _isWithinRange(RideRequest req) {
    // Basic distance check (in meters)
    // In real app, use Geolocator.distanceBetween()
    // Here we just use a dummy logic or simple calculation
    // Mock: Alice is at same location as driver, others are far.
    // 0.0001 lat/lng diff is roughly 11 meters.
    final latDiff = (_driverLat - req.pickupLat).abs();
    final lngDiff = (_driverLng - req.pickupLng).abs();
    return latDiff < 0.0005 && lngDiff < 0.0005; // Roughly 50m
  }

  void _reportMisuse(RideRequest req) {
    // Call Cloud Function `handlePriorityMisuse`
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Reported ${req.studentName} for misuse. Trust Score penalty applied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sort by Priority Score Descending
    final sortedRequests = List<RideRequest>.from(_requests)
      ..sort((a, b) => b.priorityScore.compareTo(a.priorityScore));

    return Scaffold(
      appBar: AppBar(title: const Text('Ride Queue')),
      body: ListView.builder(
        padding: const EdgeInsets.all(8.0),
        itemCount: sortedRequests.length,
        itemBuilder: (context, index) {
          final req = sortedRequests[index];
          final canReport = _isWithinRange(req);

          return Card(
            color: req.priorityScore > 100 ? Colors.red.shade50 : null, // Highlight high priority
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: req.isMedical ? Colors.red : Colors.blue,
                child: Icon(req.isMedical ? Icons.medical_services : Icons.person, color: Colors.white),
              ),
              title: Text('${req.pickup} → ${req.drop}'),
              subtitle: Text(
                '${req.studentName} • Score: ${req.priorityScore.toInt()}'
                '${req.hasLuggage ? " • Luggage" : ""}'
              ),
              trailing: canReport 
                ? IconButton(
                    icon: const Icon(Icons.report_problem, color: Colors.orange),
                    tooltip: 'Report Misuse',
                    onPressed: () => _reportMisuse(req),
                  )
                : null,
            ),
          );
        },
      ),
    );
  }
}
