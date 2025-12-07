import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/login_prompt.dart';

extension DateTimeExtension on DateTime {
  int get dayOfYear {
    final start = DateTime(year, 1, 1);
    return difference(start).inDays + 1;
  }
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool showGlobal = true;
  String period = 'weekly';

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  final Color themeGreen = const Color(0xFFAAD293);

  Widget _trophyForRank(int rank) {
    switch (rank) {
      case 1:
        return const Icon(Icons.emoji_events, color: Colors.amber, size: 24);
      case 2:
        return const Icon(Icons.emoji_events, color: Colors.grey, size: 24);
      case 3:
        return const Icon(Icons.emoji_events, color: Color(0xFFCD7F32), size: 24);
      default:
        return Text(
          '$rank',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        );
    }
  }

  Color? _backgroundForRank(int rank) {
    switch (rank) {
      case 1:
        return Colors.amber.withOpacity(0.2);
      case 2:
        return Colors.grey.withOpacity(0.2);
      case 3:
        return const Color(0xFFCD7F32).withOpacity(0.2);
      default:
        return null;
    }
  }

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

    return _firestore.collection('users').orderBy(field, descending: true).limit(50);
  }

  Future<List<Map<String, dynamic>>> _fetchFriendsLeaderboard() async {
    final uid = _auth.currentUser!.uid;

    final friendsSnap = await _firestore.collection('users').doc(uid).collection('friends').get();
    List<String> friendUids = friendsSnap.docs.map((doc) => doc.id).toList();
    friendUids.add(uid);

    if (friendUids.isEmpty) return [];

    final scoreField = switch (period) {
      'weekly' => 'weeklyScore',
      'monthly' => 'monthlyScore',
      _ => 'xp',
    };

    List<Map<String, dynamic>> results = [];
    for (var i = 0; i < friendUids.length; i += 10) {
      final chunk = friendUids.sublist(i, (i + 10 > friendUids.length) ? friendUids.length : i + 10);
      final querySnap = await _firestore.collection('users').where('uid', whereIn: chunk).get();
      results.addAll(querySnap.docs.map((d) => d.data()));
    }

    results.sort((a, b) => (b[scoreField] ?? 0).compareTo(a[scoreField] ?? 0));
    return results;
  }

  Widget _buildUserRankBanner(List<Map<String, dynamic>> leaderboardData) {
    final uid = _auth.currentUser!.uid;
    final scoreField = switch (period) {
      'weekly' => 'weeklyScore',
      'monthly' => 'monthlyScore',
      _ => 'xp',
    };

    final userIndex = leaderboardData.indexWhere((element) => element['uid'] == uid);
    if (userIndex == -1) return const SizedBox.shrink();
    final userData = leaderboardData[userIndex];

    return Container(
      color: Colors.green.shade50,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Your Rank: ${userIndex + 1}",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          Text(
            "${userData[scoreField] ?? 0} xp",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          title: const Text('HoosTrash', style: TextStyle(color: Colors.black)),
          centerTitle: true,
        ),
        body: const LoginPrompt(
          title: 'See how you rank among\nHoosTrash users!',
          message:
              'Log in to view the leaderboard\nand compare your achievements with friends',
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          showGlobal ? 'Global Leaderboard' : 'Friends Leaderboard',
          style: const TextStyle(color: Colors.black),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Controls
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 30),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Toggle global/friends
                Container(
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
                    children: [
                      _toggleButton(
                        icon: Icons.public,
                        isActive: showGlobal,
                        onTap: () => setState(() => showGlobal = true),
                      ),
                      _toggleButton(
                        icon: Icons.people,
                        isActive: !showGlobal,
                        onTap: () => setState(() => showGlobal = false),
                      ),
                    ],
                  ),
                ),

                // Time period dropdown
                DropdownButton<String>(
                  value: period,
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
          ),

          // Divider
          const Divider(color: Color(0xFFE5E7EB), thickness: 2),

          // Leaderboard + user rank
          Expanded(
            child: showGlobal ? _buildGlobalLeaderboard() : _buildFriendLeaderboard(),
          ),
        ],
      ),
    );
  }

  Widget _buildGlobalLeaderboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      key: ValueKey(period),
      stream: _firestore
          .collection('users')
          .orderBy(period == 'weekly' ? 'weeklyScore' : period == 'monthly' ? 'monthlyScore' : 'xp', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs.map((d) => d.data()).toList();
        if (docs.isEmpty) return const Center(child: Text("No leaderboard data yet"));

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index];
                  final isYou = data['uid'] == _auth.currentUser?.uid;
                  final scoreField = switch (period) {
                    'weekly' => 'weeklyScore',
                    'monthly' => 'monthlyScore',
                    _ => 'xp',
                  };

                  return Container(
                    color: _backgroundForRank(index + 1),
                    child: ListTile(
                      leading: _trophyForRank(index + 1),
                      title: Text(
                        data['name'] ?? 'Unnamed',
                        style: TextStyle(
                          color: isYou ? Colors.green : Colors.black,
                          fontWeight: isYou ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: Text("${data[scoreField] ?? 0} xp"),
                    ),
                  );
                },
              ),
            ),
            _buildUserRankBanner(docs),
          ],
        );
      },
    );
  }

  Widget _buildFriendLeaderboard() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: ValueKey(period),
      future: _fetchFriendsLeaderboard(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!;
        if (docs.isEmpty) return const Center(child: Text("No friends yet."));

        final scoreField = switch (period) {
          'weekly' => 'weeklyScore',
          'monthly' => 'monthlyScore',
          _ => 'xp',
        };

        return Column(
          children: [
            Expanded(
              child: ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index];
                  final isYou = data['uid'] == _auth.currentUser?.uid;

                  return Container(
                    color: _backgroundForRank(index + 1),
                    child: ListTile(
                      leading: _trophyForRank(index + 1),
                      title: Text(
                        data['name'] ?? 'Unnamed',
                        style: TextStyle(
                          color: isYou ? Colors.green : Colors.black,
                          fontWeight: isYou ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      trailing: Text("${data[scoreField] ?? 0} xp"),
                    ),
                  );
                },
              ),
            ),
            _buildUserRankBanner(docs),
          ],
        );
      },
    );
  }

  Widget _toggleButton({required IconData icon, required bool isActive, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 60,
        height: 40,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFDCFCE7).withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(icon, color: isActive ? const Color(0xFF22C55E) : const Color(0xFF9CA3AF), size: 22),
      ),
    );
  }
}
