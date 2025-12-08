import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'input_trash_component.dart';
import '../widgets/current_location_dot.dart';
import '../widgets/trash_pin.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'log_trash_can_screen.dart';
import 'dart:async';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';
import '../widgets/pet_pin.dart';
import '../models/pet_evolution.dart';

class MapScreen extends StatefulWidget {
  final VoidCallback? onProfileTap;
  const MapScreen({super.key, this.onProfileTap});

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
  final List<LatLng> _friendsTrash = [];
  bool _showFriends = false; // false = your logs, true = friends' logs

  List<LatLng> _trashCans = [];

  StreamSubscription? _friendsListSub;
  final Map<String, StreamSubscription> _friendTrashSubs = {};
  final Map<String, List<LatLng>> _friendsTrashMap = {};
  final Map<String, Color> _friendColors = {};
  final Map<String, String> _friendNames = {};

  String? _selectedFriendId;
  LatLng? _selectedFriendPos;

  final List<Color> _friendColorPalette = [
    const Color(0xFFF055A5),
    const Color(0xFF00FFF1),
    const Color(0xFFFABE37),
    const Color(0xFFFF3747),
    const Color(0xFFCCD537),
    const Color(0xFF7A88FE),
    const Color(0xFFEF39A7),
    const Color(0xFFFFED00),
    const Color(0xFF01D1FF),
  ];

  Color _colorForFriend(String friendId) {
    if (_friendColors.containsKey(friendId)) {
      return _friendColors[friendId]!;
    }

    // simple deterministic-ish assignment: next free slot in palette
    final index = _friendColors.length % _friendColorPalette.length;
    final color = _friendColorPalette[index];
    _friendColors[friendId] = color;
    return color;
  }

  @override
  void initState() {
    super.initState();
    _mapController = MapController();

    _getCurrentLocation();
    _loadUserTrashLogs();

    _listenToFriendsTrashLogs();

    _loadTrashCans();
  }

  // ----------------------------------------------------------
  // LOAD USER'S OWN TRASH LOGS
  // ----------------------------------------------------------
  Future<void> _loadUserTrashLogs() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('trashLogs')
          .where(
            'dateTime',
            isGreaterThanOrEqualTo: DateTime.now().subtract(
              const Duration(days: 7),
            ),
          )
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
      setState(() => _loggedTrash.addAll(positions));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading saved trash: $e')));
    }
  }

  // ----------------------------------------------------------
  // REAL-TIME FRIENDS + FRIENDS' TRASH LOG LISTENERS
  // ----------------------------------------------------------
  void _listenToFriendsTrashLogs() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _friendsListSub = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('friends')
        .snapshots()
        .listen((friendsSnapshot) async {
          final newFriendIds = <String>{};
          _friendNames.clear(); // rebuild names each time

          for (final d in friendsSnapshot.docs) {
            final data = d.data();
            final uid = data['uid'] as String?;
            if (uid == null) continue;

            newFriendIds.add(uid);
            _friendNames[uid] = (data['name'] as String?) ?? 'Friend';
          }

          for (final oldId in _friendTrashSubs.keys.toList()) {
            if (!newFriendIds.contains(oldId)) {
              _friendTrashSubs[oldId]?.cancel();
              _friendTrashSubs.remove(oldId);
              _friendsTrashMap.remove(oldId);
            }
          }
          for (final friendId in newFriendIds) {
            if (_friendTrashSubs.containsKey(friendId)) continue;

            _friendTrashSubs[friendId] = FirebaseFirestore.instance
                .collection('users')
                .doc(friendId)
                .collection('trashLogs')
                .snapshots()
                .listen((trashSnapshot) {
                  final logs = <LatLng>[];

                  for (final doc in trashSnapshot.docs) {
                    final data = doc.data();
                    if (data['lat'] is num && data['lng'] is num) {
                      logs.add(
                        LatLng(
                          (data['lat'] as num).toDouble(),
                          (data['lng'] as num).toDouble(),
                        ),
                      );
                    }
                  }

                  _friendsTrashMap[friendId] = logs;
                  _updateMergedFriendsTrash();
                });
          }
        });
  }

  // ----------------------------------------------------------
  // MERGE ALL FRIENDS’ TRASH LOGS INTO _friendsTrash
  // ----------------------------------------------------------
  void _updateMergedFriendsTrash() {
    List<LatLng> merged = [];

    for (final entry in _friendsTrashMap.entries) {
      merged.addAll(entry.value);
    }

    if (!mounted) return;
    setState(() {
      _friendsTrash
        ..clear()
        ..addAll(merged);
    });
  }

  // ----------------------------------------------------------
  // GET CLOSEST TRASH CANS
  // ----------------------------------------------------------
  List<LatLng> _closestTrashCans(LatLng current, int limit) {
    final distance = const Distance();

    final entries = _trashCans.map((can) {
      final d = distance(current, can);
      return {'can': can, 'distance': d};
    }).toList();

    // sort by distance
    entries.sort(
      (a, b) => (a['distance'] as double).compareTo(b['distance'] as double),
    );

    // return closest n number
    return entries.take(limit).map((e) => e['can'] as LatLng).toList();
  }

  // ----------------------------------------------------------
  // LOAD TRASH CANS
  // ----------------------------------------------------------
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

  // ----------------------------------------------------------
  // GET CURRENT LOCATION
  // ----------------------------------------------------------
  Future<void> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enable location services')),
      );
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permissions denied')),
        );
        if (!mounted) return;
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
      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    final userLatLng = LatLng(position.latitude, position.longitude);
    final nearestData = _findNearestTrashCan(userLatLng);
    if (!mounted) return;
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

  // ----------------------------------------------------------
  // TOGGLE BUTTON HELPER
  // ----------------------------------------------------------
  Widget _toggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final duration = isActive
        ? const Duration(milliseconds: 200)
        : Duration.zero; // DO NOT animate fade-out

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashColor: Colors.transparent,
          highlightColor: Colors.grey.withOpacity(0.15),
          child: AnimatedContainer(
            duration: duration,
            width: 60,
            height: 40,
            decoration: BoxDecoration(
              color: isActive
                  ? Colors.white.withOpacity(0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              icon,
              color: isActive
                  ? const Color(0xFF22C55E)
                  : const Color(0xFF9CA3AF),
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // RE-CENTER TO USER
  // ----------------------------------------------------------
  Future<void> _recenterToUser() async {
    if (_currentPosition != null) {
      _mapController.move(_currentPosition!, 16.0);
      return;
    }

    try {
      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final userLatLng = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _currentPosition = userLatLng);
      _mapController.move(userLatLng, 16.0);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to get current location')),
      );
    }
  }

  // ----------------------------------------------------------
  // RECENTER ON NEAREST TRASH CAN
  // ----------------------------------------------------------
  Future<void> _recenterToTrashCan() async {
    if (_nearestTrashCan != null) {
      _mapController.move(_nearestTrashCan!, 16.0); // zoom level adjustable
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Nearest trash can location not available')),
    );
  }

  // ----------------------------------------------------------
  // CLEAN UP LISTENERS
  // ----------------------------------------------------------
  @override
  void dispose() {
    // === ADDED ===
    _friendsListSub?.cancel();
    for (final sub in _friendTrashSubs.values) {
      sub.cancel();
    }

    super.dispose();
  }

  // ----------------------------------------------------------
  // BUILD UI
  // ----------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = FirebaseAuth.instance.currentUser != null;
    Marker? selectedFriendMarker;
    final List<Marker> friendMarkers = [];
    if (_showFriends) {
      _friendsTrashMap.entries.forEach((entry) {
        final friendId = entry.key;
        final logs = entry.value;
        final friendColor = _colorForFriend(friendId);
        final friendName = _friendNames[friendId] ?? 'Friend';

        for (final pos in logs) {
          final isSelected =
              _selectedFriendId == friendId &&
              _selectedFriendPos?.latitude == pos.latitude &&
              _selectedFriendPos?.longitude == pos.longitude;

          // Match your emerald pins when unselected, bigger when selected
          final double iconSize = isSelected ? 54 : 40;

          // Keep layout box constant → no jumping
          const double markerWidth = 70;
          const double markerHeight = 60;
          final marker = Marker(
            point: pos,
            width: markerWidth,
            height: markerHeight,
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedFriendId = null;
                    _selectedFriendPos = null;
                  } else {
                    _selectedFriendId = friendId;
                    _selectedFriendPos = pos;
                  }
                });
              },
              child: SizedBox(
                width: markerWidth,
                height: markerHeight,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    // PIN ICON — always anchored to the bottom
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: Icon(
                        Icons.location_pin,
                        size: iconSize,
                        color: friendColor,
                        shadows: const [
                          Shadow(
                            color: Color(0xFF7e7e7e),
                            blurRadius: 3,
                            offset: Offset(0, 0),
                          ),
                        ],
                      ),
                    ),

                    // TOOLTIP — draws *above* the pin, without changing layout size
                    if (isSelected)
                      Positioned(
                        bottom: iconSize + 6,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minWidth: 60,
                            maxWidth: 150, // wider rather than tall
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 6,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Text(
                              friendName,
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );

          if (isSelected) {
            selectedFriendMarker = marker; // drawn in a separate top layer
          } else {
            friendMarkers.add(marker); // normal friend markers
          }
        }
      });
    }

    return Scaffold(
      body: Stack(
        children: [
          // ============================================================== //
          // MAP //
          // ============================================================== //
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter:
                  _currentPosition ?? const LatLng(38.0336, -78.5080),
              initialZoom: 15,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
              onTap: (tapPos, latLng) {
                setState(() {
                  _selectedFriendId = null;
                  _selectedFriendPos = null;
                });
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c'],
              ),

              // TRASH CAN MARKERS, limit to 4
              MarkerLayer(
                markers: _currentPosition == null
                    ? []
                    : _closestTrashCans(_currentPosition!, 4).map((pos) {
                        final bool isNearest = pos == _nearestTrashCan;
                        final double size = isNearest ? 46.0 : 38.0;

                        return Marker(
                          point: pos,
                          width: size,
                          height: size,
                          child: TrashPin(
                            icon: Icons.delete,
                            pinColor: isNearest
                                ? Colors.orange
                                : const Color(0xFF759EBD),
                            iconColor: Colors.white,
                            size: size,
                          ),
                        );
                      }).toList(),
              ),

              // USER + FRIENDS LOGS
              MarkerLayer(
                markers: [
                  // Your logs → EMERALD GREEN
                  ..._loggedTrash.map(
                    (pos) => Marker(
                      point: pos,
                      width: 46,
                      height: 46,
                      child: const Icon(
                        Icons.location_pin,
                        size: 40,
                        color: Color(0xFF27AE60), // emerald green
                        shadows: [
                          Shadow(
                            color: Color(0xFF7e7e7e),
                            blurRadius: 3,
                            offset: Offset(0, 0),
                          ),
                        ],
                      ),
                    ),
                  ),

                  ...friendMarkers,
                ],
              ),
              // Friends logs → DEEP BLUE
              if (selectedFriendMarker != null)
                MarkerLayer(markers: [selectedFriendMarker!]),

              // USER MARKER
              // backup
              // if (_currentPosition != null)
              // MarkerLayer(
              //   markers: [
              //     Marker(
              //       point: _currentPosition!,
              //       width: 24,
              //       height: 24,
              //       child: const BlueDot(),
              //     ),
              //   ],
              // ),
              // USER MARKER
              if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    if (isLoggedIn)
                      Marker(
                        point: _currentPosition!,
                        // slightly bigger box to fit the circle + pointer
                        width: 60,
                        height: 70,
                        alignment:
                            Alignment.bottomCenter, // anchor the tip of the pin
                        child:
                            StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>
                            >(
                              stream: FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(FirebaseAuth.instance.currentUser!.uid)
                                  .snapshots(),
                              builder: (context, userSnapshot) {
                                if (!userSnapshot.hasData ||
                                    !userSnapshot.data!.exists) {
                                  return const SizedBox.shrink();
                                }

                                final userData = userSnapshot.data!.data()!;
                                final int xp = (userData['xp'] ?? 0) as int;

                                return StreamBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >(
                                  stream: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(
                                        FirebaseAuth.instance.currentUser!.uid,
                                      )
                                      .collection('pet')
                                      .doc('currentPet')
                                      .snapshots(),
                                  builder: (context, petSnapshot) {
                                    if (!petSnapshot.hasData ||
                                        !petSnapshot.data!.exists) {
                                      return const SizedBox.shrink();
                                    }

                                    final petData = petSnapshot.data!.data()!;
                                    final String petType =
                                        petData['type'] ?? 'trashy';
                                    final currentStage =
                                        PetEvolutionData.getCurrentStage(
                                          petType,
                                          xp,
                                        );

                                    return PetPin(
                                      petAnimation: GameWidget(
                                        game: PetAnimation(
                                          spriteFile: currentStage.sprite,
                                          textureSize: currentStage.spriteSize,
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                      )
                    else
                      Marker(
                        point: _currentPosition!,
                        width: 24,
                        height: 24,
                        child: const BlueDot(), // fallback if not logged in
                      ),
                  ],
                ),

              /*if (_currentPosition != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _currentPosition!,
                      width: isLoggedIn ? 48 : 24, // larger if logged in
                      height: isLoggedIn ? 48 : 24,
                      child: isLoggedIn
                          ? StreamBuilder<
                              DocumentSnapshot<Map<String, dynamic>>
                            >(
                              stream: FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(FirebaseAuth.instance.currentUser!.uid)
                                  .snapshots(),
                              builder: (context, userSnapshot) {
                                if (!userSnapshot.hasData ||
                                    !userSnapshot.data!.exists) {
                                  // fallback if user data isn't ready yet
                                  return const SizedBox.shrink();
                                }

                                final userData = userSnapshot.data!.data()!;
                                final int xp = (userData['xp'] ?? 0) as int;

                                return StreamBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>
                                >(
                                  stream: FirebaseFirestore.instance
                                      .collection('users')
                                      .doc(
                                        FirebaseAuth.instance.currentUser!.uid,
                                      )
                                      .collection('pet')
                                      .doc('currentPet')
                                      .snapshots(),
                                  builder: (context, petSnapshot) {
                                    if (!petSnapshot.hasData ||
                                        !petSnapshot.data!.exists) {
                                      return const SizedBox.shrink();
                                    }

                                    final petData = petSnapshot.data!.data()!;
                                    final String petType =
                                        petData['type'] ?? 'trashy';
                                    final currentStage =
                                        PetEvolutionData.getCurrentStage(
                                          petType,
                                          xp,
                                        );

                                    return FittedBox(
                                      fit: BoxFit.contain,
                                      child: SizedBox(
                                        width: 200,
                                        height: 200,
                                        child: GameWidget(
                                          game: PetAnimation(
                                            spriteFile: currentStage.sprite,
                                            textureSize:
                                                currentStage.spriteSize,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            )
                          : const BlueDot(), // backup marker if not logged in
                    ),
                  ],
                ),*/
            ],
          ),

          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFFAAD293)),
            ),

          // ============================================================== //
          // TOGGLE BUTTON (TOP) //
          // ============================================================== //
          if (isLoggedIn)
            Positioned(
              top: 45,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _toggleButton(
                        icon: Icons.person,
                        isActive: !_showFriends,
                        onTap: () => setState(() => _showFriends = false),
                      ),
                      _toggleButton(
                        icon: Icons.people,
                        isActive: _showFriends,
                        onTap: () => setState(() => _showFriends = true),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ============================================================== //
          // PROFILE AVATAR (TOP RIGHT) //
          // ============================================================== //
          if (isLoggedIn)
            Positioned(
              top: 40,
              right: 16,
              child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || !snapshot.data!.exists) {
                    return Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2), // shadow direction
                          ),
                        ],
                      ),
                      child: const CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.grey,
                        child: Icon(Icons.person, color: Colors.white),
                      ),
                    );
                  }

                  final userData = snapshot.data!.data()!;
                  final photoUrl = userData['photoUrl'] as String?;

                  return GestureDetector(
                    onTap: widget.onProfileTap, // switches to Profile tab
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.25),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: Colors.grey.shade200,
                        backgroundImage:
                            (photoUrl != null &&
                                photoUrl.isNotEmpty &&
                                photoUrl.startsWith('http'))
                            ? NetworkImage(photoUrl)
                            : null,
                        child: (photoUrl == null || photoUrl.isEmpty)
                            ? const Icon(Icons.person, color: Colors.white)
                            : (!photoUrl.startsWith('http')
                                  ? ClipOval(
                                      child: Image.asset(
                                        photoUrl,
                                        fit: BoxFit.cover,
                                        width: 64,
                                        height: 64,
                                      ),
                                    )
                                  : null),
                      ),
                    ),
                  );
                },
              ),
            ),

          // ============================================================== //
          // LOG TRASH BUTTON //
          // ============================================================== //
          Positioned(
            bottom: 34,
            left: 0,
            right: 0,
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
                      if (!mounted) return;
                      setState(() {
                        _loggedTrash.add(result);
                        _mapController.move(result, 16.0);
                      });
                    }
                  }
                },
                icon: const Icon(
                  Icons.delete_sweep,
                  color: Colors.black,
                  size: 28,
                ),
                label: const Text(
                  'Log Trash',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  elevation: 6,
                ),
              ),
            ),
          ),

          // ============================================================== //
          // RECENTER BUTTON //
          // ============================================================== //
          Positioned(
            right: 19,
            bottom: 114,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    spreadRadius: 1,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                icon: const Icon(Icons.my_location, color: Colors.black87),
                onPressed: _recenterToUser,
              ),
            ),
          ),

          // ============================================================== //
          // LOG TRASH CAN BUTTON //
          // ============================================================== //
          Positioned(
            right: 16,
            bottom: 30,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 14,
                    spreadRadius: 1,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: IconButton(
                icon: Stack(
                  alignment: Alignment.center,
                  children: const [
                    Icon(Icons.delete, color: Colors.black, size: 32),
                    Positioned(
                      bottom: -1,
                      right: -1,
                      child: Icon(
                        Icons.add_circle,
                        size: 14,
                        color: Colors.black,
                      ),
                    ),
                  ],
                ),
                onPressed: () async {
                  if (_currentPosition == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Location not ready")),
                    );
                    return;
                  }

                  final result = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          LogTrashCanScreen(initialPosition: _currentPosition!),
                    ),
                  );

                  if (result is LatLng) {
                    if (!mounted) return;
                    setState(() {
                      _trashCans.add(result);
                    });

                    final nearest = _findNearestTrashCan(_currentPosition!);
                    if (!mounted) return;
                    setState(() {
                      _nearestTrashCan = nearest['location'];
                      _nearestDistance = nearest['distance'];
                    });
                  }
                },
              ),
            ),
          ),

          if (_nearestDistance != null && !_isLoading)
            Positioned(
              top: isLoggedIn ? 100.0 : 45.0,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: _recenterToTrashCan,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 10,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      'Nearest Trash Can: ${(_nearestDistance! * 3.28084).toStringAsFixed(0)}ft',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
