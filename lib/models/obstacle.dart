/// Obstacle types per terrain:
///   road  → 'upper_wall', 'lower_wall', 'pothole'
///   air   → 'bird', 'balloon'
///   water → 'high_wave', 'low_wave'
class Obstacle {
  final double x;    // 0.0 (left) … 1.0 (right)
  final double y;    // 0.0 (top)  … 1.0 (bottom)
  final String type;

  const Obstacle({required this.x, required this.y, required this.type});

  Obstacle copyWith({double? x, double? y, String? type}) => Obstacle(
        x: x ?? this.x,
        y: y ?? this.y,
        type: type ?? this.type,
      );
}
