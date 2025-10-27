import 'package:flutter/material.dart';

class BlueDot extends StatelessWidget {
  const BlueDot({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size + 6,
          height: size + 6,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: const Color(0xFF759EBD), // blue
            shape: BoxShape.circle,
          ),
        ),
      ],
    );
  }
}
