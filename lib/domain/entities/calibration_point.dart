class CalibrationPoint {
  final String id;
  final double imageX;
  final double imageY;
  final double? realX;
  final double? realY;
  final String? label;

  const CalibrationPoint({
    required this.id,
    required this.imageX,
    required this.imageY,
    this.realX,
    this.realY,
    this.label,
  });

  bool get hasRealCoordinates => realX != null && realY != null;

  CalibrationPoint copyWith({
    String? id,
    double? imageX,
    double? imageY,
    double? realX,
    double? realY,
    String? label,
  }) =>
      CalibrationPoint(
        id: id ?? this.id,
        imageX: imageX ?? this.imageX,
        imageY: imageY ?? this.imageY,
        realX: realX ?? this.realX,
        realY: realY ?? this.realY,
        label: label ?? this.label,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'imageX': imageX,
        'imageY': imageY,
        'realX': realX,
        'realY': realY,
        'label': label,
      };

  factory CalibrationPoint.fromJson(Map<String, dynamic> json) =>
      CalibrationPoint(
        id: json['id'] as String,
        imageX: (json['imageX'] as num).toDouble(),
        imageY: (json['imageY'] as num).toDouble(),
        realX: (json['realX'] as num?)?.toDouble(),
        realY: (json['realY'] as num?)?.toDouble(),
        label: json['label'] as String?,
      );
}
