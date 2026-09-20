import 'package:flutter/material.dart';
import '../painters/block_painter.dart';

class BlockWidget extends StatelessWidget {
  final String title;

  const BlockWidget({
    super.key,
    required this.title,
  });

  Color getBlockColor() {
    switch (title) {
      case "SETUP":
      case "LOOP":
        return Colors.orange;

      case "IF":
      case "DELAY":
        return Colors.green;

      case "LED ON":
      case "LED OFF":
      case "RELAY":
        return Colors.cyan;

      case "BUTTON":
      case "LDR":
      case "PIR":
        return Colors.blue;

      case "SERVO":
        return Colors.purple;

      default:
        return Colors.deepPurple;
    }
  }

  IconData getBlockIcon() {
    switch (title) {
      case "SETUP":
        return Icons.play_circle;

      case "LOOP":
        return Icons.loop;

      case "IF":
        return Icons.account_tree;

      case "DELAY":
        return Icons.timer;

      case "LED ON":
      case "LED OFF":
        return Icons.lightbulb;

      case "BUTTON":
        return Icons.smart_button;

      case "LDR":
        return Icons.wb_sunny;

      case "PIR":
        return Icons.sensors;

      case "RELAY":
        return Icons.power;

      case "SERVO":
        return Icons.settings;

      default:
        return Icons.extension;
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
            size: const Size(
              220,
              70,
            ),
            painter: BlockPainter(
              getBlockColor(),
            ),
          ),

          Positioned.fill(
            child: Row(
              children: [
                const SizedBox(width: 18),

                Icon(
                  getBlockIcon(),
                  color: Colors.white,
                  size: 26,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    title,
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