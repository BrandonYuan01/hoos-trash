import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool showGlobal = true; // Global vs friends leaderboard
  String period = 'weekly'; // 'weekly', 'monthly', or 'permanent'

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // dynamically returns the correct Firestore query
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
      // Global leaderboard
      return _firestore
          .collection('users')
          .orderBy(field, descending: true)
          .limit(50);
    } else {
      // Friends leaderboard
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
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        title: const Text(
          'Leaderboard',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _getLeaderboardQuery().snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text("No leaderboard data yet"));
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
                          fontWeight:
                              isYou ? FontWeight.bold : FontWeight.normal,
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
    );
  }

  // green header with toggle + dropdown
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      color: const Color(0xFFAAD293),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // toggle for  global vs friends
          Row(
            children: [
              _iconToggleButton(
                icon: Icons.public,
                isActive: showGlobal,
                onPressed: () => setState(() => showGlobal = true),
              ),
              _iconToggleButton(
                icon: Icons.people,
                isActive: !showGlobal,
                onPressed: () => setState(() => showGlobal = false),
              ),
            ],
          ),

          // dropdown for period
          DropdownButton<String>(
            value: period,
            dropdownColor: Colors.white,
            underline: Container(),
            onChanged: (value) => setState(() => period = value!),
            items: const [
              DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
              DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
              DropdownMenuItem(value: 'permanent', child: Text('Permanent')),
            ],
          ),
        ],
      ),
    );
  }

  // icon toggle buttons
  Widget _iconToggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isActive ? Colors.blueGrey.shade400 : Colors.grey.shade300,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.all(8),
          minimumSize: const Size(40, 40),
        ),
        onPressed: onPressed,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}
