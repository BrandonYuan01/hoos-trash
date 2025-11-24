import 'package:flutter/material.dart';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';
import '../models/pet_evolution.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Evolution Transition Screen
///
/// Shows a congratulatory message when the pet evolves,
/// displays the new evolved form, and updates Firestore.

class EvolutionScreen extends StatefulWidget {
  final String petType;
  final String newSprite;
  final String newName;
  final int newLevel;
  final int currentXp;

  const EvolutionScreen({
    super.key,
    required this.petType,
    required this.newSprite,
    required this.newName,
    required this.newLevel,
    required this.currentXp,
  });

  @override
  State<EvolutionScreen> createState() => _EvolutionScreenState();
}

class _EvolutionScreenState extends State<EvolutionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  bool _hasUpdatedFirestore = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    // Update Firestore with new evolution data
    _updatePetInFirestore();
  }

  Future<void> _updatePetInFirestore() async {
    if (_hasUpdatedFirestore) return;

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('pet')
          .doc('currentPet')
          .update({'level': widget.newLevel, 'sprite': widget.newSprite});

      _hasUpdatedFirestore = true;
    } catch (e) {
      print('Error updating pet evolution: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Get the sprite dimensions for the new evolution stage
    final newStage = PetEvolutionData.getCurrentStage(
      widget.petType,
      widget.currentXp,
    );

    return Scaffold(
      backgroundColor: const Color(0XFFCFE4AC),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Congratulatory message
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: const Text(
                    "Look! It seems your pet is going through some changes!",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 60),

                // Evolved pet animation with correct sprite dimensions
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 20,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: GameWidget(
                        game: PetAnimation(
                          spriteFile: widget.newSprite,
                          textureSize: newStage
                              .spriteSize, // Pass the correct dimensions!
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 40),

                // New pet name
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    children: [
                      Text(
                        widget.newName,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Level ${widget.newLevel}',
                        style: const TextStyle(
                          fontSize: 20,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 60),

                // Continue button
                FadeTransition(
                  opacity: _fadeAnimation,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0XFF759EBD),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      'Wow! New Evolution!',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
