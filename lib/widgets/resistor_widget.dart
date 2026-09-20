import 'package:flutter/material.dart';

class ResistorWidget extends StatelessWidget {
  const ResistorWidget({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 50,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 3,
              color: Colors.grey,
            ),
          ),

          Container(
            width: 60,
            height: 20,
            color: Colors.brown,
          ),

          Expanded(
            child: Container(
              height: 3,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}