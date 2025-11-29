import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../widgets/green_header_bar.dart';

class AddFriend extends StatefulWidget {
  const AddFriend({super.key});

  @override
  State<AddFriend> createState() => _AddFriendState();
}

class _AddFriendState extends State<AddFriend> {
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSendRequest() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter an email.')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      await sendFriendRequestByEmail(email);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Friend request sent')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Add Friend',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Send a Friend Request',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Color(0xFFECECEC),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'Enter friend\'s email',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.person_add_alt_1),
                ),
              ),
            ),

            const SizedBox(height: 24),

            Align(
              alignment: Alignment.center,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleSendRequest,
                child: Text(
                  'Send Request',
                  style: const TextStyle(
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
        ),
      ),
    );
  }
}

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
      throw Exception('Friend request already sent.');
    }
    if (status == 'accepted') {
      throw Exception('You are already friends.');
    }
    // if declined, allow sending again
  }

  // 3b. Check if the TARGET user has already sent ME a request
  final reverseReq = await usersRef
      .doc(myUid)
      .collection('friendRequests')
      .doc(targetUid)
      .get();

  if (reverseReq.exists && (reverseReq.data()?['status'] == 'pending')) {
    // AUTO-ACCEPT the reversed request
    await _acceptReverseRequest(myUid, targetUid);
    throw Exception('You both sent requests. You are now friends!');
  }

  final myProfileSnap = await usersRef.doc(myUid).get();
  final myProfile = myProfileSnap.data() ?? {};

  // 4. Create friend request under TARGET user
  await usersRef.doc(targetUid).collection('friendRequests').doc(myUid).set({
    'fromUid': myUid,
    'fromName': myProfile['name'] ?? currentUser.displayName ?? 'Unknown user',
    'fromEmail': myProfile['email'] ?? currentUser.email ?? '',
    'status': 'pending',
    'createdAt': FieldValue.serverTimestamp(),
  });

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

Future<void> _acceptReverseRequest(String myUid, String theirUid) async {
  final firestore = FirebaseFirestore.instance;
  final usersRef = firestore.collection('users');

  // Load both user profiles so we can grab name & email
  final mySnap = await usersRef.doc(myUid).get();
  final theirSnap = await usersRef.doc(theirUid).get();
  final myData = mySnap.data() ?? {};
  final theirData = theirSnap.data() ?? {};

  final now = FieldValue.serverTimestamp();
  final batch = firestore.batch();

  // --- Update BOTH request docs ---
  final myIncoming = usersRef
      .doc(myUid)
      .collection('friendRequests')
      .doc(theirUid);
  batch.update(myIncoming, {'status': 'accepted'});

  final theirSent = usersRef
      .doc(theirUid)
      .collection('sentFriendRequests')
      .doc(myUid);
  batch.set(theirSent, {'status': 'accepted'}, SetOptions(merge: true));

  // 3) Add THEM to MY friends list
  final myFriendRef = usersRef.doc(myUid).collection('friends').doc(theirUid);
  batch.set(myFriendRef, {
    'uid': theirUid,
    'name': theirData['name'] ?? 'Unknown',
    'email': theirData['email'] ?? '',
    'createdAt': now,
  });

  // 4) Add ME to THEIR friends list
  final theirFriendRef = usersRef
      .doc(theirUid)
      .collection('friends')
      .doc(myUid);
  batch.set(theirFriendRef, {
    'uid': myUid,
    'name': myData['name'] ?? 'Unknown',
    'email': myData['email'] ?? '',
    'createdAt': now,
  });

  await batch.commit();
}
