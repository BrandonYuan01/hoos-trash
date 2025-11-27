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

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) {
      final date = _user!.metadata.creationTime;
      if (date != null) {
        profileCreated = DateFormat('MMM d, yyyy').format(date);
      } else {
        profileCreated = 'N/A';
      }
      _loadProfileData();
    }
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    setState(() => _user = null);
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
          ? LoginPrompt(
              onSignedIn: () async {
                _user = FirebaseAuth.instance.currentUser;
                if (mounted) setState(() {});
                await _loadProfileData();
              },

              title: 'Let\'s clean up Grounds together',
              message:
                  'Start logging your trash,\ngrow your pet, and celebrate your environmental impact!',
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
                            backgroundImage:
                                (() {
                                      final url =
                                          _profileData?['photoUrl'] ??
                                          _user?.photoURL;
                                      if (url == null) return null;
                                      if (url.startsWith('assets/'))
                                        return AssetImage(url);
                                      return NetworkImage(url);
                                    })()
                                    as ImageProvider<Object>?,
                            child:
                                (_profileData?['photoUrl'] ??
                                        _user?.photoURL) ==
                                    null
                                ? const Icon(Icons.person, size: 40)
                                : null,
                          ),

                          const SizedBox(
                            width: 16,
                          ), // 🟢 Much smaller gap than before
                          // Username + Member since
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
                            await _loadProfileData(); // refresh after editing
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
                          // streambuilder to automatically update xp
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
                                color: Colors.blue[50]!,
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
                          _buildStatCard(
                            icon: Icons.star_border,
                            number: 0,
                            label: "achievements",
                            color: Colors.green[50]!,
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
                          const SizedBox(height: 20),
                          _buildStatCard(
                            icon: Icons.group,
                            number: _friendsCount,
                            label: "friends",
                            color: const Color.fromARGB(255, 255, 245, 200),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const FriendsList(),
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
                          backgroundColor: Colors
                              .red[300], // still red, but same shape/padding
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
      padding: const EdgeInsets.symmetric(horizontal: 20),
      margin: const EdgeInsets.only(bottom: 10),
      height: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 32, color: color),
          const Spacer(),
          Row(
            children: [
              // Number + label on same line
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: number.toString(),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: color, // 🔵 number = accent color
                      ),
                    ),
                    const TextSpan(text: " "),
                    TextSpan(
                      text: label,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: Colors.black, // ⚫ label stays black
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

class _NoBounceScrollBehavior extends ScrollBehavior {
  const _NoBounceScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Removes iOS-style bounce; uses Android-like clamping instead
    return const ClampingScrollPhysics();
  }
}
