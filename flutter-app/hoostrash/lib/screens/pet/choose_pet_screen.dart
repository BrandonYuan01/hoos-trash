import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flame/game.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import '../widgets/pet_animation.dart';

class ChoosePetScreen extends StatelessWidget {
  const ChoosePetScreen({super.key});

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

      body: ListView.builder(
        padding: const EdgeInsets.all(20),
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
                final user = FirebaseAuth.instance.currentUser!;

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
                        child: GameWidget(
                          game: PetAnimation(spriteFile: pet['sprite']!),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      pet['displayName']!, // Display with capital letter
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
    );
  }
}
