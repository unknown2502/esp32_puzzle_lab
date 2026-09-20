import 'dart:ui';

class CircuitComponent {
  int id;
  String name;
  Offset position;
  bool selected;

  /// Rotation in degrees: 0, 90, 180, 270
  int rotation;

  /// Whether the component is horizontally flipped
  bool flipped;

  Offset? terminalA;
  Offset? terminalB;

  CircuitComponent({
    required this.id,
    required this.name,
    required this.position,
    this.selected = false,
    this.rotation = 0,
    this.flipped  = false,
    this.terminalA,
    this.terminalB,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'position': {'dx': position.dx, 'dy': position.dy},
      'rotation': rotation,
      'flipped': flipped,
      'terminalA': terminalA == null
          ? null
          : {'dx': terminalA!.dx, 'dy': terminalA!.dy},
      'terminalB': terminalB == null
          ? null
          : {'dx': terminalB!.dx, 'dy': terminalB!.dy},
    };
  }

  factory CircuitComponent.fromJson(Map<String, dynamic> json) {
    Offset? decodeOffset(Map<String, dynamic>? offset) {
      if (offset == null) return null;
      return Offset((offset['dx'] as num).toDouble(),
          (offset['dy'] as num).toDouble());
    }

    return CircuitComponent(
      id: json['id'] as int,
      name: json['name'] as String,
      position: Offset(
        (json['position']['dx'] as num).toDouble(),
        (json['position']['dy'] as num).toDouble(),
      ),
      rotation: json['rotation'] as int,
      flipped: json['flipped'] as bool,
      terminalA: decodeOffset(json['terminalA'] as Map<String, dynamic>?),
      terminalB: decodeOffset(json['terminalB'] as Map<String, dynamic>?),
    );
  }
}
