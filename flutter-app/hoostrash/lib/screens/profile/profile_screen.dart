import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import '../../auth_service.dart';
import 'edit_profile_component.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/login_prompt.dart';
import '../stats/achievement_screen.dart';
import '../stats/player_stats_screen.dart';
import '../models/achievement.dart';
import '../stats/friends_list.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  User? _user;
  final _authService = AuthService();
  Map<String, dynamic>? _profileData;
  bool _isLoading = false;
  int _friendsCount = 0;
  late String profileCreated;

  String? _authError; // <-- Added error message state

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) {
      final date = _user!.metadata.creationTime;
      profileCreated = date != null
          ? DateFormat('MMM d, yyyy').format(date)
          : 'N/A';
      _loadProfileData();
    }
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    setState(() {
      _user = null;
      _authError = null;
    });
  }

  Future<void> _handleLogin() async {
    setState(() => _authError = null);
    try {
      // Attempt to get current user after login (or via LoginPrompt)
      _user = FirebaseAuth.instance.currentUser;
      if (_user == null) {
        setState(() =>
            _authError =
                "Login failed. Please check your device or internet connection.");
      } else {
        final date = _user!.metadata.creationTime;
        profileCreated = date != null
            ? DateFormat('MMM d, yyyy').format(date)
            : 'N/A';
        await _loadProfileData();
      }
    } catch (e) {
      setState(() =>
          _authError = "Error during login: $e");
    }
  }

  Future<void> _loadProfileData() async {
    if (_user == null) return;
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .get();
      final friendsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .collection('friends')
          .get();
      _friendsCount = friendsSnapshot.size;
      if (doc.exists) {
        setState(() => _profileData = doc.data());
      } else {
        setState(() => _profileData = {});
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // for achievements page
  final achievementManager = AchievementManager();

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _user != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: isLoggedIn ? 'Profile' : 'HoosTrash',
        showClose: false,
        showSave: false,
      ),
      body: _user == null
          ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    // Display error if login failed
                    if (_authError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Text(
                          _authError!,
                          style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    LoginPrompt(
                      onSignedIn: () async {
                        await _handleLogin();
                        if (mounted) setState(() {});
                      },
                      title: 'Let\'s clean up Grounds together',
                      message:
                          'Start logging your trash,\ngrow your pet, and celebrate your environmental impact!',
                    ),
                  ],
                ),
              ),
            )
          : _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadProfileData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          // Profile section
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Avatar
                              CircleAvatar(
                                radius: 40,
                                backgroundImage: (() {
                                  final url =
                                      _profileData?['photoUrl'] ?? _user?.photoURL;
                                  if (url == null) return null;
                                  if (url.startsWith('assets/')) {
                                    return AssetImage(url);
                                  }
                                  return NetworkImage(url);
                                })() as ImageProvider<Object>?,
                                child: (_profileData?['photoUrl'] ?? _user?.photoURL) ==
                                        null
                                    ? const Icon(Icons.person, size: 40)
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _profileData?['name'] ??
                                          _user!.displayName ??
                                          "unique_username",
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Member since: $profileCreated",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          // Bio section
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _profileData?['bio'] ??
                                  "Add a bio to tell others about yourself.",
                              textAlign: TextAlign.left,
                              style: const TextStyle(color: Colors.black54),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.center,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const EditProfilePage(),
                                  ),
                                );
                                await _loadProfileData();
                              },
                              icon: const Icon(
                                Icons.edit,
                                color: Colors.white,
                                size: 20,
                              ),
                              label: const Text(
                                'Edit Profile',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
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
                          const SizedBox(height: 40),
                          // Stats
                          Column(
                            children: [
                              StreamBuilder<DocumentSnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(_user!.uid)
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  if (!snapshot.hasData) {
                                    return _buildStatCard(
                                      icon: Icons.tag,
                                      number: 0,
                                      label: "xp",
                                      color: Colors.blue[50]!,
                                      onPressed: () {},
                                    );
                                  }
                                  final data =
                                      snapshot.data!.data() as Map<String, dynamic>;
                                  final xp = data['xp'] ?? 0;
                                  return _buildStatCard(
                                    icon: Icons.tag,
                                    number: xp,
                                    label: "xp",
                                    color: const Color(0xFF4E588E),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              const PlayerStatsScreen(),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(_user!.uid)
                                    .collection('friends')
                                    .snapshots(),
                                builder: (context, snapshot) {
                                  final friendsCount =
                                      snapshot.hasData ? snapshot.data!.size : 0;
                                  return _buildStatCard(
                                    icon: Icons.group,
                                    number: friendsCount,
                                    label: "friends",
                                    color: const Color(0xFFFCB714),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => const FriendsList(),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: 20),
                              _buildStatCard(
                                icon: Icons.star_border,
                                number: 0,
                                label: "achievements",
                                color: Colors.green,
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AchievementsScreen(
                                        manager: achievementManager,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 30),
                          // Sign out button
                          ElevatedButton.icon(
                            onPressed: _handleSignOut,
                            icon: const Icon(
                              Icons.logout,
                              color: Colors.white,
                              size: 22,
                            ),
                            label: const Text(
                              'Sign Out',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFf94449),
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
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  // widgets for stats and achievements cards
  Widget _buildStatCard({
    required IconData icon,
    required int number,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFECECEC),
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.fromLTRB(26, 22, 26, 22),
        margin: const EdgeInsets.only(bottom: 8),
        height: 140,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Transform.translate(
              offset: icon == Icons.star_border ? const Offset(0, -2) : Offset.zero,
              child: Icon(icon, size: 34, color: color),
            ),
            const Spacer(),
            Row(
              children: [
                RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: number.toString(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const WidgetSpan(child: SizedBox(width: 12)),
                      TextSpan(
                        text: label,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(Icons.arrow_forward_ios, size: 18, color: color),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
