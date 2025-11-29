import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/current_location_dot.dart';
import '../widgets/trash_pin.dart';

class MapView extends StatelessWidget {
  final MapController controller;
  final LatLng? currentPosition;
  final List<LatLng> trashCans;
  final LatLng? nearestTrashCan;
  final List<LatLng> loggedTrash;
  final List<LatLng> friendsTrash;
  final bool showFriends;

  const MapView({
    super.key,
    required this.controller,
    required this.currentPosition,
    required this.trashCans,
    required this.nearestTrashCan,
    required this.loggedTrash,
    required this.friendsTrash,
    required this.showFriends,
  });

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: currentPosition ?? const LatLng(38.0336, -78.5080),
        initialZoom: 15,
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
        ),

        if (currentPosition != null)
          MarkerLayer(
            markers: [
              Marker(
                point: currentPosition!,
                width: 24,
                height: 24,
                child: const BlueDot(),
              ),
            ],
          ),

        MarkerLayer(
          markers: trashCans.map((pos) {
            final isNearest = pos == nearestTrashCan;
            final double size = isNearest ? 46 : 38;
            return Marker(
              point: pos,
              width: size,
              height: size,
              child: TrashPin(
                icon: Icons.delete,
                pinColor: isNearest ? Colors.orange : const Color(0xFF759EBD),
                iconColor: Colors.white,
                size: size,
              ),
            );
          }).toList(),
        ),

        MarkerLayer(
          markers: [
            ...loggedTrash.map(
              (pos) => Marker(
                point: pos,
                width: 40,
                height: 40,
                child: const Icon(Icons.location_pin, size: 40, color: Colors.green),
              ),
            ),
            if (showFriends)
              ...friendsTrash.map(
                (pos) => Marker(
                  point: pos,
                  width: 38,
                  height: 38,
                  child: const Icon(Icons.location_pin, size: 38, color: Colors.blue),
                ),
              )
          ],
        ),
      ],
    );
  }
}
