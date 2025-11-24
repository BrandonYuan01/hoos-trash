import 'package:flame/game.dart';

/// Pet Evolution System
///
/// This file contains all evolution data and logic for pets in HoosTrash.
/// Each pet type has multiple evolution stages based on XP thresholds.

class PetEvolutionData {
  // Define evolution stages for each pet type
  static const Map<String, List<EvolutionStage>> evolutionMap = {
    'trashy': [
      EvolutionStage(
        level: 1,
        sprite: 'trashy_sprite.png',
        name: 'Mini-Trashy',
        xpRequired: 0,
        description: 'A petite stinky bag',
        spriteWidth: 46,
        spriteHeight: 44,
      ),
      EvolutionStage(
        level: 2,
        sprite: 'trashy2_sprite.png',
        name: 'Trashy',
        xpRequired: 100,
        description: 'An experienced waste warrior',
        spriteWidth: 62,
        spriteHeight: 62,
      ),
      EvolutionStage(
        level: 3,
        sprite: 'trashy3_sprite.png',
        name: 'Ultra-Trashy',
        xpRequired: 250,
        description: 'Master of trash collection',
        spriteWidth: 80,
        spriteHeight: 80,
      ),
    ],
    'papery': [
      EvolutionStage(
        level: 1,
        sprite: 'papery_sprite.png',
        name: 'Mini-Papery',
        xpRequired: 0,
        description: 'A young paper ball',
        spriteWidth: 46,
        spriteHeight: 44,
      ),
      EvolutionStage(
        level: 2,
        sprite: 'papery2_sprite.png',
        name: 'Papery',
        xpRequired: 100,
        description: 'An expert recycling champion',
        spriteWidth: 62,
        spriteHeight: 62,
      ),
      EvolutionStage(
        level: 3,
        sprite: 'papery3_sprite.png',
        name: 'Ultra-Papery',
        xpRequired: 250,
        description: 'Master of paper recycling',
        spriteWidth: 80,
        spriteHeight: 80,
      ),
    ],
    'plasticy': [
      EvolutionStage(
        level: 1,
        sprite: 'plasticy_sprite.png',
        name: 'Mini-Plasticy',
        xpRequired: 0,
        description: 'A young plastic bag',
        spriteWidth: 46,
        spriteHeight: 44,
      ),
      EvolutionStage(
        level: 2,
        sprite: 'plasticy2_sprite.png',
        name: 'Plasticy',
        xpRequired: 100,
        description: 'A seasoned pollution fighter',
        spriteWidth: 62,
        spriteHeight: 62,
      ),
      EvolutionStage(
        level: 3,
        sprite: 'plasticy3_sprite.png',
        name: 'Ultra-Plasticy',
        xpRequired: 250,
        description: 'Master plastic pollution fighter',
        spriteWidth: 80,
        spriteHeight: 80,
      ),
    ],
    'metaly': [
      EvolutionStage(
        level: 1,
        sprite: 'metaly_sprite.png',
        name: 'Mini-Metaly',
        xpRequired: 0,
        description: 'A young metal can',
        spriteWidth: 46,
        spriteHeight: 44,
      ),
      EvolutionStage(
        level: 2,
        sprite: 'metaly2_sprite.png',
        name: 'Metaly',
        xpRequired: 100,
        description: 'An expert metal recycler',
        spriteWidth: 62,
        spriteHeight: 62,
      ),
      EvolutionStage(
        level: 3,
        sprite: 'metaly3_sprite.png',
        name: 'Ultra-Metaly',
        xpRequired: 250,
        description: 'Master of metal recycling',
        spriteWidth: 80,
        spriteHeight: 80,
      ),
    ],
  };

  /// Get the current evolution stage based on XP
  static EvolutionStage getCurrentStage(String petType, int xp) {
    final stages = evolutionMap[petType] ?? [];
    if (stages.isEmpty) {
      throw Exception('Unknown pet type: $petType');
    }

    // Find the highest stage the pet qualifies for
    EvolutionStage currentStage = stages.first;
    for (var stage in stages) {
      if (xp >= stage.xpRequired) {
        currentStage = stage;
      } else {
        break;
      }
    }

    return currentStage;
  }

  /// Check if pet should evolve (XP crossed a threshold)
  static bool shouldEvolve(String petType, int oldXp, int newXp) {
    final oldStage = getCurrentStage(petType, oldXp);
    final newStage = getCurrentStage(petType, newXp);

    return newStage.level > oldStage.level;
  }

  /// Get the next evolution stage (if any)
  static EvolutionStage? getNextStage(String petType, int currentXp) {
    final stages = evolutionMap[petType] ?? [];
    final currentStage = getCurrentStage(petType, currentXp);

    final currentIndex = stages.indexWhere(
      (s) => s.level == currentStage.level,
    );
    if (currentIndex != -1 && currentIndex < stages.length - 1) {
      return stages[currentIndex + 1];
    }

    return null; // Already at max evolution
  }

  /// Get XP needed for next evolution
  static int? getXpForNextEvolution(String petType, int currentXp) {
    final nextStage = getNextStage(petType, currentXp);
    return nextStage?.xpRequired;
  }
}

class EvolutionStage {
  final int level;
  final String sprite;
  final String name;
  final int xpRequired;
  final String description;
  final double spriteWidth;
  final double spriteHeight;

  const EvolutionStage({
    required this.level,
    required this.sprite,
    required this.name,
    required this.xpRequired,
    required this.description,
    required this.spriteWidth,
    required this.spriteHeight,
  });

  // Helper getter for Vector2
  Vector2 get spriteSize => Vector2(spriteWidth, spriteHeight);
}
