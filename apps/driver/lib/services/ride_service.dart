import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';

import 'package:firebase_auth/firebase_auth.dart';

class RideService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get ride requests filtered by driver type
  /// - EV drivers: isMedical = false (regular rides)
  /// - Ambulance drivers: isMedical = true (medical emergencies)
  Stream<List<RideRequest>> getRideRequestsForDriverType({required bool isMedical}) {
    return _firestore
        .collection('ride_requests')
        .where('status', isEqualTo: 'pending')
        .where('isMedical', isEqualTo: isMedical)
        .snapshots()
        .map((snapshot) {
      print('DRIVER STREAM: Found ${snapshot.docs.length} ${isMedical ? "medical" : "regular"} requests');
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return RideRequest.fromMap(data, doc.id);
      }).toList();
    });
  }

  Future<void> updateDriverLocation(double lat, double lng) async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      await _firestore.collection('drivers').doc(user.uid).set({
        'driverId': user.uid,
        'email': user.email ?? 'unknown',
        'lat': lat,
        'lng': lng,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      print('Error updating location: $e');
    }
  }

  Future<void> updateRequestStatus(String id, String status) async {
    try {
      final updateData = {
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      if (status == 'accepted') {
        final user = _auth.currentUser;
        if (user != null) {
          updateData['driverId'] = user.uid;
        }
      }

      await _firestore.collection('ride_requests').doc(id).update(updateData);
    } catch (e) {
      print('Error updating status: $e');
      throw e;
    }
  }

  Future<void> acceptRide(String id) async {
    await updateRequestStatus(id, 'accepted');
  }

  Future<void> rejectRide(String id) async {
    // Get the ride to retrieve studentId for penalty
    final rideDoc = await _firestore.collection('ride_requests').doc(id).get();
    if (rideDoc.exists) {
      final studentId = rideDoc.data()!['studentId'] as String;
      // Penalize student -2 for rejected ride (may indicate poor request quality)
      await _updateTrustScore(studentId, -2);
    }
    await updateRequestStatus(id, 'rejected');
  }

  Future<void> completeRide(String id) async {
    try {
      // Get the ride to retrieve studentId
      final rideDoc = await _firestore.collection('ride_requests').doc(id).get();
      if (!rideDoc.exists) throw Exception('Ride not found');
      
      final studentId = rideDoc.data()!['studentId'] as String;
      
      // Update ride status to completed
      await _firestore.collection('ride_requests').doc(id).update({
        'status': 'completed',
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Reward student +5 for completed ride
      await _updateTrustScore(studentId, 5);
    } catch (e) {
      print('Error completing ride: $e');
      rethrow;
    }
  }

  /// Updates a student's trust score with the given delta.
  /// Trust Score Algorithm:
  /// - Capped at 0 (min) to 100 (max)
  /// - +5 for completed rides (rewards reliability)
  /// - -2 for rejected rides (may indicate poor request quality)
  /// - -3 for student cancellations (discourages frivolous bookings)
  Future<void> _updateTrustScore(String studentId, int delta) async {
    final userDoc = _firestore.collection('users').doc(studentId);
    final userSnapshot = await userDoc.get();
    
    int currentScore = 100; // Default starting score for new users
    if (userSnapshot.exists) {
      currentScore = (userSnapshot.data()?['trustScore'] ?? 100) as int;
    }
    
    // Calculate new score with bounds
    int newScore = (currentScore + delta).clamp(0, 100);
    
    if (userSnapshot.exists) {
      await userDoc.update({'trustScore': newScore});
    } else {
      await userDoc.set({'trustScore': newScore, 'email': studentId});
    }
  }

  /// Public method for student cancellations (called from student app)
  Future<void> cancelRideByStudent(String id) async {
    final rideDoc = await _firestore.collection('ride_requests').doc(id).get();
    if (rideDoc.exists) {
      final studentId = rideDoc.data()!['studentId'] as String;
      // Penalize student -3 for cancellation
      await _updateTrustScore(studentId, -3);
    }
    await updateRequestStatus(id, 'cancelled_by_student');
  }

  Stream<List<RideRequest>> getActiveRides() {
    return _firestore
        .collection('ride_requests')
        .where('status', isEqualTo: 'accepted')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return RideRequest.fromMap(data, doc.id);
      }).toList();
    });
  }
}

final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});

/// Stream provider that filters ride requests by driver type
/// - Pass `true` for ambulance drivers (medical emergencies)
/// - Pass `false` for EV drivers (regular rides)
final rideRequestsStreamProvider = StreamProvider.family<List<RideRequest>, bool>((ref, isMedical) {
  final service = ref.watch(rideServiceProvider);
  return service.getRideRequestsForDriverType(isMedical: isMedical);
});

final activeRidesStreamProvider = StreamProvider<List<RideRequest>>((ref) {
  final service = ref.watch(rideServiceProvider);
  return service.getActiveRides();
});
