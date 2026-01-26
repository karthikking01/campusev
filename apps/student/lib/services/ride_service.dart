import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';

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
    return _firestore
        .collection('ride_requests')
        .doc(rideId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) throw Exception('Ride not found');
      return RideRequest.fromMap(doc.data()!, doc.id);
    });
  }

  /// Cancel a ride request by the student.
  /// Applies a -3 trust score penalty to discourage frivolous bookings.
  Future<void> cancelRide(String rideId, String studentId) async {
    try {
      // Update ride status
      await _firestore.collection('ride_requests').doc(rideId).update({
        'status': 'cancelled_by_student',
      });
      
      // Apply penalty to trust score
      await _updateTrustScore(studentId, -3);
    } catch (e) {
      throw Exception('Failed to cancel ride: $e');
    }
  }

  /// Updates student's trust score (capped at 0-100)
  Future<void> _updateTrustScore(String studentId, int delta) async {
    final userDoc = _firestore.collection('users').doc(studentId);
    final userSnapshot = await userDoc.get();
    
    int currentScore = 50; // Default for new users
    if (userSnapshot.exists) {
      currentScore = (userSnapshot.data()?['trustScore'] ?? 50) as int;
    }
    
    int newScore = (currentScore + delta).clamp(0, 100);
    
    if (userSnapshot.exists) {
      await userDoc.update({'trustScore': newScore});
    } else {
      await userDoc.set({'trustScore': newScore, 'email': studentId});
    }
  }
}

final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});
