import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'profile_picture_component.dart';
import '../widgets/login_prompt.dart';
import '../profile/profile_screen.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  User? _user;
  final _formKey = GlobalKey<FormState>();
  Map<String, dynamic>? _profileData;

  late TextEditingController _nameController;
  late TextEditingController _bioController;

  bool _isSaving = false;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();

    _user = FirebaseAuth.instance.currentUser;

    // IMPORTANT: initialize controllers FIRST
    _nameController = TextEditingController();
    _bioController = TextEditingController();

    // THEN load Firestore data
    FirebaseFirestore.instance.collection('users').doc(_user!.uid).get().then((
      doc,
    ) {
      final data = doc.data()!;

      setState(() {
        _photoUrl = data['photoUrl'];
        _nameController.text = data['name'] ?? '';
        _bioController.text = data['bio'] ?? '';
      });
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    await FirebaseFirestore.instance.collection('users').doc(_user!.uid).set({
      'name': _nameController.text.trim(),
      'bio': _bioController.text.trim(),
      'photoUrl': _photoUrl,
    }, SetOptions(merge: true));

    setState(() => _isSaving = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Edit Profile',
        showClose: true,
        showSave: true,
        onClose: () => Navigator.pop(context),
        onSave: _isSaving ? null : _saveProfile,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              const SizedBox(height: 20),

              // edit picture
              GestureDetector(
                onTap: () async {
                  final newPhoto = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfilePicturePage(),
                    ),
                  );
                  if (newPhoto != null) {
                    setState(() => _photoUrl = newPhoto);
                  }
                },
                child: CircleAvatar(
                  radius: 45,
                  backgroundImage: (() {
                    if (_photoUrl == null) return null;

                    // If the photoUrl points to an asset (your custom profile icons)
                    if (_photoUrl!.startsWith('assets/')) {
                      return AssetImage(_photoUrl!);
                    }

                    // Otherwise assume it's a network image (Google account photo)
                    return NetworkImage(_photoUrl!) as ImageProvider;
                  })(),
                  child: _photoUrl == null
                      ? const Icon(
                          Icons.camera_alt,
                          size: 35,
                          color: Colors.grey,
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final newPhoto = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ProfilePicturePage(),
                    ),
                  );
                  if (newPhoto != null) {
                    final uid = FirebaseAuth.instance.currentUser!.uid;

                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .update({'photoUrl': newPhoto});
                  }
                },
                child: const Text("Change Picture"),
              ),
              const Divider(),

              // edit username
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Username"),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Enter a username' : null,
              ),
              const SizedBox(height: 20),

              // edit bio
              TextFormField(
                controller: _bioController,
                decoration: const InputDecoration(labelText: "Bio"),
                maxLines: 3,
              ),
              const SizedBox(height: 30),

              // delete profile
              ElevatedButton.icon(
                onPressed: () async {
                  // Show confirmation message first
                  final bool? confirm = await showDialog<bool>(
                    context: context,
                    builder: (BuildContext context) {
                      return AlertDialog(
                        title: const Text('Delete Profile'),
                        content: const Text(
                          'Are you sure you want to delete your profile? This cannot be undone!',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFFF94449),
                            ),
                            child: const Text('Delete'),
                          ),
                        ],
                      );
                    },
                  );

                  // If user confirmed, continue with deletion
                  if (confirm == true) {
                    try {
                      setState(() => _isSaving = true);

                      final firestore = FirebaseFirestore.instance;
                      final usersRef = firestore.collection('users');

                      final uid = _user!.uid;
                      final userRef = usersRef.doc(uid);

                      // --- 1) Load all relevant subcollections in parallel ---
                      final trashFuture = userRef.collection('trashLogs').get();
                      final petsFuture = userRef.collection('pet').get();
                      final friendsFuture = userRef.collection('friends').get();
                      final incomingReqFuture = userRef
                          .collection('friendRequests')
                          .get();
                      final sentReqFuture = userRef
                          .collection('sentFriendRequests')
                          .get();

                      final trashSnapshot = await trashFuture;
                      final petsSnapshot = await petsFuture;
                      final friendsSnapshot = await friendsFuture;
                      final incomingReqSnapshot = await incomingReqFuture;
                      final sentReqSnapshot = await sentReqFuture;

                      // --- 2) Build a batch for Firestore cleanup ---
                      final batch = firestore.batch();

                      // delete trashLogs
                      for (final doc in trashSnapshot.docs) {
                        batch.delete(doc.reference);
                      }

                      // delete pets
                      for (final doc in petsSnapshot.docs) {
                        batch.delete(doc.reference);
                      }

                      // Delete friends
                      for (final doc in friendsSnapshot.docs) {
                        final friendUid = doc.id; // docId == friend UID

                        // Their side
                        final theirFriendRef = usersRef
                            .doc(friendUid)
                            .collection('friends')
                            .doc(uid);
                        batch.delete(theirFriendRef);

                        // My side
                        batch.delete(doc.reference);
                      }

                      // delete incoming requests (others sent to ME)
                      // my friendRequests/<fromUid> and their sentFriendRequests/<myUid>
                      for (final doc in incomingReqSnapshot.docs) {
                        final data = doc.data();
                        final fromUid = data['fromUid'] as String?;
                        if (fromUid != null) {
                          final theirSentRef = usersRef
                              .doc(fromUid)
                              .collection('sentFriendRequests')
                              .doc(uid);
                          batch.delete(theirSentRef);
                        }
                        // delete my incoming request doc
                        batch.delete(doc.reference);
                      }

                      // delete sent requests (I sent to others):
                      //  my sentFriendRequests/<toUid> and their friendRequests/<myUid>
                      for (final doc in sentReqSnapshot.docs) {
                        final data = doc.data();
                        final toUid = data['toUid'] as String?;
                        if (toUid != null) {
                          final theirIncomingRef = usersRef
                              .doc(toUid)
                              .collection('friendRequests')
                              .doc(uid);
                          batch.delete(theirIncomingRef);
                        }
                        // delete my outgoing request doc
                        batch.delete(doc.reference);
                      }

                      // Finally delete my user document itself
                      batch.delete(userRef);

                      // --- 3) Commit Firestore batch ---
                      await batch.commit();

                      // --- 4) Delete Firebase Auth account ---
                      await _user!.delete();

                      // --- 5) Sign out (clears local auth state) ---
                      await FirebaseAuth.instance.signOut();

                      // --- 6) Navigate back to the root (ProfileTab will show LoginPrompt) ---
                      if (mounted) {
                        Navigator.popUntil(context, (route) => route.isFirst);
                      }
                    } on FirebaseAuthException catch (e) {
                      // Handle re-authentication requirement
                      if (e.code == 'requires-recent-login') {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Please sign in again to delete your account.',
                              ),
                            ),
                          );
                        }
                        // Sign out and pop back
                        await FirebaseAuth.instance.signOut();
                        if (mounted) {
                          Navigator.pop(context);
                        }
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error deleting profile: $e')),
                        );
                      }
                    } finally {
                      if (mounted) {
                        setState(() => _isSaving = false);
                      }
                    }
                  }
                },
                icon: const Icon(Icons.delete, color: Colors.white, size: 20),
                label: const Text(
                  'Delete Profile',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF94449),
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
            ],
          ),
        ),
      ),
    );
  }
}
