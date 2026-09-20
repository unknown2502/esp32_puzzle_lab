class Coin {
  final double x; // 0.0 … 1.0
  final double y; // 0.0 … 1.0

  const Coin({required this.x, required this.y});

  Coin copyWith({double? x, double? y}) =>
      Coin(x: x ?? this.x, y: y ?? this.y);
}
