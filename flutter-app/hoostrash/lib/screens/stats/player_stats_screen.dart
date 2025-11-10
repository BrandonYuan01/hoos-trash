import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/green_header_bar.dart';

class PlayerStatsScreen extends StatelessWidget {
  const PlayerStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    /* final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots();*/

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Trash History',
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
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(user.uid)
                    .collection('trashLogs')
                    .orderBy('dateTime', descending: true) // newest first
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
                        "You haven't logged any trash yet.\nGo clean up the campus! 🌿",
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                    );
                  }

                  // Build table rows
                  final rows = docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;

                    DateTime? dateTime;
                    try {
                      dateTime = (data['dateTime'] as Timestamp?)?.toDate();
                    } catch (_) {}

                    final trash = (data['trash'] ?? '') as String;
                    final trashType = (data['trashType'] ?? '–') as String?;
                    final binType = (data['binType'] ?? '–') as String?;
                    final lat = (data['lat'] ?? 0.0) as num;
                    final lng = (data['lng'] ?? 0.0) as num;

                    final formattedDate = dateTime == null
                        ? 'Unknown'
                        : "${dateTime.month.toString().padLeft(2, '0')}/"
                              "${dateTime.day.toString().padLeft(2, '0')}/"
                              "${dateTime.year} "
                              "${dateTime.hour.toString().padLeft(2, '0')}:"
                              "${dateTime.minute.toString().padLeft(2, '0')}";
                    return DataRow(
                      cells: [
                        DataCell(Text(formattedDate)),
                        DataCell(
                          Row(
                            children: [
                              const Icon(Icons.delete_outline, size: 16),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  trash.isEmpty ? 'Trash' : trash,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        DataCell(
                          Chip(
                            label: Text(trashType ?? '–'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        DataCell(
                          Chip(
                            label: Text(binType ?? '–'),
                            visualDensity: VisualDensity.compact,
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        DataCell(
                          Text(
                            '${lat.toStringAsFixed(4)},\n${lng.toStringAsFixed(4)}',
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ],
                    );
                  }).toList();

                  // Cute card + scrollable DataTable
                  return Card(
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
                                  dataRowColor:
                                      MaterialStateProperty.resolveWith((
                                        states,
                                      ) {
                                        // light zebra stripes
                                        if (states.contains(
                                          MaterialState.selected,
                                        )) {
                                          return Colors.green.withOpacity(0.1);
                                        }
                                        return null;
                                      }),
                                  columnSpacing: 16,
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
                                        'Type',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Bin',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    DataColumn(
                                      label: Text(
                                        'Location',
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
}


  /*StreamBuilder<DocumentSnapshot>(
        stream: userDoc,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("No stats found for this user."));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          final xp = data['xp'] ?? 0;
          final weekly = data['weeklyScore'] ?? 0;
          final monthly = data['monthlyScore'] ?? 0;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                _buildStatTile("XP", xp, Colors.blue.shade100),
                const SizedBox(height: 10),
                _buildStatTile("Weekly Score", weekly, Colors.green.shade100),
                const SizedBox(height: 10),
                _buildStatTile(
                  "Monthly Score",
                  monthly,
                  Colors.orange.shade100,
                ),
                const SizedBox(height: 30),
                const Text(
                  "Keep up the great work!",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E2946),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                  ),
                  child: const Text(
                    'Close',
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatTile(String label, int value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          Text(
            value.toString(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }
}*/