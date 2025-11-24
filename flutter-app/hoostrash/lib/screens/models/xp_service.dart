import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pet_evolution.dart';
import '../pet/evolution_screen.dart';

/// XP Service
///
/// Handles adding XP to the user and triggering evolution screens
/// when the pet crosses an evolution threshold.

class XpService {
  /// Add XP to the current user and check for evolution
  ///
  /// This should be called whenever the user collects trash or completes an action
  /// that awards XP.
  ///
  /// [context] - BuildContext for navigation
  /// [xpToAdd] - Amount of XP to add
  ///
  /// Returns true if evolution occurred, false otherwise
  static Future<bool> addXp(BuildContext context, int xpToAdd) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      final userDocRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      final petDocRef = userDocRef.collection('pet').doc('currentPet');

      // Get current data
      final userDoc = await userDocRef.get();
      final petDoc = await petDocRef.get();

      if (!petDoc.exists) return false;

      final petData = petDoc.data()!;
      final String petType = petData['type'] ?? 'trashy';

      // Get old and new XP
      final int oldXp = (userDoc.data()?['xp'] ?? 0) as int;
      final int newXp = oldXp + xpToAdd;

      // Check if evolution should occur
      final shouldEvolve = PetEvolutionData.shouldEvolve(petType, oldXp, newXp);

      // Update XP in Firestore
      await userDocRef.update({'xp': newXp});

      // If evolution should occur, show evolution screen
      if (shouldEvolve && context.mounted) {
        final newStage = PetEvolutionData.getCurrentStage(petType, newXp);

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EvolutionScreen(
              petType: petType,
              newSprite: newStage.sprite,
              newName: newStage.name,
              newLevel: newStage.level,
              currentXp: newXp,
            ),
          ),
        );

        return true;
      }

      return false;
    } catch (e) {
      debugPrint('XpService Error: $e');
      return false;
    }
  }

  /// Get current XP for the logged-in user
  static Future<int> getCurrentXp() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return 0;

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      return (userDoc.data()?['xp'] ?? 0) as int;
    } catch (e) {
      debugPrint('Error getting current XP: $e');
      return 0;
    }
  }

  /// Get the user's current pet type
  static Future<String?> getPetType() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    try {
      final petDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('pet')
          .doc('currentPet')
          .get();

      if (!petDoc.exists) return null;

      return petDoc.data()?['type'] as String?;
    } catch (e) {
      debugPrint('Error getting pet type: $e');
      return null;
    }
  }
}
