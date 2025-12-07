import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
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

  @override
  void initState() {
    super.initState();
    _checkLeaderboardReset();
  }

  /// Check if leaderboard needs resetting (weekly or monthly)
  Future<void> _checkLeaderboardReset() async {
    if (!mounted) return;

    final user = _auth.currentUser;
    if (user == null) {
      // If there is no logged-in user, do not touch metadata / users
      return;
    }

    try {
      final now = DateTime.now();
      final leaderboardRef = _firestore
          .collection('metadata')
          .doc('leaderboardReset');
      final doc = await leaderboardRef.get();
      if (!mounted) return;

      final lastWeekly =
          doc.data()?['lastWeeklyReset']?.toDate() ?? DateTime(2000);
      final lastMonthly =
          doc.data()?['lastMonthlyReset']?.toDate() ?? DateTime(2000);

      // Weekly reset (Sunday)
      if (now.weekday == DateTime.sunday && !_isSameWeek(lastWeekly, now)) {
        await _resetLeaderboard('weeklyScore');
        await leaderboardRef.set({
          'lastWeeklyReset': now,
        }, SetOptions(merge: true));
      }

      // Monthly reset (1st of month)
      if (now.day == 1 && !_isSameMonth(lastMonthly, now)) {
        await _resetLeaderboard('monthlyScore');
        await leaderboardRef.set({
          'lastMonthlyReset': now,
        }, SetOptions(merge: true));
      }
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // Rules do not allow this client to read/write metadata.
        // Avoid crashing; just log and skip.
        debugPrint(
          '[Leaderboard] Skipping reset; permission denied on metadata/leaderboardReset: $e',
        );
        return;
      } else {
        debugPrint('[Leaderboard] Error in _checkLeaderboardReset: $e');
      }
    } catch (e) {
      debugPrint(
        '[Leaderboard] Unexpected error in _checkLeaderboardReset: $e',
      );
    }
  }

  /// Reset a specific leaderboard field for all users
  Future<void> _resetLeaderboard(String field) async {
    try {
      final usersSnap = await _firestore.collection('users').get();
      final batch = _firestore.batch();
      for (var doc in usersSnap.docs) {
        batch.update(doc.reference, {field: 0});
      }
      await batch.commit();
      debugPrint('$field leaderboard reset!');
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        // With your current security rules, this is expected from a normal user.
        // In production, you should do this from a Cloud Function / admin.
        debugPrint(
          '[Leaderboard] Not allowed to reset leaderboard ($field): $e',
        );
      } else {
        debugPrint('[Leaderboard] Error resetting leaderboard ($field): $e');
      }
    } catch (e) {
      debugPrint('[Leaderboard] Unexpected error in _resetLeaderboard: $e');
    }
  }

  /// Helper: Compare week number
  bool _isSameWeek(DateTime a, DateTime b) {
    final weekA = ((a.dayOfYear - 1) / 7).floor();
    final weekB = ((b.dayOfYear - 1) / 7).floor();
    return a.year == b.year && weekA == weekB;
  }

  /// Helper: Compare month
  bool _isSameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  Widget _trophyForRank(int rank) {
    switch (rank) {
      case 1:
        return const Icon(
          Icons.emoji_events,
          color: Colors.amber,
          size: 24,
        ); // Gold
      case 2:
        return const Icon(
          Icons.emoji_events,
          color: Colors.grey,
          size: 24,
        ); // Silver
      case 3:
        return const Icon(
          Icons.emoji_events,
          color: Color(0xFFCD7F32),
          size: 24,
        ); // Bronze
      default:
        return Text(
          '$rank',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        );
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

    // GLOBAL leaderboard works already
    return _firestore
        .collection('users')
        .orderBy(field, descending: true)
        .limit(50);
  }

  /// ✅ NEW: Fetch friend leaderboard fully client-side
  Future<List<Map<String, dynamic>>> _fetchFriendsLeaderboard() async {
    final uid = _auth.currentUser!.uid;

    // Step 1: get friend UIDs from subcollection
    final friendsSnap = await _firestore
        .collection('users')
        .doc(uid)
        .collection('friends')
        .get();

    List<String> friendUids = friendsSnap.docs
        .map((doc) => doc.id)
        //.map((doc) => doc.data()['uid'] as String)
        .toList();

    // Include yourself
    friendUids.add(uid);

    if (friendUids.isEmpty) return [];

    // Determine which score field to use
    final scoreField = switch (period) {
      'weekly' => 'weeklyScore',
      'monthly' => 'monthlyScore',
      _ => 'xp',
    };

    // Step 2: Firestore whereIn max = 10 → query in batches
    List<Map<String, dynamic>> results = [];
    for (var i = 0; i < friendUids.length; i += 10) {
      final chunk = friendUids.sublist(
        i,
        (i + 10 > friendUids.length) ? friendUids.length : i + 10,
      );

      final querySnap = await _firestore
          .collection('users')
          .where('uid', whereIn: chunk)
          .get();

      results.addAll(querySnap.docs.map((d) => d.data()));
    }

    // Step 3: Sort client-side
    results.sort((a, b) => (b[scoreField] ?? 0).compareTo(a[scoreField] ?? 0));

    return results;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: GreenHeaderBar(title: 'HoosTrash'),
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
        elevation: 0, // Removes shadow
        title: Text(
          showGlobal ? 'Global Leaderboard' : 'Friends Leaderboard',
          style: const TextStyle(color: Colors.black),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // controls
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 30,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // toggle global/friends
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

                    // time period dropdown
                    DropdownButton<String>(
                      value: period,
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

              // Divider under control menu
              const Divider(
                color: Color(0xFFE5E7EB), 
                thickness: 2,
              ),

              /// Leaderboard display section
              Expanded(
                child: showGlobal
                    ? _buildGlobalLeaderboard()
                    : _buildFriendLeaderboard(),
              ),
            ],
          )
        ],
      ),
    );
  }

  /// Global leaderboard UI — unchanged
  Widget _buildGlobalLeaderboard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      key: ValueKey(period),
      //stream: _getLeaderboardQuery().snapshots(),
      stream: _firestore
          .collection('users')
          .orderBy(
            period == 'weekly'
                ? 'weeklyScore'
                : period == 'monthly'
                ? 'monthlyScore'
                : 'xp',
            descending: true,
          )
          .limit(50)
          .snapshots(),

      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return const Center(child: Text("No leaderboard data yet"));
        }

        final scoreField = switch (period) {
          'weekly' => 'weeklyScore',
          'monthly' => 'monthlyScore',
          _ => 'xp',
        };

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final isYou = data['uid'] == _auth.currentUser?.uid;
            return ListTile(
              leading: _trophyForRank(index + 1),
              title: Text(
                data['name'] ?? 'Unnamed',
                style: TextStyle(
                  color: isYou ? Colors.green : Colors.black,
                  fontWeight: isYou ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: Text("${data[scoreField] ?? 0} xp"),
            );
          },
        );
      },
    );
  }

  /// ✅ Friend leaderboard UI
  Widget _buildFriendLeaderboard() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      key: ValueKey(period),
      future: _fetchFriendsLeaderboard(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!;
        if (docs.isEmpty) {
          return const Center(child: Text("No friends yet."));
        }

        final scoreField = switch (period) {
          'weekly' => 'weeklyScore',
          'monthly' => 'monthlyScore',
          _ => 'xp',
        };

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index];
            final isYou = data['uid'] == _auth.currentUser?.uid;

            return ListTile(
              leading: _trophyForRank(index + 1),
              title: Text(
                data['name'] ?? 'Unnamed',
                style: TextStyle(
                  color: isYou ? Colors.green : Colors.black,
                  fontWeight: isYou ? FontWeight.bold : FontWeight.normal,
                ),
              ),
              trailing: Text("${data[scoreField] ?? 0} xp"),
            );
          },
        );
      },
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
        width: 60,
        height: 40,
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFDCFCE7).withOpacity(0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          icon,
          color:
              isActive ? const Color(0xFF22C55E) : const Color(0xFF9CA3AF),
          size: 22,
        ),
      ),
    );
  }
}
