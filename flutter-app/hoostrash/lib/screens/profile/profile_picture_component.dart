import 'package:flutter/material.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';

class ProfilePicturePage extends StatelessWidget {
  const ProfilePicturePage({super.key});

  final List<String> images = const [
    'assets/images/pfps/trash.png',
    'assets/images/pfps/paper.png',
    'assets/images/pfps/metal.png',
    'assets/images/pfps/plastic.png',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Edit Profile Picture',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 45,
              child: Icon(Icons.camera_alt, size: 35, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            const Text(
              "Choose a profile picture",
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 20),

            // pfp options (**needs work!!**)
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                ),
                itemCount: images.length,
                itemBuilder: (context, index) {
                  final imageUrl = images[index];
                  return GestureDetector(
                    onTap: () => Navigator.pop(context, imageUrl),
                    child: CircleAvatar(
                      backgroundImage: AssetImage(imageUrl),
                      radius: 30,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
