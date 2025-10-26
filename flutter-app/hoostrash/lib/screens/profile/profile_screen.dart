import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import '../../auth_service.dart';
import 'edit_profile_component.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/login_prompt.dart';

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

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) _loadProfileData();
  }

  Future<void> _handleSignIn() async {
    final user = await _authService.signInWithGoogle();
    if (user != null) {
      setState(() => _user = user);
      await _loadProfileData();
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
              featureName: 'Profile',
              // You can keep your original _handleSignIn if you want to bypass the prompt’s internal call.
              // If you prefer that, pass onSignedIn: _handleSignIn; and change the prompt’s button to call it.
              // For now we rely on AuthService inside LoginPrompt, and just refresh state after success:
              onSignedIn: () async {
                // mirror original behavior: sync local state & fetch profile
                _user = FirebaseAuth.instance.currentUser;
                if (mounted) setState(() {});
                await _loadProfileData();
              },
              // Copy that matches your mock:
              title: 'Hoos Trash',
              message:
                  'Sign in with Google to start tracking your trash,\n'
                  'earn rewards, and watch your pet grow!',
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // avatar (Firestore photoUrl -> Google photoURL -> icon)
                          CircleAvatar(
                            backgroundImage:
                                (_profileData?['photoUrl'] ??
                                        _user?.photoURL) !=
                                    null
                                ? NetworkImage(
                                    _profileData?['photoUrl'] ??
                                        _user!.photoURL!,
                                  )
                                : null,
                            radius: 40,
                            child:
                                (_profileData?['photoUrl'] ??
                                        _user?.photoURL) ==
                                    null
                                ? const Icon(Icons.person, size: 40)
                                : null,
                          ),

                          // username + member since
                          Column(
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
                              Text(
                                "Member since: ${_user!.metadata.creationTime?.toLocal().toString().split(' ').first ?? 'N/A'}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),

                          // edit profile button
                          ElevatedButton(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const EditProfilePage(),
                                ),
                              );
                              await _loadProfileData(); // refresh after editing
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromARGB(
                                255,
                                45,
                                61,
                                104,
                              ),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("Edit Profile"),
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

                      const SizedBox(height: 40),

                      // Stats (placeholders)
                      Column(
                        children: [
                          _buildStatCard(
                            icon: Icons.tag,
                            number: 50,
                            label: "points",
                            color: Colors.blue[50]!,
                          ),
                          const SizedBox(height: 16),
                          _buildStatCard(
                            icon: Icons.star_border,
                            number: 1,
                            label: "badge",
                            color: Colors.green[50]!,
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // Sign out button
                      ElevatedButton(
                        onPressed: _handleSignOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[200],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text("Sign Out"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

// --- original helper (unchanged) ---
Widget _buildStatCard({
  required IconData icon,
  required int number,
  required String label,
  required Color color,
}) {
  return Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    child: Row(
      children: [
        Icon(icon, color: Colors.grey[700]),
        const SizedBox(width: 10),
        Text(
          number.toString(),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 16)),
        const Spacer(),
        const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
      ],
    ),
  );
}
  /*

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Color(0xFFAAD293),
        title: const Text(
          "Profile",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),

      // signin button
      body: _user == null
          ? Center(
              child: ElevatedButton.icon(
                onPressed: _handleSignIn,
                icon: const Icon(Icons.login),
                label: const Text("Sign in with Google"),
              ),
            )
          // main content
          : _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfileData,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      // Profile section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // pfp (if no customized pfp, then use gmail pfp)
                          CircleAvatar(
                            backgroundImage:
                                (_profileData?['photoUrl'] ??
                                        _user?.photoURL) !=
                                    null
                                ? NetworkImage(
                                    _profileData?['photoUrl'] ??
                                        _user!.photoURL!,
                                  )
                                : null,
                            radius: 40,
                            child:
                                (_profileData?['photoUrl'] ??
                                        _user?.photoURL) ==
                                    null
                                ? const Icon(Icons.person, size: 40)
                                : null,
                          ),

                          // username + member since info
                          Column(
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
                              Text(
                                "Member since: ${_user!.metadata.creationTime?.toLocal().toString().split(' ').first ?? 'N/A'}",
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),

                          // edit profile button
                          ElevatedButton(
                            onPressed: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const EditProfilePage(),
                                ),
                              );
                              await _loadProfileData(); // refresh after editing
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color.fromARGB(255, 45, 61, 104),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text("Edit Profile"),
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

                      const SizedBox(height: 40),

                      // Stats section (**placeholder**)
                      Column(
                        children: [
                          _buildStatCard(
                            icon: Icons.tag,
                            number: 50,
                            label: "points",
                            color: Colors.blue[50]!,
                          ),
                          const SizedBox(height: 16),
                          _buildStatCard(
                            icon: Icons.star_border,
                            number: 1,
                            label: "badge",
                            color: Colors.green[50]!,
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // Sign out button
                      ElevatedButton(
                        onPressed: _handleSignOut,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[200],
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text("Sign Out"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

Widget _buildStatCard({
  required IconData icon,
  required int number,
  required String label,
  required Color color,
}) {
  return Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(16),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
    child: Row(
      children: [
        Icon(icon, color: Colors.grey[700]),
        const SizedBox(width: 10),
        Text(
          number.toString(),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 16)),
        const Spacer(),
        const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
      ],
    ),
  );
}
*/