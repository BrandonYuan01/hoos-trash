import 'package:flutter/material.dart';

class TrashPin extends StatelessWidget {
  const TrashPin({
    super.key,
    required this.icon,
    this.pinColor = Colors.blue,
    this.iconColor = Colors.white,
    this.size = 40,
  });

  final IconData icon;
  final Color pinColor;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.location_pin, size: size, color: pinColor),
        // Slightly inset so it sits inside the pin head
        Positioned(
          top: size * 0.18,
          child: Icon(
            icon,
            size: size * 0.45,
            color: iconColor,
            shadows: [
              Shadow(
                color: const Color(0xFF7e7e7e),
                blurRadius: 3,
                offset: Offset(0, 0),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
