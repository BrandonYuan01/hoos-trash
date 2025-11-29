import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LogTrashCanScreen extends StatefulWidget {
  final LatLng initialPosition;

  const LogTrashCanScreen({super.key, required this.initialPosition});

  @override
  State<LogTrashCanScreen> createState() => _LogTrashCanScreenState();
}

class _LogTrashCanScreenState extends State<LogTrashCanScreen> {
  late LatLng _pinPosition;
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pinPosition = widget.initialPosition;
  }

  Future<void> _saveTrashCan() async {
    try {
      await FirebaseFirestore.instance.collection('trashBins').add({
        'lat': _pinPosition.latitude,
        'lng': _pinPosition.longitude,
        'addedBy': FirebaseAuth.instance.currentUser?.uid,
        'timestamp': FieldValue.serverTimestamp(),
      });

      Navigator.pop(context, _pinPosition);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error saving trash can: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        title: const Text("Add Trash Can"),
        actions: [
          IconButton(icon: const Icon(Icons.check), onPressed: _saveTrashCan),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _pinPosition,
                initialZoom: 16,
                onTap: (tapPosition, point) {
                  setState(() => _pinPosition = point);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _pinPosition,
                      width: 50,
                      height: 50,
                      child: const Icon(
                        Icons.delete,
                        size: 40,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text(
              "Tap anywhere on the map to reposition the trash can",
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ),
        ],
      ),
    );
  }
}
