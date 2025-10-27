import 'package:flutter/material.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PetScreen extends StatelessWidget {
  const PetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeGreen = const Color(0xFFAAD293);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(title: 'Your Pet'),
      // content
      body: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const SizedBox(height: 20),

          // xp bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Builder(
              builder: (context) {
                final user = FirebaseAuth.instance.currentUser;
                if (user == null) {
                  return const Text(
                    "Sign in to track your XP.",
                    style: TextStyle(color: Colors.black54),
                  );
                }

                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (!snapshot.hasData || !snapshot.data!.exists) {
                      return const Text(
                        "No XP data yet.",
                        style: TextStyle(color: Colors.black54),
                      );
                    }

                    final data = snapshot.data!.data()!;
                    final int xp = (data['xp'] ?? 0) as int;

                    // TODO: adjust this to your level system if needed
                    const int xpToNextLevel = 500;
                    final double progress = (xp / xpToNextLevel).clamp(
                      0.0,
                      1.0,
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final double barWidth = constraints.maxWidth;
                            final double fillWidth = barWidth * progress;

                            return Stack(
                              children: [
                                // background
                                Container(
                                  height: 30,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[300],
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                // fill
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 350),
                                  height: 30,
                                  width: fillWidth,
                                  decoration: BoxDecoration(
                                    color: Colors.lightGreen,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                // label
                                Positioned.fill(
                                  child: Center(
                                    child: Text(
                                      "$xp / $xpToNextLevel XP",
                                      style: const TextStyle(
                                        color: Color.fromARGB(255, 30, 41, 70),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 45),

          // pet animation
          Center(
            child: SizedBox(
              height: 250,
              width: 250,
              child: GameWidget(game: PetAnimation()),
            ),
          ),
        ],
      ),
    );
  }
}
