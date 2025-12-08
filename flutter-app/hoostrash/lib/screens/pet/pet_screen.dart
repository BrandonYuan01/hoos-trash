import 'package:flutter/material.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pet_evolution.dart';

class PetScreen extends StatelessWidget {
  const PetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
  backgroundColor: Colors.white,
  appBar: AppBar(
    backgroundColor: Colors.white,
    elevation: 0,
    centerTitle: true,
    title: const Text(
      'Pet',
      style: TextStyle(color: Colors.black),
    ),
    bottom: const PreferredSize(
      preferredSize: Size.fromHeight(2.0),
      child: Divider(
        color: Color(0xFFE5E7EB),
        thickness: 2,
        height: 2,
      ),
    ),
  ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),

            // PET INFO PANEL
            _petInfo(),

            const SizedBox(height: 40),

            // xp bar - dynamically shows progress to next evolution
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
                    builder: (context, userSnapshot) {
                      if (userSnapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                        return const Text(
                          "No XP data yet.",
                          style: TextStyle(color: Colors.black54),
                        );
                      }

                      final userData = userSnapshot.data!.data()!;
                      final int xp = (userData['xp'] ?? 0) as int;

                      // Get pet type to determine evolution requirements
                      return StreamBuilder<
                        DocumentSnapshot<Map<String, dynamic>>
                      >(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .doc(user.uid)
                            .collection('pet')
                            .doc('currentPet')
                            .snapshots(),
                        builder: (context, petSnapshot) {
                          if (petSnapshot.hasError) {
                            debugPrint(
                              '[PetScreen] Error loading currentPet for XP bar: ${petSnapshot.error}',
                            );
                            return const SizedBox.shrink(); // or a small "no pet" message
                          }

                          if (!petSnapshot.hasData ||
                              !petSnapshot.data!.exists) {
                            return const SizedBox.shrink();
                          }

                          final petData = petSnapshot.data!.data()!;
                          final String petType = petData['type'] ?? 'trashy';

                          // Get current and next evolution stages
                          final currentStage = PetEvolutionData.getCurrentStage(
                            petType,
                            xp,
                          );
                          final nextStage = PetEvolutionData.getNextStage(
                            petType,
                            xp,
                          );

                          // If at max level, show MAX LEVEL bar
                          if (nextStage == null) {
                            return Container(
                              height: 30,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.amber.shade400,
                                    Colors.amber.shade600,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Center(
                                child: Text(
                                  "MAX LEVEL! 🏆",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                            );
                          }

                          // Calculate progress to next evolution
                          final int currentLevelXp = currentStage.xpRequired;
                          final int nextLevelXp = nextStage.xpRequired;
                          final int xpInCurrentLevel = xp - currentLevelXp;
                          final int xpNeededForNextLevel =
                              nextLevelXp - currentLevelXp;
                          final double progress =
                              (xpInCurrentLevel / xpNeededForNextLevel).clamp(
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
                                      // Background
                                      Container(
                                        height: 30,
                                        width: double.infinity,
                                        decoration: BoxDecoration(
                                          color: Colors.grey[300],
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      // Fill
                                      AnimatedContainer(
                                        duration: const Duration(
                                          milliseconds: 350,
                                        ),
                                        height: 30,
                                        width: fillWidth,
                                        decoration: BoxDecoration(
                                          color: Colors.lightGreen,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                      // Label
                                      Positioned.fill(
                                        child: Center(
                                          child: Text(
                                            "$xpInCurrentLevel / $xpNeededForNextLevel XP to Level ${nextStage.level}",
                                            style: const TextStyle(
                                              color: Color.fromARGB(
                                                255,
                                                30,
                                                41,
                                                70,
                                              ),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11,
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
                  );
                },
              ),
            ),

            const SizedBox(height: 70),

            // pet animation - USES CALCULATED SPRITE FROM EVOLUTION STAGE
            Builder(
              builder: (context) {
                final user = FirebaseAuth.instance.currentUser;

                if (user == null) {
                  return const Text("Please sign in to see your pet.");
                }

                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(user.uid)
                      .collection('pet')
                      .doc('currentPet')
                      .snapshots(),
                  builder: (context, petSnapshot) {
                    if (petSnapshot.hasError) {
                      debugPrint(
                        '[PetScreen] Error loading currentPet for animation: ${petSnapshot.error}',
                      );
                      return const Text(
                        "Unable to load your pet right now.",
                        style: TextStyle(
                          color: Color.fromARGB(204, 0, 0, 0),
                          fontStyle: FontStyle.italic,
                        ),
                      );
                    }
                    if (petSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const CircularProgressIndicator();
                    }

                    if (!petSnapshot.hasData || !petSnapshot.data!.exists) {
                      return const Text(
                        "No pet selected. Please choose a pet!",
                        style: TextStyle(
                          color: Color.fromARGB(204, 0, 0, 0),
                          fontStyle: FontStyle.italic,
                        ),
                      );
                    }

                    final pet = petSnapshot.data!.data()!;
                    final String petType = pet['type'] ?? 'trashy';

                    // Get current XP to determine evolution stage
                    return StreamBuilder<
                      DocumentSnapshot<Map<String, dynamic>>
                    >(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .snapshots(),
                      builder: (context, userSnapshot) {
                        if (!userSnapshot.hasData ||
                            !userSnapshot.data!.exists) {
                          // Fallback: use level 1 sprite
                          final fallbackStage =
                              PetEvolutionData.getCurrentStage(petType, 0);
                          return Center(
                            child: SizedBox(
                              height: 200,
                              width: 200,
                              child: GameWidget(
                                game: PetAnimation(
                                  spriteFile: fallbackStage.sprite,
                                  textureSize: fallbackStage.spriteSize,
                                ),
                              ),
                            ),
                          );
                        }

                        final userData = userSnapshot.data!.data()!;
                        final int xp = (userData['xp'] ?? 0) as int;

                        // calculate sprite based on xp
                        final currentStage = PetEvolutionData.getCurrentStage(
                          petType,
                          xp,
                        );

                        return Center(
                          child: SizedBox(
                            height: 200,
                            width: 200,
                            child: GameWidget(
                              game: PetAnimation(
                                spriteFile: currentStage.sprite,
                                textureSize: currentStage.spriteSize,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _petInfo() {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.data == null) return const SizedBox.shrink();

        final user = authSnap.data!;

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('pet')
              .doc('currentPet')
              .snapshots(),
          builder: (context, petSnap) {
            if (petSnap.hasError) {
              debugPrint(
                '[PetScreen] Error loading currentPet in _petInfo: ${petSnap.error}',
              );
              return const SizedBox.shrink();
            }
            if (!petSnap.hasData || !petSnap.data!.exists) {
              return const SizedBox.shrink();
            }

            final petData = petSnap.data!.data() as Map<String, dynamic>?;
            if (petData == null) return const SizedBox.shrink();

            final String petType = petData['type'] ?? 'unknown';
            final int level = petData['level'] ?? 0;

            // Get the actual pet name from evolution data based on XP
            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, userSnap) {
                if (!userSnap.hasData || !userSnap.data!.exists) {
                  return const SizedBox.shrink();
                }

                final userData = userSnap.data!.data()!;
                final int xp = (userData['xp'] ?? 0) as int;

                // Get current evolution stage to display correct name
                final currentStage = PetEvolutionData.getCurrentStage(
                  petType,
                  xp,
                );

                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0XFFCFE4AC).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0XFFCFE4AC),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            currentStage.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Color(0XFF759EBD),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0XFF759EBD),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Level $level',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Text(
                        currentStage.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
