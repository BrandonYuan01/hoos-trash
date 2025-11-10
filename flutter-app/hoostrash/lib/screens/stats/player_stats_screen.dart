import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/green_header_bar.dart';
import 'package:intl/intl.dart';

class PlayerStatsScreen extends StatelessWidget {
  const PlayerStatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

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

                  // Build table rows
                  final dateFormatter = DateFormat('MM/dd');
                  final rows = docs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;

                    final dateTime =
                        (data['dateTime'] as Timestamp?)?.toDate() ??
                        DateTime.now();

                    final trash = (data['trash'] ?? '') as String;
                    final xp = (data['xp'] ?? 10).toString();

                    String formattedDate;
                    final diff = DateTime.now().difference(dateTime).inDays;
                    if (diff == 0) {
                      formattedDate = "Today";
                    } else if (diff == 1) {
                      formattedDate = "1 day ago";
                    } else if (diff <= 7) {
                      formattedDate = "$diff days ago";
                    } else {
                      formattedDate = dateFormatter.format(dateTime);
                    }

                    return DataRow(
                      cells: [
                        DataCell(Text(formattedDate)),
                        DataCell(Text(trash)),
                        DataCell(
                          Row(
                            children: [
                              const Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(xp),
                            ],
                          ),
                        ),
                      ],
                    );
                  }).toList();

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
}
