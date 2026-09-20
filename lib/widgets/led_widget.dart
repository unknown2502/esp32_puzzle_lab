import 'package:flutter/material.dart';

class LEDWidget extends StatelessWidget {
  final VoidCallback? onLeftTerminal;
  final VoidCallback? onRightTerminal;

  const LEDWidget({
    super.key,
    this.onLeftTerminal,
    this.onRightTerminal,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 80,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 35,
            child: GestureDetector(
              onTap: onLeftTerminal,
              child: Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          Positioned(
            right: 0,
            top: 35,
            child: GestureDetector(
              onTap: onRightTerminal,
              child: Container(
                width: 14,
                height: 14,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),

          const Center(
            child: Icon(
              Icons.lightbulb,
              size: 50,
              color: Colors.red,
            ),
          ),
        ],
      ),
    );
  }
}