import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
<<<<<<< HEAD
import '../models/xp_service.dart';
=======
import 'package:intl/intl.dart';
>>>>>>> d1256ac70eae4f529d3bc292de4ac2bc1bd7afe8

class LogTrashScreen extends StatefulWidget {
  const LogTrashScreen({super.key, this.initialPosition});
  final LatLng? initialPosition;

  @override
  State<LogTrashScreen> createState() => _LogTrashScreenState();
}

class _LogTrashScreenState extends State<LogTrashScreen> {
  final TextEditingController _trashController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  String? _trashType;
  String? _binType;

  late LatLng _pinPosition;
  late final MapController _mapController;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _pinPosition = widget.initialPosition ?? LatLng(38.0336, -78.5080);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final now = DateTime.now();
    final t = TimeOfDay.now();

    _dateController.text =
        "${now.month}/${now.day}/${now.year} ${t.format(context)}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: GreenHeaderBar(
        title: 'New Trash',
        showClose: true,
        showSave: true,
        onClose: () => Navigator.pop(context),
        onSave: () {
          _handleSave(context);
        },
      ),

      // Body
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Map with draggable marker
              SizedBox(
                height: 250,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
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
                              Icons.location_pin,
                              color: Colors.green,
                              size: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Center(
                child: Text(
                  'Tap the map to move the pin location',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
              const SizedBox(height: 16),

              // Date & time
              const Text(
                'Date & time',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _dateController,
                readOnly: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  suffixIcon: const Icon(Icons.calendar_today, size: 20),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                ),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                  );
                  if (date != null) {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.now(),
                    );
                    if (time != null) {
                      setState(() {
                        _dateController.text =
                            "${date.month}/${date.day}/${date.year} ${time.format(context)}";
                      });
                    }
                  }
                },
              ),
              const SizedBox(height: 16),

              // Trash field
              const Text(
                'Trash',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _trashController,
                decoration: InputDecoration(
                  hintText: 'Bottle, can, etc.',
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Trash type dropdown
              const Text(
                'Trash type',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _trashType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                ),
                items:
                    ['Plastic', 'Paper', 'Metal', 'Glass', 'Compost', 'Other']
                        .map(
                          (type) =>
                              DropdownMenuItem(value: type, child: Text(type)),
                        )
                        .toList(),
                onChanged: (value) => setState(() => _trashType = value),
              ),
              const SizedBox(height: 16),

              // Bin type dropdown
              const Text(
                'Bin type',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _binType,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey.shade200,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: BorderSide.none,
                  ),
                ),
                items: ['Recycling', 'Compost', 'Landfill']
                    .map(
                      (type) =>
                          DropdownMenuItem(value: type, child: Text(type)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _binType = value),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  /*
  Future<void> _handleSave(BuildContext content) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trash saved locally for this session.')),
      );
      Navigator.pop(context, _pinPosition);
      return;
    }
    const int xpEarnerd = 10;

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    DateTime parsedDate;
    try {
      parsedDate = DateFormat("M/d/yyyy h:mm a").parse(_dateController.text);
    } catch (_) {
      parsedDate = DateTime.now();
    }

    final logData = {
      'dateTime': parsedDate,
      'trash': _trashController.text.trim(),
      'trashType': _trashType,
      'binType': _binType,
      'lat': _pinPosition.latitude,
      'lng': _pinPosition.longitude,
      'createdAt': FieldValue.serverTimestamp(),
      'xp': xpEarnerd,
    };

    final batch = FirebaseFirestore.instance.batch();

    // Add the log
    final logRef = userRef.collection('trashLogs').doc();
    batch.set(logRef, logData);

    // Increment counters
    batch.update(userRef, {
      'totalTrash': FieldValue.increment(1),
      'xp': FieldValue.increment(10),
      'weeklyScore': FieldValue.increment(10),
      'monthlyScore': FieldValue.increment(10),
    });

    try {
      await batch.commit();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Trash saved!')));
        Navigator.pop(context, _pinPosition);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
    }
  }
  */
  Future<void> _handleSave(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Trash saved locally for this session.')),
      );
      Navigator.pop(context, _pinPosition);
      return;
    }

    const int xpEarned = 10;

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);

    final logData = {
      'dateTime': DateTime.now(),
      'trash': _trashController.text.trim(),
      'trashType': _trashType,
      'binType': _binType,
      'lat': _pinPosition.latitude,
      'lng': _pinPosition.longitude,
      'createdAt': FieldValue.serverTimestamp(),
      'xp': xpEarned,
    };

    final batch = FirebaseFirestore.instance.batch();

    // Add the log
    final logRef = userRef.collection('trashLogs').doc();
    batch.set(logRef, logData);

    // Increment trash counters (BUT NOT XP!)
    batch.update(userRef, {
      'totalTrash': FieldValue.increment(1),
      'weeklyScore': FieldValue.increment(10),
      'monthlyScore': FieldValue.increment(10),
    });

    try {
      await batch.commit();

      // ⭐ IMPORTANT ⭐
      // Award XP *after* saving and let XpService handle evolution popup
      await XpService.addXp(context, xpEarned);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Trash saved!')));
        Navigator.pop(context, _pinPosition);
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error saving: $e')));
    }
  }
}
