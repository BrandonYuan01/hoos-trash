import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'input_trash_component.dart';
import '../widgets/current_location_dot.dart';
import '../widgets/trash_pin.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? _currentPosition;
  late final MapController _mapController;
  bool _isLoading = true;
  double? _nearestDistance;
  LatLng? _nearestTrashCan;
  final List<LatLng> _loggedTrash = [];

  // --- TRASH CAN COORDINATES ---
  List<LatLng> _trashCans = [];

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _getCurrentLocation();
    _loadUserTrashLogs();
    _loadTrashCans();
  }

  Future<void> _saveTrashCan(LatLng position) async {
    try {
      await FirebaseFirestore.instance.collection('trashBins').add({
        'lat': position.latitude,
        'lng': position.longitude,
        'addedBy': FirebaseAuth.instance.currentUser?.uid,
        'timestamp': FieldValue.serverTimestamp(),
      });

      setState(() {
        _trashCans.add(position);
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Trash can added!")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error saving trash can: $e")));
    }
  }

  Future<void> _loadTrashCans() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('trashBins')
          .get();

      final cans = snapshot.docs.map((doc) {
        final data = doc.data();
        return LatLng(
          (data['lat'] as num).toDouble(),
          (data['lng'] as num).toDouble(),
        );
      }).toList();

      if (!mounted) return;

      setState(() {
        _trashCans = cans;

        if (_currentPosition != null) {
          final nearestData = _findNearestTrashCan(_currentPosition!);
          _nearestTrashCan = nearestData['location'];
          _nearestDistance = nearestData['distance'];
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading trash cans: $e')));
    }
  }

  Future<void> _loadUserTrashLogs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      // Not logged in: do NOT load anything from Firestore
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('trashLogs')
          .get();

      final positions = snapshot.docs
          .map((doc) {
            final data = doc.data();
            final lat = data['lat'];
            final lng = data['lng'];

            if (lat is num && lng is num) {
              return LatLng(lat.toDouble(), lng.toDouble());
            }
            return null;
          })
          .whereType<LatLng>()
          .toList();

      if (!mounted) return;

      setState(() {
        _loggedTrash.addAll(positions);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading saved trash: $e')));
    }
  }

  Future<void> _getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // --- Check location services ---
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location services')),
      );
      setState(() => _isLoading = false);
      return;
    }

    // --- Permissions ---
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permissions denied')),
        );
        setState(() => _isLoading = false);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location permissions permanently denied'),
        ),
      );
      setState(() => _isLoading = false);
      return;
    }

    // --- Get user location ---
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    final userLatLng = LatLng(position.latitude, position.longitude);

    // --- Compute nearest trash can ---
    final nearestData = _findNearestTrashCan(userLatLng);

    setState(() {
      _currentPosition = userLatLng;
      _nearestTrashCan = nearestData['location'];
      _nearestDistance = nearestData['distance'];
      _isLoading = false;
    });

    _mapController.move(userLatLng, 16);
  }

  Map<String, dynamic> _findNearestTrashCan(LatLng current) {
    final distance = const Distance();
    double minDist = double.infinity;
    LatLng? nearest;
    for (final can in _trashCans) {
      final d = distance(current, can);
      if (d < minDist) {
        minDist = d;
        nearest = can;
      }
    }
    return {'location': nearest, 'distance': minDist};
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // --- Map Layer ---
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter:
                  _currentPosition ?? const LatLng(38.0336, -78.5080),
              initialZoom: 15,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
              ),

              // --- User Marker ---
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: 24,
                      height: 24,
                      child: const BlueDot(),
                      alignment: Alignment.center,
                    ),
                  ],
                ),

              // --- Trash Can Markers (nearest highlighted) ---
              MarkerLayer(
                markers: _trashCans.map((pos) {
                  final isNearest = pos == _nearestTrashCan;
                  final double size = isNearest ? 46 : 38;
                  return Marker(
                    point: pos,
                    width: size,
                    height: size,
                    alignment: Alignment.topCenter,
                    child: TrashPin(
                      icon: Icons.delete, // trash icon inside
                      pinColor: isNearest
                          ? Colors.orange
                          : const Color(0xFF759EBD),
                      iconColor: Colors.white,
                      size: size,
                    ),
                  );
                }).toList(),
              ),
              // Logged trash markers (simple purple pins)
              MarkerLayer(
                markers: _loggedTrash.map((pos) {
                  return Marker(
                    point: pos,
                    width: 40,
                    height: 40,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_pin,
                      size: 40,
                      color: Colors.green,
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          // --- Loading Spinner ---
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFAAD293)),
            ),

          // --- Floating Button ---
          Positioned(
            bottom: 30,
            right: 0,
            left: 0,
            child: Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (_currentPosition != null) {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => LogTrashScreen(
                          key: UniqueKey(),
                          initialPosition: _currentPosition,
                        ),
                      ),
                    );

                    if (result is LatLng) {
                      final adjusted = result;
                      setState(() {
                        _loggedTrash.add(adjusted);
                        _mapController.move(adjusted, 16.0);
                      });
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Save canceled or no location returned',
                          ),
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.white,
                  size: 24,
                ),
                label: const Text(
                  'Log Trash',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF759EBD),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 50, // keep it above the "Log Trash" button
            child: Material(
              color: Colors.white,
              shape: const CircleBorder(),
              elevation: 3,
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                icon: const Icon(Icons.my_location),
                tooltip: 'Recenter to current location',
                onPressed: _recenterToUser,
              ),
            ),
          ),

          Positioned(
            bottom: 100,
            right: 0,
            left: 0,
            child: Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (_currentPosition == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Location not ready")),
                    );
                    return;
                  }

                  // Save this as a trash *can*
                  await _saveTrashCan(_currentPosition!);

                  // Recompute nearest can
                  final nearest = _findNearestTrashCan(_currentPosition!);
                  setState(() {
                    _nearestTrashCan = nearest['location'];
                    _nearestDistance = nearest['distance'];
                  });
                },
                icon: const Icon(Icons.delete, color: Colors.white),
                label: const Text(
                  "Log Trash Can",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 4,
                ),
              ),
            ),
          ),

          // --- Nearest Trash Can Distance Banner ---
          if (_nearestDistance != null && !_isLoading)
            Positioned(
              top: 50,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(blurRadius: 4, color: Colors.black26),
                    ],
                  ),
                  child: Text(
                    'Nearest trash can: ${_nearestDistance!.toStringAsFixed(1)} meters away',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _recenterToUser() async {
    if (_currentPosition != null) {
      _mapController.move(_currentPosition!, 16.0);
      return;
    }
    // Fallback: try to fetch a fresh fix if we don't have one yet
    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final userLatLng = LatLng(pos.latitude, pos.longitude);
      setState(() => _currentPosition = userLatLng);
      _mapController.move(userLatLng, 16.0);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to get current location')),
      );
    }
  }
}
