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

  Future<void> sendFriendRequestByEmail(String emailInput) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      throw Exception('You must be signed in.');
    }

    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');
    final myUid = currentUser.uid;

    // 1. Find the target user by email
    final query = await usersRef
        .where('email', isEqualTo: emailInput.trim())
        .limit(1)
        .get();

    if (query.docs.isEmpty) {
      throw Exception('No user found with that email.');
    }

    final targetDoc = query.docs.first;
    final targetUid = targetDoc.id;
    final targetData = targetDoc.data();

    if (targetUid == myUid) {
      throw Exception('You cannot add yourself.');
    }

    // 2. Already friends?
    final friendDoc = await usersRef
        .doc(myUid)
        .collection('friends')
        .doc(targetUid)
        .get();
    if (friendDoc.exists) {
      throw Exception('You are already friends.');
    }

    // 3. Request already sent?
    final existingReq = await usersRef
        .doc(targetUid)
        .collection('friendRequests')
        .doc(myUid)
        .get();
    if (existingReq.exists) {
      final status = (existingReq.data()?['status'] ?? 'pending') as String;

      if (status == 'pending') {
        // still waiting on the other user → block re-send
        throw Exception('Friend request already sent.');
      }

      if (status == 'accepted') {
        // just in case friends collection hasn’t synced yet
        throw Exception('You are already friends.');
      }

      // if status == 'declined', we simply continue and overwrite it below
    }

    final myProfileSnap = await usersRef.doc(myUid).get();
    final myProfile = myProfileSnap.data() ?? {};

    // 4a. Create friend request under TARGET user
    await usersRef.doc(targetUid).collection('friendRequests').doc(myUid).set({
      'fromUid': myUid,
      'fromName':
          myProfile['name'] ?? currentUser.displayName ?? 'Unknown user',
      'fromEmail': myProfile['email'] ?? currentUser.email ?? '',
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 4b. Record SENT request under CURRENT user
    await usersRef
        .doc(myUid)
        .collection('sentFriendRequests')
        .doc(targetUid)
        .set({
          'toUid': targetUid,
          'toName': targetData['name'] ?? 'Unknown user',
          'toEmail': targetData['email'] ?? emailInput.trim(),
          'status': 'pending',
          'createdAt': FieldValue.serverTimestamp(),
        });
  }

  Future<void> _acceptRequest(String fromUid) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;
    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');

    try {
      final fromUserSnap = await usersRef.doc(fromUid).get();
      final myUserSnap = await usersRef.doc(myUid).get();
      final fromData = fromUserSnap.data() ?? {};
      final myData = myUserSnap.data() ?? {};

      final now = FieldValue.serverTimestamp();
      final batch = firestore.batch();

      // 1) Mark incoming request as accepted
      final reqRef = usersRef
          .doc(myUid)
          .collection('friendRequests')
          .doc(fromUid);
      batch.update(reqRef, {'status': 'accepted'});

      // 1b) Update sender's "sent" request -> accepted
      final sentRef = usersRef
          .doc(fromUid)
          .collection('sentFriendRequests')
          .doc(myUid);
      batch.set(sentRef, {'status': 'accepted'}, SetOptions(merge: true));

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
      await reqRef.update({'status': 'declined'});

      final sentRef = usersRef
          .doc(fromUid)
          .collection('sentFriendRequests')
          .doc(myUid);
      await sentRef.set({'status': 'declined'}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error rejecting friend request: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error rejecting request: $e')));
    }
  }

  Future<void> _removeFriend(String friendUid) async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return;

    final myUid = currentUser.uid;
    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');

    try {
      final batch = firestore.batch();

      // 1) Remove from friends (both sides)
      final myFriendRef = usersRef
          .doc(myUid)
          .collection('friends')
          .doc(friendUid);
      final theirFriendRef = usersRef
          .doc(friendUid)
          .collection('friends')
          .doc(myUid);

      batch.delete(myFriendRef);
      batch.delete(theirFriendRef);

      // 2) Clean up any old request docs in BOTH directions
      final myReqRef = usersRef
          .doc(myUid)
          .collection('friendRequests')
          .doc(friendUid);
      final theirReqRef = usersRef
          .doc(friendUid)
          .collection('friendRequests')
          .doc(myUid);

      final mySentRef = usersRef
          .doc(myUid)
          .collection('sentFriendRequests')
          .doc(friendUid);
      final theirSentRef = usersRef
          .doc(friendUid)
          .collection('sentFriendRequests')
          .doc(myUid);

      batch.delete(myReqRef);
      batch.delete(theirReqRef);
      batch.delete(mySentRef);
      batch.delete(theirSentRef);

      await batch.commit();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Friend removed')));
    } catch (e) {
      debugPrint('Error removing friend: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error removing friend: $e')));
    }
  }

  Future<void> _confirmRemoveFriend(String friendUid, String friendName) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove friend?'),
        content: Text(
          'Are you sure you want to remove $friendName as your friend?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _removeFriend(friendUid);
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

                // 🔹 Build bordered rows manually
                final List<DataRow> rows = [];

                if (hasFriends) {
                  for (int i = 0; i < docs.length; i++) {
                    final docSnap = docs[i];
                    final data = docSnap.data();
                    final isLast = i == docs.length - 1;

                    final friendUid = (data['uid'] ?? docSnap.id) as String;
                    final friendName = (data['name'] ?? 'Unknown') as String;
                    final friendEmail = (data['email'] ?? '—') as String;

                    rows.add(
                      DataRow2(
                        specificRowHeight: 56,
                        decoration: BoxDecoration(
                          borderRadius: isLast
                              ? const BorderRadius.only(
                                  bottomLeft: Radius.circular(20),
                                  bottomRight: Radius.circular(20),
                                )
                              : null,
                          border: Border(
                            left: const BorderSide(
                              color: Colors.black12,
                              width: 1,
                            ),
                            right: const BorderSide(
                              color: Colors.black12,
                              width: 1,
                            ),
                            bottom: isLast
                                ? const BorderSide(
                                    color: Colors.black12,
                                    width: 1,
                                  )
                                : BorderSide.none,
                          ),
                        ),
                        cells: [
                          DataCell(
                            Center(
                              child:
                                  StreamBuilder<
                                    DocumentSnapshot<Map<String, dynamic>>
                                  >(
                                    stream: FirebaseFirestore.instance
                                        .collection('users')
                                        .doc(friendUid)
                                        .snapshots(),
                                    builder: (context, userSnap) {
                                      String? photoUrl;
                                      if (userSnap.hasData &&
                                          userSnap.data!.data() != null) {
                                        photoUrl =
                                            userSnap.data!.data()!['photoUrl']
                                                as String?;
                                      }
                                      ImageProvider? imageProvider;
                                      if (photoUrl != null &&
                                          photoUrl.isNotEmpty) {
                                        if (photoUrl.startsWith('http')) {
                                          imageProvider = NetworkImage(
                                            photoUrl,
                                          );
                                        } else if (photoUrl.startsWith(
                                          'assets/',
                                        )) {
                                          imageProvider = AssetImage(photoUrl);
                                        }
                                      }

                                      return CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.grey.shade200,
                                        backgroundImage: imageProvider,
                                        child: imageProvider == null
                                            ? const Icon(
                                                Icons.person,
                                                size: 18,
                                                color: Colors.black54,
                                              )
                                            : null,
                                      );
                                    },
                                  ),
                            ),
                          ),

                          DataCell(
                            Align(
                              alignment: Alignment.center,

                              child: Text(
                                friendName,
                                style: const TextStyle(fontSize: 15),
                                textAlign: TextAlign.center,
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
                              child: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                tooltip: 'Remove friend',
                                onPressed: () =>
                                    _confirmRemoveFriend(friendUid, friendName),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }
                }

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18.0,
                                ),
                                child: _FriendRequestsCard(
                                  currentUid: user.uid,
                                  onAccept: _acceptRequest,
                                  onReject: _rejectRequest,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18.0,
                                ),
                                child: _SentRequestsCard(
                                  currentUid: user.uid,
                                  dateFormatter: _dateFormatter,
                                ),
                              ),
                              // If there are friends, show the table card
                              if (hasFriends)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18.0,
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white,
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

                                            child: DataTable2(
                                              headingRowColor:
                                                  WidgetStateProperty.all(
                                                    const Color(0xFFCFE4AC),
                                                  ),
                                              columnSpacing: 20,
                                              headingRowHeight: 48,
                                              dataRowHeight: 56,
                                              horizontalMargin: 12,
                                              fixedTopRows: 1,

                                              columns: const [
                                                DataColumn2(
                                                  size: ColumnSize.S,
                                                  label: Center(
                                                    child: Text(
                                                      'Profile',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                DataColumn2(
                                                  size: ColumnSize.M,
                                                  label: Center(
                                                    child: Text(
                                                      'Friend',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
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
                                                        fontSize: 16,
                                                      ),
                                                    ),
                                                  ),
                                                ),

                                                DataColumn2(
                                                  size: ColumnSize.S,
                                                  label: Center(
                                                    child: Text(''),
                                                  ),
                                                ),
                                              ],

                                              rows: rows,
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
                                      bottom: 18,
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
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0XFFCFE4AC).withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0XFFCFE4AC), width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Friend Requests',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0XFF759EBD),
                ),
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
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text(
                            "•",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ),

                        // Name
                        Expanded(
                          child: Text(fromName, style: TextStyle(fontSize: 15)),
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

class _SentRequestsCard extends StatelessWidget {
  final String currentUid;
  final DateFormat dateFormatter;

  const _SentRequestsCard({
    required this.currentUid,
    required this.dateFormatter,
  });

  Future<void> _cancelRequest(BuildContext context, String targetUid) async {
    final firestore = FirebaseFirestore.instance;
    final usersRef = firestore.collection('users');
    final myUid = currentUid;
    try {
      // 1. Ask for confirmation
      final bool? confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Cancel friend request?'),
          content: const Text(
            'Are you sure you want to cancel this friend request?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('No'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'Yes, cancel',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;

      // 2. Delete both directions in a batch
      final batch = firestore.batch();

      final mySentRef = usersRef
          .doc(myUid)
          .collection('sentFriendRequests')
          .doc(targetUid);
      final theirReqRef = usersRef
          .doc(targetUid)
          .collection('friendRequests')
          .doc(myUid);

      batch.delete(mySentRef);
      batch.delete(theirReqRef);

      await batch.commit();

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Friend request cancelled')));
    } catch (e) {
      debugPrint('Error cancelling friend request: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error cancelling request: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUid)
          .collection('sentFriendRequests')
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.only(top: 10),
            child: CircularProgressIndicator(),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              'Error loading sent requests: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          // no outgoing pending requests
          return const SizedBox.shrink();
        }

        return Container(
          margin: const EdgeInsets.symmetric(vertical: 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0XFFCFE4AC).withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0XFFCFE4AC), width: 2),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Requests Sent',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0XFF759EBD),
                ),
              ),
              const SizedBox(height: 12),
              Column(
                children: docs.map((doc) {
                  final data = doc.data();
                  final toName = (data['toName'] ?? 'Unknown user') as String;

                  final toUid = (data['toUid'] ?? doc.id) as String;

                  String sentOn = '—';
                  final createdAt = data['createdAt'];
                  if (createdAt is Timestamp) {
                    sentOn = dateFormatter.format(createdAt.toDate().toLocal());
                  }

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6.0),
                    child: Row(
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Text(
                            "•",
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Row(
                            children: [
                              Text(toName, style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 6),

                              Text(
                                "($sentOn)",
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.red),
                          tooltip: 'Cancel request',
                          onPressed: () => _cancelRequest(context, toUid),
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
