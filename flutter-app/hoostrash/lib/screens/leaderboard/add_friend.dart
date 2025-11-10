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
    //testing
    try {
      final user = FirebaseAuth.instance.currentUser;
      debugPrint('CURRENT USER: ${user?.uid}, email: ${user?.email}');

      // TEST 1: simple write
      await FirebaseFirestore.instance
          .collection('debugTest')
          .doc('testDoc')
          .set({'time': DateTime.now().toIso8601String()});
      debugPrint('SIMPLE WRITE: OK');

      // TEST 2: simple read
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .limit(1)
          .get();
      debugPrint('SIMPLE READ: OK, docs: ${snap.docs.length}');
    } catch (e, st) {
      debugPrint('DEBUG TEST FAILED: $e');
      debugPrint(st.toString());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('DEBUG ERROR: $e')));
    }
    /*final email = _emailController.text.trim();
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
    }*/
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: GreenHeaderBar(
        title: 'Add Friend',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Add a friend',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Enter friend email',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.person_add_alt_1),
              ),
            ),

            const Spacer(),

            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _isLoading ? null : _handleSendRequest,
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Send request'),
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
  if (existingReq.exists &&
      (existingReq.data()?['status'] ?? 'pending') == 'pending') {
    throw Exception('Friend request already sent.');
  }

  // 4. Create friend request under TARGET user
  await usersRef.doc(targetUid).collection('friendRequests').doc(myUid).set({
    'fromUid': myUid,
    'status': 'pending',
    'createdAt': FieldValue.serverTimestamp(),
  });
}
