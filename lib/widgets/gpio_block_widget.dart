import 'package:flutter/material.dart';
import '../painters/block_painter.dart';

class GPIOBlockWidget extends StatelessWidget {
  final int gpio;
  final String action;

  const GPIOBlockWidget({
    super.key,
    required this.gpio,
    required this.action,
  });

  Color getBlockColor() {
    switch (action) {
      case "HIGH":
        return Colors.green;

      case "LOW":
        return Colors.red;

      case "READ":
        return Colors.blue;

      case "PWM":
        return Colors.orange;

      default:
        return Colors.teal;
    }
  }

  IconData getIcon() {
    switch (action) {
      case "HIGH":
        return Icons.flash_on;

      case "LOW":
        return Icons.flash_off;

      case "READ":
        return Icons.visibility;

      case "PWM":
        return Icons.speed;

      default:
        return Icons.memory;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 70,
      child: Stack(
        children: [
          CustomPaint(
            size: const Size(220, 70),
            painter: BlockPainter(getBlockColor()),
          ),
          Positioned.fill(
            child: Row(
              children: [
                const SizedBox(width: 18),
                Icon(
                  getIcon(),
                  color: Colors.white,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "GPIO $gpio $action",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}