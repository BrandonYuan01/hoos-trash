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

                      final uid = _user!.uid;
                      final userRef = FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid);

                      // delete trashLogs
                      final trashSnapshot = await userRef
                          .collection('trashLogs')
                          .get();
                      for (var doc in trashSnapshot.docs) {
                        await doc.reference.delete();
                      }

                      // delete pets
                      final petsSnapshot = await userRef
                          .collection('pet')
                          .get();
                      for (var doc in petsSnapshot.docs) {
                        await doc.reference.delete();
                      }

                      //delete user from other users' friends table
                      final friendsSnapshot = await userRef
                          .collection('friends')
                          .get();
                      final batch = FirebaseFirestore.instance.batch();
                      for (final doc in friendsSnapshot.docs) {
                        final friendId =
                            doc.id; // assuming docId == friend's UID

                        final otherUserFriendRef = FirebaseFirestore.instance
                            .collection('users')
                            .doc(friendId)
                            .collection('friends')
                            .doc(uid);

                        batch.delete(otherUserFriendRef);
                      }

                      // delete friends
                      for (var doc in friendsSnapshot.docs) {
                        await doc.reference.delete();
                      }

                      await batch.commit();

                      // delete friendRequests (incoming requests to this user)
                      final friendRequestsSnapshot = await userRef
                          .collection('friendRequests')
                          .get();
                      for (var doc in friendRequestsSnapshot.docs) {
                        await doc.reference.delete();
                      }

                      // delete sentFriendRequests (requests this user has sent)
                      final sentFriendRequestsSnapshot = await userRef
                          .collection('sentFriendRequests')
                          .get();
                      for (var doc in sentFriendRequestsSnapshot.docs) {
                        await doc.reference.delete();
                      }

                      // Delete user document from Firestore
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(_user!.uid)
                          .delete();

                      // delete pets subcollection
                      // Delete Firebase Auth account
                      await _user!.delete();

                      // Sign out (this will automatically show LoginPrompt in ProfileTab)
                      await FirebaseAuth.instance.signOut();

                      // Pop back to ProfileTab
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
