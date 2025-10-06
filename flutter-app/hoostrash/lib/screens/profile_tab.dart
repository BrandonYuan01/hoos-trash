import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../auth_service.dart';

class ProfileTab extends StatefulWidget {
  const ProfileTab({super.key});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  User? _user;
  final _authService = AuthService();

  @override
  void initState() {
    super.initState();
    _user = FirebaseAuth.instance.currentUser;
  }

  Future<void> _handleSignIn() async {
    final user = await _authService.signInWithGoogle();
    if (user != null) setState(() => _user = user);
  }

  Future<void> _handleSignOut() async {
    await _authService.signOut();
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    final themeGreen = const Color(0xFFAAD293);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: themeGreen,
        title: const Text(
          "Trash Profile",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Container(
        child: _user == null
            ? ElevatedButton.icon(
                onPressed: _handleSignIn,
                icon: const Icon(Icons.login),
                label: const Text("Sign in with Google"),
              )
            : SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Profile section
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          CircleAvatar(
                            backgroundImage: _user?.photoURL != null
                                ? NetworkImage(_user!.photoURL!)
                                : null,
                            radius: 40,
                            child: _user?.photoURL == null
                                ? const Icon(Icons.person, size: 40)
                                : null,
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Text(
                                _user!.displayName ?? "unique_username",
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
                              const SizedBox(height: 6),
                              const Text(
                                "Bio",
                                style: TextStyle(color: Colors.black54),
                              ),
                              const SizedBox(height: 10),
                            ],
                          ),

                          ElevatedButton(
                            onPressed: () {},
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[200],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: const Text("Edit profile"),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),

                      // Stats section
                      Column(
                        children: [
                          // points
                          _buildStatCard(
                            icon: Icons.tag,
                            number: 50,
                            label: "points",
                            color: Colors.blue[50]!,
                          ),
                          // badges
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
                      // signout button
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
        /*
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    backgroundImage: NetworkImage(_user!.photoURL ?? ""),
                    radius: 40,
                  ),
                  const SizedBox(height: 15),
                  Text("Hello, ${_user!.displayName}"),
                  Text(_user!.email ?? ""),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: _handleSignOut,
                    child: const Text("Sign Out"),
                  ),
                ],
              ),
              */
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
