import 'package:flutter/material.dart';

class BlockPainter extends CustomPainter {
  final Color color;

  BlockPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint =
        Paint()
          ..color = color
          ..style = PaintingStyle.fill;

    final path = Path();

    path.moveTo(0, 15);

    path.quadraticBezierTo(0, 0, 15, 0);

    path.lineTo(60, 0);

    // top notch
    path.lineTo(75, 0);
    path.lineTo(85, 10);
    path.lineTo(115, 10);
    path.lineTo(125, 0);

    path.lineTo(size.width - 15, 0);

    path.quadraticBezierTo(
      size.width,
      0,
      size.width,
      15,
    );

    path.lineTo(
      size.width,
      size.height - 15,
    );

    path.quadraticBezierTo(
      size.width,
      size.height,
      size.width - 15,
      size.height,
    );

    // bottom connector
    path.lineTo(125, size.height);

    path.lineTo(
      115,
      size.height - 10,
    );

    path.lineTo(
      85,
      size.height - 10,
    );

    path.lineTo(
      75,
      size.height,
    );

    path.lineTo(15, size.height);

    path.quadraticBezierTo(
      0,
      size.height,
      0,
      size.height - 15,
    );

    path.close();

    canvas.drawShadow(
      path,
      Colors.black,
      8,
      false,
    );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) {
    return false;
  }
}