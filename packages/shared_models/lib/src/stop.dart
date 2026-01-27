
class Stop {
  final String id;
  final String name;
  final double lat;
  final double lng;
  final DateTime? createdAt;

  Stop({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    this.createdAt,
  });

  factory Stop.fromMap(String id, Map<String, dynamic> data) {
    return Stop(
      id: id,
      name: data['name'] ?? '',
      lat: (data['lat'] as num?)?.toDouble() ?? 0.0,
      lng: (data['lng'] as num?)?.toDouble() ?? 0.0,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as dynamic).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'lat': lat,
      'lng': lng,
      'createdAt': createdAt,
    };
  }
}
