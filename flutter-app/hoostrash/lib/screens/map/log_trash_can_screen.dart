import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/green_header_bar.dart';
import '../widgets/trash_pin.dart';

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
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Add Trash Can',
        showClose: true,
        showSave: true,
        onClose: () => Navigator.pop(context),
        onSave: () {
          _saveTrashCan();
        },
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('trashBins')
                      .snapshots(),
                  builder: (context, snapshot) {
                    // Build marker list
                    final List<Marker> markers = [];
                    if (snapshot.hasData) {
                      for (final doc in snapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>? ?? {};
                        final lat = data['lat'];
                        final lng = data['lng'];
                        if (lat is num && lng is num) {
                          markers.add(
                            Marker(
                              point: LatLng(lat.toDouble(), lng.toDouble()),
                              width: 32,
                              height: 32,
                              child: const TrashPin(
                                icon: Icons.delete,
                                iconColor: Colors.white,
                                size: 32,
                              ),
                            ),
                          );
                        }
                      }
                    }
                    markers.add(
                      Marker(
                        point: _pinPosition,
                        width: 40,
                        height: 40,
                        child: const TrashPin(
                          pinColor: Colors.green,
                          icon: Icons.delete,
                          iconColor: Colors.white,
                          size: 40,
                        ),
                      ),
                    );

                    return FlutterMap(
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
                        MarkerLayer(markers: markers),
                      ],
                    );
                  },
                ),
                Positioned(
                  top: 30,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        "Tap anywhere on the map to reposition the trash can",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                      ),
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
