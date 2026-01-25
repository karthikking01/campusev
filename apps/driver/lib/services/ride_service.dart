import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';

class RideService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<RideRequest>> getRideRequests() {
    return _firestore
        .collection('ride_requests')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((snapshot) {
      print('DRIVER STREAM: Found ${snapshot.docs.length} documents');
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return RideRequest.fromMap(data, doc.id);
      }).toList();
    });
  }

  Future<void> updateRequestStatus(String id, String status) async {
    try {
      await _firestore.collection('ride_requests').doc(id).update({
        'status': status,
      });
    } catch (e) {
      print('Error updating status: $e');
      throw e;
    }
  }
}

final rideServiceProvider = Provider<RideService>((ref) {
  return RideService();
});

final rideRequestsStreamProvider = StreamProvider<List<RideRequest>>((ref) {
  final service = ref.watch(rideServiceProvider);
  return service.getRideRequests();
});
