import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:data_table_2/data_table_2.dart';

import '../widgets/green_header_bar.dart';
import 'add_friend.dart';

class FriendsList extends StatefulWidget {
  const FriendsList({super.key});

  @override
  State<FriendsList> createState() => _FriendsListState();
}

class _FriendsListState extends State<FriendsList> {
  final DateFormat _dateFormatter = DateFormat('MM/dd/yy');

  Future<void> _acceptRequest(String fromUid) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;
    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');

    try {
      // Get both user docs to read name & email
      final fromUserSnap = await usersRef.doc(fromUid).get();
      final myUserSnap = await usersRef.doc(myUid).get();
      final fromData = fromUserSnap.data() ?? {};
      final myData = myUserSnap.data() ?? {};

      final now = FieldValue.serverTimestamp();

      final batch = firestore.batch();

      // 1) Mark request as accepted
      final reqRef = usersRef
          .doc(myUid)
          .collection('friendRequests')
          .doc(fromUid);
      batch.update(reqRef, {'status': 'accepted'});

      // 2) Add sender to MY friends list
      final myFriendRef = usersRef
          .doc(myUid)
          .collection('friends')
          .doc(fromUid);
      batch.set(myFriendRef, {
        'uid': fromUid,
        'name': fromData['name'] ?? 'Unknown',
        'email': fromData['email'] ?? '',
        'createdAt': now,
      });

      // 3) Add ME to sender's friends list
      final theirFriendRef = usersRef
          .doc(fromUid)
          .collection('friends')
          .doc(myUid);
      batch.set(theirFriendRef, {
        'uid': myUid,
        'name': myData['name'] ?? 'Unknown',
        'email': myData['email'] ?? '',
        'createdAt': now,
      });

      await batch.commit();
    } catch (e) {
      debugPrint('Error accepting friend request: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error accepting request: $e')));
    }
  }

  Future<void> _rejectRequest(String fromUid) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;
    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');
    try {
      final reqRef = usersRef
          .doc(myUid)
          .collection('friendRequests')
          .doc(fromUid);

      // You can also do: await reqRef.delete();
      await reqRef.update({'status': 'declined'});
    } catch (e) {
      debugPrint('Error rejecting friend request: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error rejecting request: $e')));
    }
  }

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

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _FriendRequestsCard(
                                currentUid: user.uid,
                                onAccept: _acceptRequest,
                                onReject: _rejectRequest,
                              ),
                              // If there are friends, show the table card
                              if (hasFriends)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16.0,
                                  ),
                                  child: Container(
                                    margin: const EdgeInsets.only(
                                      top: 30,
                                      bottom: 20,
                                    ),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      16,
                                      16,
                                      16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        const SizedBox(height: 8),
                                        // Table area: rounded, scrollable, sticky header, no bounce
                                        SizedBox(
                                          height:
                                              300, // give it a height so the inner table can scroll
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: ScrollConfiguration(
                                              behavior:
                                                  const _NoBounceScrollBehavior(),
                                              child: DataTable2(
                                                headingRowColor:
                                                    WidgetStateProperty.all(
                                                      const Color(
                                                        0xFFCFE4AC,
                                                      ), // same green as history table
                                                    ),
                                                columnSpacing: 20,
                                                headingRowHeight: 48,
                                                dataRowHeight: 56,
                                                horizontalMargin: 12,
                                                fixedTopRows: 1,

                                                columns: const [
                                                  DataColumn2(
                                                    size: ColumnSize.M,
                                                    label: Center(
                                                      child: Text(
                                                        'Friend',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 15,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataColumn2(
                                                    size: ColumnSize.L,
                                                    label: Center(
                                                      child: Text(
                                                        'Email',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 15,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  DataColumn2(
                                                    size: ColumnSize.L,
                                                    label: Center(
                                                      child: Text(
                                                        'Friends since',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          fontSize: 15,
                                                        ),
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
                                )
                              else
                                Center(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      top: 40,
                                      bottom: 16,
                                    ),
                                    child: Text(
                                      "You don't have any friends yet.\nSend some friend requests! 👋",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 16),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    Padding(
                      padding: const EdgeInsets.only(bottom: 60.0),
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
                  ],
                );
              },
            ),
    );
  }
}

class _FriendRequestsCard extends StatelessWidget {
  final String currentUid;
  final Future<void> Function(String fromUid) onAccept;
  final Future<void> Function(String fromUid) onReject;

  const _FriendRequestsCard({
    required this.currentUid,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUid)
          .collection('friendRequests')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          // small loader just for the card
          return const Padding(
            padding: EdgeInsets.only(top: 20),
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Text(
              'Error loading friend requests: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final reqDocs = snapshot.data?.docs ?? [];
        if (reqDocs.isEmpty) {
          // no pending requests -> show nothing
          return const SizedBox.shrink();
        }
        return Container(
          width: 320,
          margin: const EdgeInsets.only(top: 20, bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Friend Requests',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Column(
                children: reqDocs.map((doc) {
                  final data = doc.data();
                  final fromUid = data['fromUid'] ?? doc.id;
                  final fromName =
                      (data['fromName'] ?? 'Unknown user') as String;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            fromName,
                            style: const TextStyle(fontSize: 15),
                          ),
                        ),
                        TextButton(
                          onPressed: () => onAccept(fromUid),
                          child: const Text(
                            'Accept',
                            style: TextStyle(color: Colors.green),
                          ),
                        ),
                        TextButton(
                          onPressed: () => onReject(fromUid),
                          child: const Text(
                            'Reject',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NoBounceScrollBehavior extends ScrollBehavior {
  const _NoBounceScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Removes iOS-style bounce; uses Android-like clamping instead
    return const ClampingScrollPhysics();
  }
}
