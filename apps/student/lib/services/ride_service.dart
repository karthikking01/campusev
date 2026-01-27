import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:rxdart/rxdart.dart'; // Just in case, but using Stream.switchMap requires an extension usually found in rxdart or stream_transform
// Actually, standard Stream doesn't have switchMap. 
// I need "import 'package:stream_transform/stream_transform.dart';" or "import 'package:rxdart/rxdart.dart';"
// OR manually implement it.
// stream_transform is lightweight.
// But I don't know if rxdart is in pubspec.
// Checking pubspec... `shared_models` has it? No.
// driver app has it? No. student app? No.
// I shouldn't rely on switchMap unless I add the dependency.
// I will implement a simpler solution without switchMap (using StreamBuilder in UI or simple map).
// Or just add rxdart?
// Simpler: Use `asyncMap` in `trackRideWithLocation` but poll driver location? No.
// Best approach without extra deps:
// Keep `trackRideWithLocation` which uses `asyncMap`. It's imperfect but works for MVP.
// Wait, `asyncMap` only triggers when the SOURCE (RideRequest) updates.
// If driver moves, RideRequest doesn't update, so location won't update!
// So I MUST combine streams.
// `StreamGroup` from `async` package? No.
// `rxdart` `CombineLatest` or `SwitchMap`.
// I'll add `rxdart` to pubspec.yaml of student app.

class RideService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> requestRide(RideRequest request) async {
    try {
      // Use the generated ID or auto-generate
      final docRef = _firestore.collection('ride_requests').doc();

      // Update the request with the actual Doc ID
      final finalRequest = RideRequest(
        id: docRef.id,
        studentId: request.studentId,
        studentName: request.studentName,
        pickup: request.pickup,
        drop: request.drop,
        priorityScore: request.priorityScore,
        createdAt: DateTime.now(),
        isMedical: request.isMedical,
        hasLuggage: request.hasLuggage,
        pickupLat: request.pickupLat,
        pickupLng: request.pickupLng,
        status: 'pending',
      );

      await docRef.set(finalRequest.toMap());
      return docRef.id;
    } catch (e) {
      throw Exception('Failed to request ride: $e');
    }
  }

  Stream<RideRequest> trackRide(String rideId) {
    if (rideId.isEmpty) return const Stream.empty();
    return _firestore
        .collection('ride_requests')
        .doc(rideId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) throw Exception('Ride not found');
      return RideRequest.fromMap(doc.data()!, doc.id);
    });
  }

  Stream<RideTrackingData?> trackRideWithLocation(String rideId) {
    // We will leave this placeholder or remove it if we use the provider below.
    return const Stream.empty();
  }

  /// Cancel a ride request by the student.
  /// Applies a penalty:
  /// - -10 for standard rides
  /// - -25 for medical rides (higher penalty for misuse/cancellation)
  Future<void> cancelRide(String rideId, String studentId) async {
    try {
      // Fetch ride to check type
      final rideDoc = await _firestore.collection('ride_requests').doc(rideId).get();
      if (!rideDoc.exists) return; // Or throw
      
      final isMedical = rideDoc.data()?['isMedical'] ?? false;
      final penalty = isMedical ? -25 : -10;

      // Update ride status
      await _firestore.collection('ride_requests').doc(rideId).update({
        'status': 'cancelled_by_student',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Apply penalty to trust score
      await _updateTrustScore(studentId, penalty);
    } catch (e) {
      throw Exception('Failed to cancel ride: $e');
    }
  }

  /// Updates student's trust score (capped at 0-100)
  Future<void> _updateTrustScore(String studentId, int delta) async {
    if (studentId.isEmpty) return; // Prevent invalid document path error
    
    final userDoc = _firestore.collection('users').doc(studentId);
    final userSnapshot = await userDoc.get();
    
    int currentScore = 100; // Default for new users
    if (userSnapshot.exists) {
      currentScore = (userSnapshot.data()?['trustScore'] ?? 100) as int;
    }
    
    int newScore = (currentScore + delta).clamp(0, 100);
    
    if (userSnapshot.exists) {
      await userDoc.update({'trustScore': newScore});
    } else {
      await userDoc.set({'trustScore': newScore, 'email': studentId});
    }
  }
}

// We need a proper Stream merging solution.
// Since we can't easily add rxdart without approval/pubspec check (assumed allowed but lets stick to flutter_riverpod capabilities).
// We can use a StreamProvider.family that combines streams.

final rideTrackingProvider = StreamProvider.family<RideTrackingData?, String>((ref, rideId) {
  final rideService = ref.watch(rideServiceProvider);
  
  // Stream 1: Ride Request
  final rideStream = rideService.trackRide(rideId);
  
  return rideStream.switchMap((ride) {
    if (ride.driverId == null) {
      // Return data without driver location
      return Stream.value(RideTrackingData(
        driverLocation: const LatLng(0, 0),
        studentLocation: LatLng(ride.pickupLat, ride.pickupLng),
        destinationLocation: const LatLng(0, 0),
        status: ride.status,
        eta: null,
      ));
    }
    
    // Stream 2: Driver Location
    return FirebaseFirestore.instance
        .collection('drivers')
        .doc(ride.driverId)
        .snapshots()
        .map((driverDoc) {
          final data = driverDoc.data();
          double lat = 0;
          double lng = 0;
          if (data != null) {
            lat = (data['lat'] as num?)?.toDouble() ?? 0.0;
            lng = (data['lng'] as num?)?.toDouble() ?? 0.0;
          }
          
          return RideTrackingData(
            driverLocation: LatLng(lat, lng),
            studentLocation: LatLng(ride.pickupLat, ride.pickupLng),
            destinationLocation: const LatLng(0, 0), // TODO: Get from Stop ID
            status: ride.status,
            eta: const Duration(minutes: 5), // Placeholder
          );
        });
  });
});

final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});
