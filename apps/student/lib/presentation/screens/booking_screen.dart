import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import '../../core/mock_data.dart'; // Keeping for mockStops
import '../widgets/priority_selector.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  String? _pickup;
  String? _drop;
  String _priority = 'standard';
  bool _hasLuggage = false;
  String? _activeRideId;

  // Mock User Data (In real app, fetch from Riverpod provider)
  final int _userTrustScore = 85;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Ride'),
        actions: [
          // Trust Score Display
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Trust Score", style: TextStyle(fontSize: 10)),
                  Text(_userTrustScore.toString(),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ],
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
            },
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Pickup Dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                  labelText: 'Pickup Location', border: OutlineInputBorder()),
              initialValue: _pickup,
              items: mockStops
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) => setState(() => _pickup = val),
            ),
            const SizedBox(height: 16),

            // Drop Dropdown
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                  labelText: 'Drop Location', border: OutlineInputBorder()),
              initialValue: _drop,
              items: mockStops
                  .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                  .toList(),
              onChanged: (val) => setState(() => _drop = val),
            ),
            const SizedBox(height: 24),

            // Priority Selector
            PrioritySelector(
              currentTrustScore: _userTrustScore,
              hasLuggage: _hasLuggage,
              onPriorityChanged: (val) => setState(() => _priority = val),
              onLuggageChanged: (val) => setState(() => _hasLuggage = val),
            ),

            const SizedBox(height: 32),

            // Book Button
            if (_activeRideId == null)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: (_pickup == null || _drop == null)
                      ? null
                      : () async {
                          final userEmail =
                              ref.read(authProvider).email ?? 'Guest';
                          final request = RideRequest(
                            id: '', // Service generates this
                            studentId: userEmail,
                            studentName: userEmail.split('@')[0],
                            pickup: _pickup!,
                            drop: _drop!,
                            priorityScore: _priority == 'high' ? 100.0 : 10.0,
                            status: 'pending',
                            createdAt: DateTime.now(),
                            isMedical: _priority == 'medical',
                            hasLuggage: _hasLuggage,
                          );

                          try {
                            final id = await ref
                                .read(rideServiceProvider)
                                .requestRide(request);
                            if (mounted) {
                              setState(() => _activeRideId = id);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Request Sent! Waiting for driver...')),
                              );
                            }
                          } catch (e) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error: $e')),
                              );
                            }
                          }
                        },
                  child: const Text('FIND RIDE'),
                ),
              )
            else
              StreamBuilder<RideRequest>(
                stream:
                    ref.watch(rideServiceProvider).trackRide(_activeRideId!),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Text('Error: ${snapshot.error}');
                  }
                  if (!snapshot.hasData) return const LinearProgressIndicator();

                  final ride = snapshot.data!;

                  if (ride.status == 'cancelled') {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red),
                      ),
                      child: Column(
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.cancel, color: Colors.red),
                              SizedBox(width: 8),
                              Expanded(
                                  child: Text("Ride Cancelled by Driver",
                                      style: TextStyle(
                                          color: Colors.red,
                                          fontWeight: FontWeight.bold))),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                              onPressed: () =>
                                  setState(() => _activeRideId = null),
                              child: const Text("Book Another"))
                        ],
                      ),
                    );
                  }

                  if (ride.status == 'accepted') {
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green),
                      ),
                      child: const Row(children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 8),
                        Text("Driver Accepted!",
                            style: TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold))
                      ]),
                    );
                  }

                  return Column(
                    children: [
                      const LinearProgressIndicator(),
                      const SizedBox(height: 8),
                      Text("Status: ${ride.status.toUpperCase()}",
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextButton(
                          onPressed: () => setState(() => _activeRideId = null),
                          child: const Text("Cancel Request"))
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
