import 'dart:math' as math;

class Vertex {
  final String id;
  final double x;
  final double y;

  const Vertex({required this.id, required this.x, required this.y});

  Vertex copyWith({String? id, double? x, double? y}) =>
      Vertex(id: id ?? this.id, x: x ?? this.x, y: y ?? this.y);

  double distanceTo(Vertex other) {
    final dx = x - other.x;
    final dy = y - other.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  Vertex operator +(Vertex other) => Vertex(id: id, x: x + other.x, y: y + other.y);
  Vertex operator -(Vertex other) => Vertex(id: id, x: x - other.x, y: y - other.y);
  Vertex operator *(double scalar) => Vertex(id: id, x: x * scalar, y: y * scalar);

  Map<String, dynamic> toJson() => {'id': id, 'x': x, 'y': y};

  factory Vertex.fromJson(Map<String, dynamic> json) => Vertex(
        id: json['id'] as String,
        x: (json['x'] as num).toDouble(),
        y: (json['y'] as num).toDouble(),
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Vertex && id == other.id && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(id, x, y);

  @override
  String toString() => 'Vertex($id, $x, $y)';
}
