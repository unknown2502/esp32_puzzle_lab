import 'package:flutter/material.dart';

class WorkspaceGrid extends StatelessWidget {
  final double scale;
  const WorkspaceGrid({super.key, this.scale = 1.0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: GridPainter(scale: scale),
      size: Size.infinite,
    );
  }
}

class GridPainter extends CustomPainter {
  final double scale;
  const GridPainter({this.scale = 1.0});

  @override
  void paint(Canvas canvas, Size size) {
    const double gridSize = 40.0;
    const double majorFactor = 4.0;
    const Color minorColor = Color(0x22FFFFFF);
    const Color majorColor = Color(0x40FFFFFF);

    final Paint minorPaint = Paint()
      ..color = minorColor
      ..strokeWidth = 1.0 / (scale > 0 ? scale : 1.0);

    final Paint majorPaint = Paint()
      ..color = majorColor
      ..strokeWidth = 1.5 / (scale > 0 ? scale : 1.0);

    final double majorStep = gridSize * majorFactor;

    for (double x = 0; x <= size.width; x += gridSize) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        (x % majorStep == 0) ? majorPaint : minorPaint,
      );
    }

    for (double y = 0; y <= size.height; y += gridSize) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        (y % majorStep == 0) ? majorPaint : minorPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant GridPainter oldDelegate) {
    return oldDelegate.scale != scale;
  }
}