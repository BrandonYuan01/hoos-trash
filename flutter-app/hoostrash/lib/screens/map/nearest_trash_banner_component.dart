import 'package:flutter/material.dart';

class NearestTrashBanner extends StatelessWidget {
  final double distance;

  const NearestTrashBanner({super.key, required this.distance});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 105,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            'Nearest trash can: ${distance.toStringAsFixed(1)} meters away',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
      ),
    );
  }
}
