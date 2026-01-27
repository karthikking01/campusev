class RideRequest {
  final String id;
  final String studentId;
  final String studentName;
  final String pickup;
  final String drop;
  final double priorityScore;
  final String status; // 'pending', 'accepted', 'completed'
  final DateTime createdAt;
  final bool isMedical;
  final bool hasLuggage;
  final String? driverId;
  // Location data
  final double pickupLat;
  final double pickupLng;

  RideRequest({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.pickup,
    required this.drop,
    required this.priorityScore,
    this.status = 'pending',
    required this.createdAt,
    this.isMedical = false,
    this.hasLuggage = false,
    this.driverId,
    this.pickupLat = 0.0,
    this.pickupLng = 0.0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'studentName': studentName,
      'pickup': pickup,
      'drop': drop,
      'priorityScore': priorityScore,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'isMedical': isMedical,
      'hasLuggage': hasLuggage,
      'driverId': driverId,
      'pickupLat': pickupLat,
      'pickupLng': pickupLng,
    };
  }

  factory RideRequest.fromMap(Map<String, dynamic> map, String docId) {
    return RideRequest(
      id: docId,
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? 'Unknown',
      pickup: map['pickup'] ?? '',
      drop: map['drop'] ?? '',
      priorityScore: (map['priorityScore'] ?? 0).toDouble(),
      status: map['status'] ?? 'pending',
      createdAt: _parseDateTime(map['createdAt']),
      isMedical: map['isMedical'] ?? false,
      hasLuggage: map['hasLuggage'] ?? false,
      driverId: map['driverId'],
      pickupLat: (map['pickupLat'] ?? 0.0).toDouble(),
      pickupLng: (map['pickupLng'] ?? 0.0).toDouble(),
    );
  }

  static DateTime _parseDateTime(dynamic val) {
    if (val is String) {
      return DateTime.tryParse(val) ?? DateTime.now();
    }
    if (val == null) return DateTime.now();
    try {
      // Handle Firestore Timestamp via dynamic invocation
      return (val as dynamic).toDate();
    } catch (_) {
      return DateTime.now();
    }
  }
}
