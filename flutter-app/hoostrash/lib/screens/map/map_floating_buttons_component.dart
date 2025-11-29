import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'log_trash_can_screen.dart';
import 'input_trash_component.dart';

class MapFloatingButtons extends StatelessWidget {
  final LatLng? currentPosition;
  final VoidCallback onRecenter;
  final Function(LatLng pos) onTrashLogged;
  final Function(LatLng pos) onTrashCanLogged;

  const MapFloatingButtons({
    super.key,
    required this.currentPosition,
    required this.onRecenter,
    required this.onTrashLogged,
    required this.onTrashCanLogged,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          right: 19,
          bottom: 100,
          child: FloatingActionButton(
            backgroundColor: Colors.white,
            onPressed: onRecenter,
            child: const Icon(Icons.my_location, color: Colors.black87),
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 30,
          child: Center(
            child: ElevatedButton.icon(
              onPressed: () async {
                if (currentPosition != null) {
                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LogTrashScreen(initialPosition: currentPosition),
                    ),
                  );

                  if (result is LatLng) onTrashLogged(result);
                }
              },
              icon: const Icon(Icons.delete_sweep, color: Colors.white, size: 28),
              label: const Text('Log Trash',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF759EBD),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
          ),
        ),

        Positioned(
          right: 16,
          bottom: 30,
          child: FloatingActionButton(
            backgroundColor: Colors.black,
            onPressed: () async {
              if (currentPosition != null) {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => LogTrashCanScreen(initialPosition: currentPosition!),
                  ),
                );

                if (result is LatLng) onTrashCanLogged(result);
              }
            },
            child: const Icon(Icons.delete, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
