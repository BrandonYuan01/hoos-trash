import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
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

  late String profileCreated;
  String? _authError;

  final achievementManager = AchievementManager();

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) {
      profileCreated = _user!.metadata.creationTime != null
          ? DateFormat('MMM d, yyyy').format(_user!.metadata.creationTime!)
          : 'N/A';
      _loadProfileData();
    }
  }

  /// Google Sign-In login
  Future<void> _handleLogin() async {
    if (!mounted) return;
    setState(() {
      _authError = null;
      _isLoading = true;
    });
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        if (!mounted) return;
        setState(() {
          _authError = "Google Sign-In cancelled.";
        });
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithCredential(credential);

      _user = userCredential.user;

      if (_user != null) {
        profileCreated = _user!.metadata.creationTime != null
            ? DateFormat('MMM d, yyyy').format(_user!.metadata.creationTime!)
            : 'N/A';
        await _loadProfileData();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = "Error during Google Sign-In: $e";
      });
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleSignOut() async {
    await GoogleSignIn().signOut();
    await _authService.signOut();
    if (!mounted) return;
    setState(() {
      _user = null;
      _profileData = null;
      _authError = null;
    });
  }

  Future<void> _loadProfileData() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null || !mounted) return;
    setState(() => _isLoading = true);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .get();

      if (!mounted) return;

      setState(() {
        _profileData = doc.exists ? doc.data() : {};
      });
    } catch (e) {
      debugPrint("Error loading profile: $e");
    } finally {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoggedIn = _user != null;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          isLoggedIn ? 'Profile' : 'HoosTrash',
          style: const TextStyle(color: Colors.black),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(2.0), // height of the divider
          child: Divider(color: Color(0xFFE5E7EB), thickness: 2, height: 2),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : isLoggedIn
          ? _buildProfileView()
          : _buildLoginPrompt(),
    );
  }

  /// Login prompt
  Widget _buildLoginPrompt() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_authError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  _authError!,
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            LoginPrompt(
              onSignedIn:
                  _handleLogin, // or null if you want to use AuthService
              title: 'Let\'s clean up Grounds together',
              message:
                  'Start logging your trash,\ngrow your pet, and celebrate your environmental impact!',
            ),
          ],
        ),
      ),
    );
  }

  /// Profile view
  Widget _buildProfileView() {
    return RefreshIndicator(
      onRefresh: _loadProfileData,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            children: [
              // Profile section
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundImage:
                        (() {
                              final url =
                                  _profileData?['photoUrl'] ?? _user?.photoURL;
                              if (url == null) return null;
                              if (url.startsWith('assets/')) {
                                return AssetImage(url);
                              }
                              return NetworkImage(url);
                            })()
                            as ImageProvider<Object>?,
                    child:
                        (_profileData?['photoUrl'] ?? _user?.photoURL) == null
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
                  icon: const Icon(Icons.edit, color: Colors.white, size: 20),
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
              // Stats section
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
                          icon: Icons.star,
                          number: 0,
                          label: "XP",
                          color: Colors.blue[50]!,
                          onPressed: () {},
                          infoMessage:
                              "XP is earned every time you log trash.\n"
                              "Gain XP to evolve your pet and show your positive impact!",
                        );
                      }

                      final data = snapshot.data!.data() as Map<String, dynamic>;
                      final xp = data['xp'] ?? 0;

                      return _buildStatCard(
                        icon: Icons.star,
                        number: xp,
                        label: "XP",
                        color: const Color(0xFF4E588E),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const PlayerStatsScreen(),
                            ),
                          );
                        },
                        infoMessage:
                            "XP is earned every time you log trash.\n"
                            "Gain XP to evolve your pet and show your positive impact!", // <-- NEW
                      );
                    },
                  ),
                                    
                  // const SizedBox(height: 8),
                  // Container(
                  //   padding: const EdgeInsets.symmetric(
                  //     horizontal: 12,
                  //     vertical: 10,
                  //   ),
                  //   decoration: BoxDecoration(
                  //     color: Colors.white,
                  //     borderRadius: BorderRadius.circular(12),
                  //   ),
                  //   child: const Text(
                  //     "XP is earned every time you log trash.\n"
                  //     "Gain XP to evolve your pet and show your positive impact!",
                  //     textAlign: TextAlign.center,
                  //     style: TextStyle(
                  //       fontSize: 14,
                  //       color: Colors.black87,
                  //       height: 1.3,
                  //     ),
                  //   ),
                  // ),
                  // const SizedBox(height: 24),


                  const SizedBox(height: 20),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(_user!.uid)
                        .collection('friends')
                        .snapshots(),
                    builder: (context, snapshot) {
                      final friendsCount = snapshot.hasData
                          ? snapshot.data!.size
                          : 0;
                      final friendsLabel = friendsCount == 1
                          ? 'Friend'
                          : 'Friends';
                      return _buildStatCard(
                        icon: Icons.group,
                        number: friendsCount,
                        label: friendsLabel,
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
                    icon: Icons.emoji_events,
                    number: 0,
                    label: "Achievements",
                    color: Colors.green,
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              AchievementsScreen(manager: achievementManager),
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
                icon: const Icon(Icons.logout, color: Colors.white, size: 22),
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
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required int number,
    required String label,
    required Color color,
    required VoidCallback onPressed,
    String? infoMessage,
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
        child: Stack(
          children: [
            // Main content
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: icon == Icons.star ? const Offset(0, -2) : Offset.zero,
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

            // Tooltip "?" icon
            if (infoMessage != null)
              Positioned(
                top: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text("XP Info"),
                        content: Text(infoMessage),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text("OK"),
                          ),
                        ],
                      ),
                    );
                  },
                  child: Icon(
                    Icons.help_outline,
                    color: color,
                    size: 22,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
