import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import '../widgets/login_prompt.dart';
import 'add_friend.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool showGlobal = false;
  String period = 'weekly';

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // Replace this with your actual theme color constant if needed
  final Color themeGreen = const Color(0xFFAAD293);

  Query<Map<String, dynamic>> _getLeaderboardQuery() {
    String field;
    switch (period) {
      case 'weekly':
        field = 'weeklyScore';
        break;
      case 'monthly':
        field = 'monthlyScore';
        break;
      default:
        field = 'xp';
    }

    if (showGlobal) {
      return _firestore
          .collection('users')
          .orderBy(field, descending: true)
          .limit(50);
    } else {
      final uid = _auth.currentUser!.uid;
      return _firestore
          .collection('users')
          .where('friends', arrayContains: uid)
          .orderBy(field, descending: true)
          .limit(50);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF9F9F9),
        appBar: GreenHeaderBar(title: 'HoosTrash'),
        body: const LoginPrompt(
          featureName: 'Leaderboard',
          title: 'Join the community!',
          message:
              'Log in to add friends, view the leaderboard,\n'
              'and celebrate every contribution.',
        ),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),

      // title block
      appBar: GreenHeaderBar(title: 'Leaderboard'),
      // main parts of page
      body: Stack(
        children: [
          Column(
            children: [
              // control menu (leaderboard and period toggle)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 20,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // toggle between friends and global leaderboard
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0XFF759EBD),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Row(
                        children: [
                          _toggleButton(
                            icon: Icons.people,
                            isActive: !showGlobal,
                            onTap: () => setState(() => showGlobal = false),
                          ),
                          _toggleButton(
                            icon: Icons.public,
                            isActive: showGlobal,
                            onTap: () => setState(() => showGlobal = true),
                          ),
                        ],
                      ),
                    ),

                    // Dropdown menu for period
                    DropdownButton<String>(
                      value: period,
                      dropdownColor: Colors.white,
                      underline: Container(),
                      onChanged: (value) => setState(() => period = value!),
                      items: const [
                        DropdownMenuItem(
                          value: 'weekly',
                          child: Text('Weekly'),
                        ),
                        DropdownMenuItem(
                          value: 'monthly',
                          child: Text('Monthly'),
                        ),
                        DropdownMenuItem(
                          value: 'permanent',
                          child: Text('Permanent'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // leaderboard list
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _getLeaderboardQuery().snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text("No leaderboard data yet"),
                      );
                    }

                    final docs = snapshot.data!.docs;
                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final data = docs[index].data();
                        final rank = index + 1;
                        final isYou = data['uid'] == _auth.currentUser?.uid;

                        final scoreField = switch (period) {
                          'weekly' => 'weeklyScore',
                          'monthly' => 'monthlyScore',
                          _ => 'xp',
                        };

                        return ListTile(
                          leading: Text(
                            '$rank',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          title: Text(
                            data['name'] ?? 'Unnamed',
                            style: TextStyle(
                              color: isYou ? Colors.green : Colors.black,
                              fontWeight: isYou
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          trailing: Text(
                            '${data[scoreField] ?? 0} xp',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          if (!showGlobal)
            Positioned(
              bottom: 30,
              right: 0,
              left: 0,
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddFriend(),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.person_add_alt_1,
                    color: Colors.white,
                    size: 24,
                  ),
                  label: const Text(
                    'Add Friend',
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
        ],
      ),
    );
  }

  Widget _toggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: 60,
        height: 40,
        decoration: BoxDecoration(
          color: isActive ? Colors.blue.shade100 : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Icon(icon, color: Colors.black, size: 22),
      ),
    );
  }
}
