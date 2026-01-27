// user_model.dart
class UserModel {
  final String uid;
  final String email;
  final String? name; // Added name field
  final String role; // 'student', 'driver', 'admin'
  final int trustScore;
  final List<Map<String, dynamic>> priorityHistory;

  UserModel({
    required this.uid,
    required this.email,
    this.name,
    required this.role,
    this.trustScore = 100,
    this.priorityHistory = const [],
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String id) {
    return UserModel(
      uid: id,
      email: map['email'] ?? '',
      name: map['name'],
      role: map['role'] ?? 'student',
      trustScore: map['trustScore'] ?? 100,
      priorityHistory: List<Map<String, dynamic>>.from(map['priorityHistory'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'role': role,
      'trustScore': trustScore,
      'priorityHistory': priorityHistory,
    };
  }
}

// ride_model.dart
class RideModel {
  final String rideId;
  final String status; // 'pending', 'pooled', 'active', 'completed'
  final List<Passenger> passengers;
  final String? driverId;
  final List<Map<String, double>> currentRoute; // LatLng list

  RideModel({
    required this.rideId,
    required this.status,
    required this.passengers,
    this.driverId,
    this.currentRoute = const [],
  });
  
  Map<String, dynamic> toMap() {
      return {
          'rideId': rideId,
          'status': status,
          'passengers': passengers.map((p) => p.toMap()).toList(),
          'driverId': driverId,
          'currentRoute': currentRoute,
      };
  }
}

class Passenger {
  final String uid;
  final String pickup; // Stop ID or Name
  final String drop;
  final String priorityType; // 'standard', 'medical', 'luggage'
  final bool hasLuggage;

  Passenger({
    required this.uid,
    required this.pickup,
    required this.drop,
    required this.priorityType,
    this.hasLuggage = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'pickup': pickup,
      'drop': drop,
      'priorityType': priorityType,
      'hasLuggage': hasLuggage,
    };
  }
}

// report_model.dart
class ReportModel {
  final String reportId;
  final String driverId;
  final String studentId;
  final String rideId;
  final String reason;
  final DateTime timestamp;
  final String status; // 'pending', 'reviewed'

  ReportModel({
    required this.reportId,
    required this.driverId,
    required this.studentId,
    required this.rideId,
    required this.reason,
    required this.timestamp,
    required this.status,
  });

    Map<String, dynamic> toMap() {
    return {
      'reportId': reportId,
      'driverId': driverId,
      'studentId': studentId,
      'rideId': rideId,
      'reason': reason,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'status': status,
    };
  }
}
