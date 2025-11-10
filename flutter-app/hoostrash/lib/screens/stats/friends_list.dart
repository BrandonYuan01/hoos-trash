import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../widgets/green_header_bar.dart';
import 'add_friend.dart';

class FriendsList extends StatefulWidget {
  const FriendsList({super.key});

  @override
  State<FriendsList> createState() => _FriendsListState();
}

class _FriendsListState extends State<FriendsList> {
  final DateFormat _dateFormatter = DateFormat('MM/dd/yy');
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Friends',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: user == null
          ? const Center(
              child: Text(
                'Sign in to see your friends.',
                style: TextStyle(fontSize: 16),
              ),
            )
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .collection('friends')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading friends: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                final docs = snapshot.data?.docs ?? [];
                final hasFriends = docs.isNotEmpty;

                /*if (docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "You don't have any friends yet.\nSend some friend requests! 👋",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }*/
                final rows = hasFriends
                    ? docs.map((doc) {
                        final data = doc.data();
                        final friendName =
                            (data['name'] ?? 'Unknown') as String;
                        final friendEmail = (data['email'] ?? '—') as String;

                        String friendsSince = '—';
                        final createdAt = data['createdAt'];
                        if (createdAt is Timestamp) {
                          final dt = createdAt.toDate().toLocal();
                          friendsSince = _dateFormatter.format(dt);
                        }
                        return DataRow(
                          cells: [
                            DataCell(
                              Center(
                                child: Text(
                                  friendName,
                                  style: const TextStyle(fontSize: 15),
                                ),
                              ),
                            ),
                            DataCell(
                              Center(
                                child: Text(
                                  friendEmail,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(
                              Center(
                                child: Text(
                                  friendsSince,
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList()
                    : <DataRow>[];

                return Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // If there are friends, show the table card
                        if (hasFriends)
                          Container(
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
                                const Text(
                                  'Your Friends',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: DataTable(
                                    headingRowColor: WidgetStateProperty.all(
                                      const Color(0xFFCFE4AC),
                                    ),
                                    columnSpacing: 24,
                                    columns: const [
                                      DataColumn(
                                        label: Center(child: Text('Friend')),
                                      ),
                                      DataColumn(
                                        label: Center(child: Text('Email')),
                                      ),
                                      DataColumn(
                                        label: Center(
                                          child: Text('Friends since'),
                                        ),
                                      ),
                                    ],
                                    rows: rows,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.only(top: 40, bottom: 16),
                            child: Text(
                              "You don't have any friends yet.\nSend some friend requests! 👋",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16),
                            ),
                          ),

                        // 👇 Add Friend button always visible
                        ElevatedButton.icon(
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

                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
