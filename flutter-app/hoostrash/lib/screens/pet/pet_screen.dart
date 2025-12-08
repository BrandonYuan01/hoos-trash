import 'package:flutter/material.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pet_evolution.dart';

class PetScreen extends StatelessWidget {
  const PetScreen({super.key});

  // Function to show dialog for editing pet name
  Future<void> _showEditNameDialog(
    BuildContext context,
    String currentName,
    String userId,
  ) async {
    final TextEditingController nameController = TextEditingController(
      text: currentName,
    );

    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Change Pet Name'),
          content: TextField(
            controller: nameController,
            decoration: const InputDecoration(
              hintText: 'Enter new name',
              border: OutlineInputBorder(),
            ),
            maxLength: 20,
            textCapitalization: TextCapitalization.words,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final newName = nameController.text.trim();
                if (newName.isNotEmpty) {
                  try {
                    // Update the pet's nickname in Firestore
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(userId)
                        .collection('pet')
                        .doc('currentPet')
                        .update({'nickname': newName});

                    if (context.mounted) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Pet name changed to $newName!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error updating name: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0XFF759EBD),
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  // Function to show evolution stages dialog
  Future<void> _showEvolutionsDialog(
    BuildContext context,
    String petType,
    int currentXp,
  ) async {
    final stages = PetEvolutionData.evolutionMap[petType] ?? [];
    final currentStage = PetEvolutionData.getCurrentStage(petType, currentXp);

    return showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Evolution Stages',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0XFF759EBD),
                  ),
                ),
                const SizedBox(height: 20),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: stages.map((stage) {
                      final bool isUnlocked = currentXp >= stage.xpRequired;
                      final bool isCurrent = stage.level == currentStage.level;

                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          children: [
                            // Evolution stage container
                            Container(
                              width: 120,
                              height: 180,
                              decoration: BoxDecoration(
                                color: isCurrent
                                    ? const Color(0XFFCFE4AC).withOpacity(0.5)
                                    : Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isCurrent
                                      ? const Color(0XFF759EBD)
                                      : Colors.grey.shade400,
                                  width: isCurrent ? 3 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Level badge
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isCurrent
                                          ? const Color(0XFF759EBD)
                                          : Colors.grey.shade400,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Level ${stage.level}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Container(
                                    width: 80,
                                    height: 80,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Opacity(
                                      opacity: isUnlocked ? 1.0 : 0.3,
                                      child: Stack(
                                        children: [
                                          Center(
                                            child: SizedBox(
                                              width: 80,
                                              height: 80,
                                              child: ColoredBox(
                                                color: Colors.transparent,
                                                child: GameWidget(
                                                  game: PetAnimation(
                                                    spriteFile: stage.sprite,
                                                    textureSize:
                                                        stage.spriteSize,
                                                    displaySize: Vector2(
                                                      80,
                                                      80,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (!isUnlocked)
                                            Center(
                                              child: Icon(
                                                Icons.lock,
                                                size: 40,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // Name
                                  Text(
                                    stage.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isUnlocked
                                          ? const Color(0XFF759EBD)
                                          : Colors.grey.shade500,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  // XP requirement
                                  Text(
                                    stage.xpRequired == 0
                                        ? 'Start'
                                        : '${stage.xpRequired} XP',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            // Description
                            SizedBox(
                              width: 120,
                              child: Text(
                                stage.description,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isUnlocked
                                      ? Colors.grey.shade700
                                      : Colors.grey.shade400,
                                  fontStyle: FontStyle.italic,
                                ),
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0XFF759EBD),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 30,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: const Text('Pet', style: TextStyle(color: Colors.black)),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(2.0),
          child: Divider(color: Color(0xFFE5E7EB), thickness: 2, height: 2),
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
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: Colors.black87,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Next Evolution: ${nextStage.name}",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                  fontStyle: FontStyle.italic,
                                ),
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

            const SizedBox(height: 40),

            // PET ANIMATION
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
                              child: ColoredBox(
                                color: Colors.transparent,
                                child: GameWidget(
                                  game: PetAnimation(
                                    spriteFile: fallbackStage.sprite,
                                    textureSize: fallbackStage.spriteSize,
                                  ),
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
                            child: ColoredBox(
                              color: Colors.transparent,
                              child: GameWidget(
                                game: PetAnimation(
                                  spriteFile: currentStage.sprite,
                                  textureSize: currentStage.spriteSize,
                                ),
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
            final String? nickname = petData['nickname']; // Get custom nickname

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

                // Use nickname if available, otherwise use evolution stage name
                final displayName = nickname ?? currentStage.name;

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
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                      color: Color(0XFF759EBD),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                // Edit icon button
                                InkWell(
                                  onTap: () => _showEditNameDialog(
                                    context,
                                    displayName,
                                    user.uid,
                                  ),
                                  child: const Icon(
                                    Icons.edit,
                                    size: 20,
                                    color: Color(0XFF759EBD),
                                  ),
                                ),
                              ],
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
                      const SizedBox(height: 8),
                      // Show species name if nickname is used
                      if (nickname != null)
                        Text(
                          '(${currentStage.name})',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      const SizedBox(height: 12),
                      Text(
                        currentStage.description,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Evolutions button
                      Center(
                        child: ElevatedButton.icon(
                          onPressed: () =>
                              _showEvolutionsDialog(context, petType, xp),
                          icon: const Icon(Icons.track_changes, size: 18),
                          label: const Text('Evolutions'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0XFF759EBD),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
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
