import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../widgets/green_header_bar.dart';
import 'package:data_table_2/data_table_2.dart';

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
                final today = DateTime(now.year, now.month, now.day);
                final dateFormatter = DateFormat('MM/dd');

                // Filter logs depending on toggle
                final visibleDocs = showToday
                    ? docs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        final ts = data['dateTime'] as Timestamp?;
                        if (ts == null) return false;

                        final dt = ts.toDate().toLocal();
                        final logDate = DateTime(dt.year, dt.month, dt.day);

                        return logDate == today; // same calendar date
                      }).toList()
                    : docs;

                // Build rows like the mockup: Trash | 10xp | 2 days ago
                final rows = visibleDocs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final trash = (data['trash'] ?? '') as String;
                  final xp = (data['xp'] ?? 10) as int;

                  final ts = data['dateTime'] as Timestamp?;
                  final rawDate = ts?.toDate().toLocal() ?? now;

                  final logDate = DateTime(
                    rawDate.year,
                    rawDate.month,
                    rawDate.day,
                  );
                  final diffDays = today.difference(logDate).inDays;

                  String formattedDate;

                  if (diffDays == 0) {
                    formattedDate = "Today";
                  } else if (diffDays == 1) {
                    formattedDate = "Yesterday";
                  } else if (diffDays > 1 && diffDays <= 7) {
                    formattedDate = "$diffDays days ago";
                  } else {
                    formattedDate = dateFormatter.format(rawDate);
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

                final bool hasRows = rows.isNotEmpty;

                // Total XP of visible logs
                final totalXp = visibleDocs.fold<int>(0, (sum, d) {
                  final data = d.data() as Map<String, dynamic>;
                  final xp = (data['xp'] ?? 10) as int;
                  return sum + xp;
                });

                return Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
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
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Toggle menu at the top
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
                        Expanded(
                          child: hasRows
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(18),
                                  child: ScrollConfiguration(
                                    behavior: const _NoBounceScrollBehavior(),
                                    child: DataTable2(
                                      headingRowColor: WidgetStateProperty.all(
                                        const Color(0xFFCFE4AC),
                                      ),
                                      columnSpacing: 20,
                                      headingRowHeight: 48,
                                      dataRowHeight: 56,
                                      horizontalMargin: 12,

                                      // Make header sticky
                                      fixedTopRows: 1,

                                      columns: [
                                        DataColumn2(
                                          size: ColumnSize.S,
                                          label: Center(
                                            child: Text(
                                              'Date',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataColumn2(
                                          size: ColumnSize.M,
                                          label: Center(
                                            child: Text(
                                              'Trash',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                        ),
                                        DataColumn2(
                                          size: ColumnSize.S,
                                          label: Center(
                                            child: Text(
                                              'XP',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],

                                      rows: rows,
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    showToday
                                        ? "No logs for today yet.\nGo log some trash! 🌿"
                                        : "You haven't logged any trash yet.\nGo clean up Grounds! 🌿",
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                        ),

                        const SizedBox(height: 16),
                        const Divider(thickness: 1),
                        const SizedBox(height: 6),
                        Center(
                          child: Text(
                            "Tot: ${totalXp}xp",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                            ),
                          ),
                        ),
                      ],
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
          color: isActive ? const Color(0xFFA3CBEE) : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.black : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _NoBounceScrollBehavior extends ScrollBehavior {
  const _NoBounceScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Removes the iOS-style bounce and uses Android-style clamping instead
    return const ClampingScrollPhysics();
  }
}
