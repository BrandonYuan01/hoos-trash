import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../widgets/green_header_bar.dart';

class PlayerStatsScreen extends StatefulWidget {
  const PlayerStatsScreen({super.key});

  @override
  State<PlayerStatsScreen> createState() => _PlayerStatsScreenState();
}

class _PlayerStatsScreenState extends State<PlayerStatsScreen> {
  bool showToday = false;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'History',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: user == null
          ? const Center(
              child: Text(
                'Sign in to see your trash history.',
                style: TextStyle(fontSize: 16),
              ),
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('trashLogs')
                  .orderBy('dateTime', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text('Error loading logs: ${snapshot.error}'),
                  );
                }

                final docs = snapshot.data?.docs ?? [];

                if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "You haven't logged any trash yet.\nGo clean up Grounds! 🌿",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }

                final now = DateTime.now();
                final dateFormatter = DateFormat('MM/dd');

                // Filter logs depending on toggle
                final visibleDocs = showToday
                    ? docs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        final ts = data['dateTime'] as Timestamp?;
                        if (ts == null) return false;
                        final dt = ts.toDate();
                        return _isSameDay(dt, now);
                      }).toList()
                    : docs;

                if (visibleDocs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No logs for today yet.\nGo log some trash! 🌿",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }

                // Build rows like the mockup: Trash | 10xp | 2 days ago
                final rows = visibleDocs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final dateTime =
                      (data['dateTime'] as Timestamp?)?.toDate() ??
                      DateTime.now();
                  final trash = (data['trash'] ?? '') as String;
                  final xp = (data['xp'] ?? 10) as int;

                  String formattedDate;
                  final diffDays = now.difference(dateTime).inDays;
                  if (diffDays == 0) {
                    formattedDate = "Today";
                  } else if (diffDays == 1) {
                    formattedDate = "1 day ago";
                  } else if (diffDays <= 7) {
                    formattedDate = "$diffDays days ago";
                  } else {
                    formattedDate = dateFormatter.format(dateTime);
                  }

                  return DataRow(
                    cells: [
                      DataCell(
                        Center(
                          child: Text(
                            formattedDate,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ),
                      DataCell(
                        Center(
                          child: Text(
                            trash,
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                      ),
                      DataCell(
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$xp xp',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList();

                // Total XP of visible logs
                final totalXp = visibleDocs.fold<int>(0, (sum, d) {
                  final data = d.data() as Map<String, dynamic>;
                  final xp = (data['xp'] ?? 10) as int;
                  return sum + xp;
                });

                return Center(
                  child: SingleChildScrollView(
                    child: Container(
                      width: 320,
                      margin: const EdgeInsets.only(top: 30, bottom: 20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 6,
                            spreadRadius: 2,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Toggle menu styled like leaderboard
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF759EBD),
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _toggleTextButton(
                                      label: 'All',
                                      isActive: !showToday,
                                      onTap: () {
                                        setState(() => showToday = false);
                                      },
                                    ),
                                    _toggleTextButton(
                                      label: 'Today',
                                      isActive: showToday,
                                      onTap: () {
                                        setState(() => showToday = true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // DataTable with green header
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              headingRowColor: MaterialStateProperty.all(
                                const Color(0xFFCFE4AC), // app green
                              ),
                              columnSpacing: 24,
                              columns: [
                                DataColumn(
                                  label: Center(
                                    child: Text(
                                      'Date',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Center(
                                    child: Text(
                                      'Trash',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                                DataColumn(
                                  label: Center(
                                    child: Text(
                                      'XP',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              rows: rows,
                            ),
                          ),

                          const SizedBox(height: 10),
                          const Divider(thickness: 1),
                          const SizedBox(height: 6),
                          Text(
                            "Tot: ${totalXp}xp",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _toggleTextButton({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        height: 40,
        decoration: BoxDecoration(
          color: isActive ? Colors.blue.shade100 : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

/*return TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 4,
                        ),
                        child: Text(
                          trash,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 4,
                        ),
                        child: Text(
                          '$xp xp',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 4,
                        ),
                        child: Text(
                          formattedDate,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList();

                // Total XP of the *visible* logs
                final totalXp = visibleDocs.fold<int>(0, (sum, d) {
                  final data = d.data() as Map<String, dynamic>;
                  final xp = (data['xp'] ?? 10) as int;
                  return sum + xp;
                });

                return Center(
                  child: SingleChildScrollView(
                    child: Container(
                      width: 300,
                      margin: const EdgeInsets.only(top: 30, bottom: 20),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            blurRadius: 6,
                            spreadRadius: 2,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Toggle menu styled like leaderboard
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                height: 40,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF759EBD),
                                  borderRadius: BorderRadius.circular(25),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _toggleTextButton(
                                      label: 'All',
                                      isActive: !showToday,
                                      onTap: () {
                                        setState(() => showToday = false);
                                      },
                                    ),
                                    _toggleTextButton(
                                      label: 'Today',
                                      isActive: showToday,
                                      onTap: () {
                                        setState(() => showToday = true);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const Divider(thickness: 1, height: 1),
                          const SizedBox(height: 6),

                          // Table (centered columns, no colored header)
                          Table(
                            columnWidths: const {
                              0: FlexColumnWidth(3),
                              1: FlexColumnWidth(2),
                              2: FlexColumnWidth(3),
                            },
                            children: rows,
                          ),

                          const Divider(thickness: 1),
                          const SizedBox(height: 10),
                          Text(
                            "Tot: ${totalXp}xp",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _toggleTextButton({
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        height: 40,
        decoration: BoxDecoration(
          color: isActive ? Colors.blue.shade100 : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}*/

/* return Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.vertical,
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: DataTable(
                                  headingRowColor: MaterialStateProperty.all(
                                    const Color(0xFFCFE4AC),
                                  ),
                                  columnSpacing: 40,
                                  columns: const [
                                    DataColumn(
                                      label: Text(
                                        'Date',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Trash',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'XP',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                  rows: rows,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}*/
