import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_models/shared_models.dart';

class StopsService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  /// Fetches the list of stops from the 'stops' collection.
  /// Returns a stream of list of [Stop] objects.
  Stream<List<Stop>> getStops() {
    return _firestore.collection('stops').snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        return [];
      }
      return snapshot.docs.map((doc) => Stop.fromMap(doc.id, doc.data())).toList();
    });
  }
}

final stopsServiceProvider = Provider<StopsService>((ref) {
  return StopsService();
});

final stopsStreamProvider = StreamProvider<List<Stop>>((ref) {
  return ref.watch(stopsServiceProvider).getStops();
});
