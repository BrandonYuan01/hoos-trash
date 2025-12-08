import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flame/game.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import '../widgets/pet_animation.dart';

class ChoosePetScreen extends StatefulWidget {
  const ChoosePetScreen({super.key});

  @override
  State<ChoosePetScreen> createState() => _ChoosePetScreenState();
}

class _ChoosePetScreenState extends State<ChoosePetScreen> {
  @override
  void initState() {
    super.initState();

    // Listen for auth changes - if user signs out, close this screen
    FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user == null && mounted) {
        // User signed out, pop back to previous screen
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final pets = [
      {
        'type': 'trashy',
        'sprite': 'trashy_sprite.png',
        'displayName': 'Trashy',
      },
      {
        'type': 'papery',
        'sprite': 'papery_sprite.png',
        'displayName': 'Papery',
      },
      {
        'type': 'plasticy',
        'sprite': 'plasticy_sprite.png',
        'displayName': 'Plasticy',
      },
      {
        'type': 'metaly',
        'sprite': 'metaly_sprite.png',
        'displayName': 'Metaly',
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(title: "Choose Your Pet"),
      body: Column(
        children: [
          // Informational blurb
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0XFFCFE4AC).withOpacity(0.3),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0XFFCFE4AC), width: 2),
            ),
            child: Text(
              'Get ready to choose your new litter buddy!\n\nWhether you choose Trashy, Papery, Plasticy, or Metaly, your pet will grow alongside you as you collect XP by throwing away trash in a mindful and sustainable way.\n\nStart as a Mini and evolve all the way to the Ultra evolution!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Color(0xFF616161)),
            ),
          ),
          // Pet selection list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: pets.length,
              itemBuilder: (context, index) {
                final pet = pets[index];

                return Card(
                  margin: const EdgeInsets.only(bottom: 20),
                  elevation: 4,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: InkWell(
                    onTap: () async {
                      final user = FirebaseAuth.instance.currentUser;
                      if (user == null) {
                        // User is not signed in, pop back
                        Navigator.pop(context);
                        return;
                      }

                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .collection('pet')
                          .doc('currentPet')
                          .set({
                            'type': pet['type'],
                            'sprite': pet['sprite'],
                            'xp': 0,
                            'level': 1,
                            'createdAt': FieldValue.serverTimestamp(),
                          });

                      // Navigate back after selecting pet
                      if (mounted) {
                        Navigator.pop(context);
                      }
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Center(
                            child: SizedBox(
                              height: 200,
                              width: 200,
                              child: ColoredBox(
                                color: Colors.transparent,
                                child: GameWidget(
                                  game: PetAnimation(
                                    spriteFile: pet['sprite']!,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            pet['displayName']!,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap to select',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
