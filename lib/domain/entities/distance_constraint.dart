class DistanceConstraint {
  final String id;
  final String pointAId;
  final String pointBId;
  final double distanceMeters;

  const DistanceConstraint({
    required this.id,
    required this.pointAId,
    required this.pointBId,
    required this.distanceMeters,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'pointAId': pointAId,
        'pointBId': pointBId,
        'distanceMeters': distanceMeters,
      };

  factory DistanceConstraint.fromJson(Map<String, dynamic> json) =>
      DistanceConstraint(
        id: json['id'] as String,
        pointAId: json['pointAId'] as String,
        pointBId: json['pointBId'] as String,
        distanceMeters: (json['distanceMeters'] as num).toDouble(),
      );
}
