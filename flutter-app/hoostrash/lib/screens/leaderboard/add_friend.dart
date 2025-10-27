import 'package:flutter/material.dart';
import '../widgets/green_header_bar.dart';
import '../navbar.dart';

class AddFriend extends StatelessWidget {
  const AddFriend({super.key});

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

            // Friend identifier (email, username, or code — wire up as you prefer)
            TextField(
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
            const SizedBox(height: 12),

            const Spacer(),

            // Primary action button
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: () {
                  // TODO: implement add-friend logic (Firestore write or Cloud Function)
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Friend request sent')),
                  );
                  Navigator.pop(context);
                },
                child: const Text('Send request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
