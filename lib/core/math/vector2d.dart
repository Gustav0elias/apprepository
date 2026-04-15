import 'dart:math' as math;

class Vector2D {
  final double x;
  final double y;

  const Vector2D(this.x, this.y);
  static const zero = Vector2D(0, 0);

  Vector2D operator +(Vector2D other) => Vector2D(x + other.x, y + other.y);
  Vector2D operator -(Vector2D other) => Vector2D(x - other.x, y - other.y);
  Vector2D operator *(double scalar) => Vector2D(x * scalar, y * scalar);
  Vector2D operator /(double scalar) => Vector2D(x / scalar, y / scalar);

  double get length => math.sqrt(x * x + y * y);
  double get lengthSquared => x * x + y * y;

  Vector2D get normalized {
    final len = length;
    if (len == 0) return zero;
    return this / len;
  }

  double dot(Vector2D other) => x * other.x + y * other.y;
  double cross(Vector2D other) => x * other.y - y * other.x;

  double distanceTo(Vector2D other) => (this - other).length;
  double distanceSquaredTo(Vector2D other) => (this - other).lengthSquared;

  double angleTo(Vector2D other) {
    final d = dot(other) / (length * other.length);
    return math.acos(d.clamp(-1.0, 1.0));
  }

  Vector2D rotate(double radians) {
    final cos = math.cos(radians);
    final sin = math.sin(radians);
    return Vector2D(x * cos - y * sin, x * sin + y * cos);
  }

  Vector2D get perpendicular => Vector2D(-y, x);

  static Vector2D lerp(Vector2D a, Vector2D b, double t) =>
      a + (b - a) * t;

  double distanceToLineSegment(Vector2D a, Vector2D b) {
    final ab = b - a;
    final ap = this - a;
    final t = (ap.dot(ab) / ab.lengthSquared).clamp(0.0, 1.0);
    final closest = a + ab * t;
    return distanceTo(closest);
  }

  Vector2D snapToAngle(Vector2D origin, double snapDegrees) {
    final delta = this - origin;
    final angle = math.atan2(delta.y, delta.x);
    final snapRadians = snapDegrees * math.pi / 180;
    final snapped = (angle / snapRadians).round() * snapRadians;
    final len = delta.length;
    return origin + Vector2D(math.cos(snapped) * len, math.sin(snapped) * len);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is Vector2D && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'Vector2D($x, $y)';
}
