import 'package:flutter/material.dart';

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
    return Container(
      width: 260,
      height: 75,
      decoration: BoxDecoration(
        color: getBlockColor(),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: getBlockColor().withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 15),

          Icon(
            getIcon(),
            color: Colors.white,
            size: 28,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              mainAxisAlignment:
                  MainAxisAlignment.center,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                const Text(
                  "GPIO BLOCK",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  "GPIO $gpio → $action",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          Container(
            width: 35,
            height: 35,
            margin: const EdgeInsets.only(
              right: 12,
            ),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius:
                  BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.settings,
              color: Colors.white,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}