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
}

final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});
