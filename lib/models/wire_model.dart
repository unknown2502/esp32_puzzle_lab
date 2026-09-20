import 'package:flutter/material.dart';

/// Which kind of endpoint an anchor describes.
enum AnchorType { esp32Pin, componentTerminal }

class WireAnchor {
  final AnchorType type;

  // ── ESP32 pin anchor ──────────────────────────────────────────────
  final String? pinName;
  final Offset? pinLocalOffset;

  // ── Component terminal anchor ─────────────────────────────────────
  final int? componentId;

  /// "A" or "B" — rotation-independent; position is recomputed each frame.
  final String? terminalName;

  const WireAnchor.esp32Pin({
    required String pin,
    required Offset localOffset,
  })  : type = AnchorType.esp32Pin,
        pinName = pin,
        pinLocalOffset = localOffset,
        componentId = null,
        terminalName = null;

  const WireAnchor.componentTerminal({
    required int id,
    required String terminal,
  })  : type = AnchorType.componentTerminal,
        componentId = id,
        terminalName = terminal,
        pinName = null,
        pinLocalOffset = null;

  Map<String, dynamic> toJson() {
    return {
      'type': type.toString().split('.').last,
      'pinName': pinName,
      'pinLocalOffset': pinLocalOffset == null
          ? null
          : {'dx': pinLocalOffset!.dx, 'dy': pinLocalOffset!.dy},
      'componentId': componentId,
      'terminalName': terminalName,
    };
  }

  static WireAnchor fromJson(Map<String, dynamic> json) {
    final typeValue = json['type'] as String?;
    if (typeValue == 'esp32Pin') {
      final localOffset = json['pinLocalOffset'] as Map<String, dynamic>?;
      return WireAnchor.esp32Pin(
        pin: json['pinName'] as String,
        localOffset: Offset(
          (localOffset?['dx'] as num).toDouble(),
          (localOffset?['dy'] as num).toDouble(),
        ),
      );
    }

    if (typeValue == 'componentTerminal') {
      return WireAnchor.componentTerminal(
        id: json['componentId'] as int,
        terminal: json['terminalName'] as String,
      );
    }

    throw ArgumentError('Unknown WireAnchor type: $typeValue');
  }
}

class WireModel {
  final int id;
  final WireAnchor startAnchor;
  final WireAnchor endAnchor;
  final Color color;
  final List<Offset> bendPoints;

  WireModel({
    required this.id,
    required this.startAnchor,
    required this.endAnchor,
    required this.color,
    this.bendPoints = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'startAnchor': startAnchor.toJson(),
      'endAnchor': endAnchor.toJson(),
      'color': color.toARGB32(),
      'bendPoints': bendPoints
          .map((point) => {'dx': point.dx, 'dy': point.dy})
          .toList(),
    };
  }

  factory WireModel.fromJson(Map<String, dynamic> json) {
    final bendList = json['bendPoints'] as List<dynamic>?;
    return WireModel(
      id: json['id'] as int,
      startAnchor: WireAnchor.fromJson(
          json['startAnchor'] as Map<String, dynamic>),
      endAnchor:
          WireAnchor.fromJson(json['endAnchor'] as Map<String, dynamic>),
      color: Color(json['color'] as int),
      bendPoints: bendList == null
          ? []
          : bendList
              .map((item) => item as Map<String, dynamic>)
              .map((point) => Offset(
                    (point['dx'] as num).toDouble(),
                    (point['dy'] as num).toDouble(),
                  ))
              .toList(),
    );
  }
}
