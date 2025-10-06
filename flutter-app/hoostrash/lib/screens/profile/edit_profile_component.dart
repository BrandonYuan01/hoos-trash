import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_picture_component.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _user = FirebaseAuth.instance.currentUser!;
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _usernameController;
  late TextEditingController _bioController;

  bool _isSaving = false;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _usernameController = TextEditingController(text: _user.displayName ?? '');
    _bioController = TextEditingController();
    _photoUrl = _user.photoURL;

    // get bio from Firestore if available
    FirebaseFirestore.instance.collection('users').doc(_user.uid).get().then((
      doc,
    ) {
      if (doc.exists && doc.data()!.containsKey('bio')) {
        setState(() {
          _bioController.text = doc['bio'] ?? '';
        });
      }
    });
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    await FirebaseFirestore.instance.collection('users').doc(_user.uid).set({
      'name': _usernameController.text.trim(),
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
      appBar: AppBar(
        backgroundColor: const Color(0xFFAAD293),
        elevation: 0,
        centerTitle: true,
        // close edit
        leading: TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          child: const Text('Close', style: TextStyle(color: Colors.black)),
        ),
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        // save edit
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: const Text('Save', style: TextStyle(color: Colors.black)),
          ),
        ],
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
                  backgroundImage: _photoUrl != null
                      ? NetworkImage(_photoUrl!)
                      : null,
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
                    setState(() => _photoUrl = newPhoto);
                  }
                },
                child: const Text("Change Picture"),
              ),
              const Divider(),

              // edit username
              TextFormField(
                controller: _usernameController,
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

              // delete profile **needs work!!**
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () async {
                  await FirebaseFirestore.instance
                      .collection('users')
                      .doc(_user.uid)
                      .delete();
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) {
                    Navigator.popUntil(context, (route) => route.isFirst);
                  }
                },
                child: const Text("Delete Profile"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
