import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/wire_model.dart';
import '../models/component_model.dart';
import 'component_widget.dart' show terminalLocalOffset, componentSize;

// Legacy fallback unrotated terminal offsets (for 2-pin default components)
const Offset _termAUnrotated = Offset(7,   40);
const Offset _termBUnrotated = Offset(133, 40);


class WirePainter extends CustomPainter {
  final List<WireModel> wires;
  final Offset esp32Pos;
  final List<CircuitComponent> components;
  final int selectedWireId;
  final double scale;
  final double animationProgress;

  final Offset? tempStart;
  final Offset? tempEnd;

  WirePainter({
    required this.wires,
    required this.esp32Pos,
    required this.components,
    this.selectedWireId = -1,
    this.scale = 1.0,
    this.tempStart,
    this.tempEnd,
    this.animationProgress = 0.0,
    super.repaint,
  });

  // ── Resolve anchor → workspace pixel ──────────────────────────────
  Offset? resolveAnchor(WireAnchor anchor) {
    if (anchor.type == AnchorType.esp32Pin) {
      return esp32Pos + anchor.pinLocalOffset!;
    }

    // Component terminal — recompute with current rotation
    try {
      final comp = components.firstWhere((c) => c.id == anchor.componentId);

      // Look up the terminal's raw unrotated, unflipped offset
      final Offset? namedOffset =
          terminalLocalOffset(comp.name, anchor.terminalName ?? 'A',
              flipped: false);

      // Fall back to legacy A/B offsets if lookup fails
      final Offset raw = namedOffset ??
          (anchor.terminalName == 'A' ? _termAUnrotated : _termBUnrotated);

      // Component size (may differ from default 140×80 for multi-pin parts)
      final Size sz = componentSize(comp.name);

      // Get offset relative to the center of the component
      final double cx = sz.width / 2;
      final double cy = sz.height / 2;
      final double localX = raw.dx - cx;
      final double localY = raw.dy - cy;

      // Rotate around center (0, 0) by comp.rotation
      final double rad = comp.rotation * math.pi / 180;
      final double cos = math.cos(rad);
      final double sin = math.sin(rad);
      final double rotX = localX * cos - localY * sin;
      final double rotY = localX * sin + localY * cos;

      // Flip horizontally if comp.flipped is true
      final double finalX = comp.flipped ? -rotX : rotX;
      final double finalY = rotY;

      // Translate back to scene space relative to component center
      return Offset(
        comp.position.dx + cx + finalX,
        comp.position.dy + cy + finalY,
      );
    } catch (_) {
      return null; // component deleted
    }
  }

  // ── Build the full point list for a wire ──────────────────────────
  List<Offset> _wirePoints(WireModel wire) {
    final Offset? start = resolveAnchor(wire.startAnchor);
    final Offset? end   = resolveAnchor(wire.endAnchor);
    if (start == null || end == null) return [];
    return [start, ...wire.bendPoints, end];
  }

  // ── Hit-test: is [tap] within [threshold] of any segment? ─────────
  /// Returns the id of the closest wire within threshold, or -1.
  static int findWireAt(
    Offset tap,
    List<WireModel> wires,
    Offset esp32Pos,
    List<CircuitComponent> components, {
    double threshold = 10,
  }) {
    final painter = WirePainter(
      wires: wires,
      esp32Pos: esp32Pos,
      components: components,
    );

    int bestId = -1;
    double bestDist = threshold;

    for (final wire in wires) {
      final pts = painter._wirePoints(wire);
      for (int i = 0; i < pts.length - 1; i++) {
        final double d = _distToSegment(tap, pts[i], pts[i + 1]);
        if (d < bestDist) {
          bestDist = d;
          bestId = wire.id;
        }
      }
    }
    return bestId;
  }

  /// Point-to-segment distance.
  static double _distToSegment(Offset p, Offset a, Offset b) {
    final double dx = b.dx - a.dx;
    final double dy = b.dy - a.dy;
    final double lenSq = dx * dx + dy * dy;
    if (lenSq == 0) return (p - a).distance;
    double t = ((p.dx - a.dx) * dx + (p.dy - a.dy) * dy) / lenSq;
    t = t.clamp(0.0, 1.0);
    final Offset proj = Offset(a.dx + t * dx, a.dy + t * dy);
    return (p - proj).distance;
  }

  @override
  void paint(Canvas canvas, Size size) {
    // ── Completed wires ────────────────────────────────────────────
    for (final wire in wires) {
      final pts = _wirePoints(wire);
      if (pts.length < 2) continue;

      final bool isSelected = wire.id == selectedWireId;

      // Pulsating Glow behind selected wire
      if (isSelected) {
        final double pulseScale = 1.0 + 0.22 * math.sin(animationProgress * 2 * math.pi);
        final Paint glowPaint = Paint()
          ..color = Colors.yellowAccent.withValues(alpha: 0.18 + 0.12 * math.sin(animationProgress * 2 * math.pi))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10 * pulseScale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        final Path glowPath = Path()..moveTo(pts.first.dx, pts.first.dy);
        for (int i = 1; i < pts.length; i++) {
          glowPath.lineTo(pts[i].dx, pts[i].dy);
        }
        canvas.drawPath(glowPath, glowPaint);
      }

      final Paint wirePaint = Paint()
        ..color = isSelected ? Colors.yellowAccent : wire.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isSelected ? 4 : 3) / (scale > 0 ? scale : 1.0)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final Path path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (int i = 1; i < pts.length; i++) {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
      canvas.drawPath(path, wirePaint);

      // Joint dots at endpoints
      final Paint jointPaint = Paint()
        ..color = isSelected ? Colors.yellowAccent : wire.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pts.first, 4, jointPaint);
      canvas.drawCircle(pts.last,  4, jointPaint);

      // Flowing electric current animation along the completed wire
      _drawWireCurrent(canvas, pts, wire.color);
    }

    // ── Animated Preview wire while drawing (marching ants effect) ──
    if (tempStart != null && tempEnd != null) {
      const double dashLength = 10;
      const double gapLength  = 6;

      final Paint tempPaint = Paint()
        ..color = Colors.cyanAccent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 / (scale > 0 ? scale : 1.0)
        ..strokeCap = StrokeCap.round;

      final double dx = tempEnd!.dx - tempStart!.dx;
      final double dy = tempEnd!.dy - tempStart!.dy;
      final double totalLength = Offset(dx, dy).distance;

      if (totalLength > 0) {
        // Shift starting offset by animationProgress to create movement
        final double initialShift = (animationProgress * (dashLength + gapLength)) % (dashLength + gapLength);
        double drawn = -initialShift;
        while (drawn < totalLength) {
          final double segStart = drawn.clamp(0.0, totalLength);
          final double segEnd = (drawn + dashLength).clamp(0.0, totalLength);
          if (segEnd > segStart) {
            final double t1 = segStart / totalLength;
            final double t2 = segEnd / totalLength;
            canvas.drawLine(
              Offset(tempStart!.dx + dx * t1, tempStart!.dy + dy * t1),
              Offset(tempStart!.dx + dx * t2, tempStart!.dy + dy * t2),
              tempPaint,
            );
          }
          drawn += dashLength + gapLength;
        }
      }
    }
  }

  // Draw moving electric charge pulses along the completed wire
  void _drawWireCurrent(Canvas canvas, List<Offset> pts, Color wireColor) {
    // Disable moving electric charge dots per user request
  }

  @override
  bool shouldRepaint(covariant WirePainter old) {
    final bool needsAnim = selectedWireId != -1 || (tempStart != null && tempEnd != null);
    final bool animChanged = needsAnim && (old.animationProgress != animationProgress);
    return old.esp32Pos      != esp32Pos      ||
           old.components    != components    ||
           old.wires         != wires         ||
           old.selectedWireId != selectedWireId ||
           old.tempStart     != tempStart     ||
           old.tempEnd       != tempEnd       ||
           old.scale         != scale ||
           animChanged;
  }
}
