import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import '../../services/stops_service.dart';
import '../widgets/priority_selector.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({super.key});

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  String? _pickupId;
  String? _dropId;
  String _priority = 'standard';
  bool _hasLuggage = false;
  String? _activeRideId;
  int _userTrustScore = 100;

  @override
  void initState() {
    super.initState();
    // In a real app, fetch trust score here
  }

  @override
  Widget build(BuildContext context) {
    // Watch user stream to keep data fresh
    ref.watch(userStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book a Ride'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              ref.read(authProvider.notifier).signOut();
            },
          )
        ],
      ),
      body: _activeRideId == null
          ? StreamBuilder<List<Stop>>(
              stream: ref.watch(stopsServiceProvider).getStops(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final stops = snapshot.data!;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                            labelText: 'Pickup Location', border: OutlineInputBorder()),
                        value: _pickupId,
                        items: stops
                            .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                            .toList(),
                        onChanged: (val) => setState(() => _pickupId = val),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        decoration: const InputDecoration(
                            labelText: 'Drop Location', border: OutlineInputBorder()),
                        value: _dropId,
                        items: stops
                            .map((s) => DropdownMenuItem(value: s.id, child: Text(s.name)))
                            .toList(),
                        onChanged: (val) => setState(() => _dropId = val),
                      ),
                      const SizedBox(height: 24),
                      PrioritySelector(
                        currentTrustScore: _userTrustScore,
                        hasLuggage: _hasLuggage,
                        onPriorityChanged: (val) => setState(() => _priority = val),
                        onLuggageChanged: (val) => setState(() => _hasLuggage = val),
                      ),
                      const SizedBox(height: 32),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                              onPressed: (_pickupId == null || _dropId == null)
                                  ? null
                                  : () async {
                                      final user = FirebaseAuth.instance.currentUser;
                                      if (user == null || user.uid.isEmpty) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Please login to book a ride')),
                                        );
                                        return;
                                      }
                                      final userEmail = user.email ?? 'Guest';
                                      final userId = userEmail; 

                                      // Get real name from Firestore via provider
                                      final userModelAsync = ref.read(userStreamProvider);
                                      final String studentName = userModelAsync.value?.name ?? userEmail.split('@')[0];
                                  
                                      // Find the selected stop objects
                                      final pickupStop = stops.firstWhere((s) => s.id == _pickupId);
                                      final dropStop = stops.firstWhere((s) => s.id == _dropId);

                                      final request = RideRequest(
                                        id: '', 
                                        studentId: userId,
                                        studentName: studentName, 
                                        pickup: pickupStop.name,
                                        drop: dropStop.name,
                                        priorityScore: 5.0,
                                        status: 'pending',
                                        createdAt: DateTime.now(),
                                        isMedical: _priority == 'medical',
                                        hasLuggage: _hasLuggage,
                                        pickupLat: pickupStop.lat,
                                        pickupLng: pickupStop.lng,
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
                      ),
                    ],
                  ),
                );
              },
            )
          : StreamBuilder<RideRequest>(
              stream: ref.watch(rideServiceProvider).trackRide(_activeRideId!),
              builder: (context, snapshot) {
                if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final ride = snapshot.data!;
                return Center(
                   child: Padding(
                     padding: const EdgeInsets.all(16.0),
                     child: Column(
                       mainAxisAlignment: MainAxisAlignment.center,
                       children: [
                          Text('Ride Status: ${ride.status.toUpperCase()}', style: Theme.of(context).textTheme.headlineSmall),
                          const SizedBox(height: 20),
                          Text('Pickup: ${ride.pickup}'),
                          Text('Drop: ${ride.drop}'),
                          const SizedBox(height: 40),
                          // Add Cancel Button logic if needed
                       ],
                     ),
                   )
                );
              }, 
            ),
    );
  }
}
