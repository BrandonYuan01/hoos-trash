import 'package:flutter/material.dart';

// model for achievements
class Achievement {
  final String id;
  final String title;
  final String description;
  final String iconPath;
  bool unlocked;

  Achievement({
    required this.id,
    required this.title,
    required this.description,
    required this.iconPath,
    this.unlocked = false,
  });
}

// list of achievements (need to add more..)
final List<Achievement> allAchievements = [
  Achievement(
    id: 'first_trash_logged',
    title: 'First Trash Log!',
    description: 'Successfully logged your first trash.',
    iconPath: 'assets/images/badges/first.svg',
  ),
  Achievement(
    id: 'ten_trash',
    title: 'Newbie Groundskeeper',
    description: 'Log trash 10 times.',
    iconPath: 'assets/images/badges/ten.svg',
  ),
];

// achievement logic (methods for checking and unlocking player achievements)
class AchievementManager {
  List<Achievement> achievements = allAchievements;

  void checkAchievements({required int gamesPlayed}) {
    if (gamesPlayed >= 1) unlock('first_win');
    if (gamesPlayed >= 10) unlock('ten_games');
  }

  void unlock(String id) {
    final achievement = achievements.firstWhere((a) => a.id == id);
    if (!achievement.unlocked) {
      achievement.unlocked = true;
      debugPrint('Achievement unlocked: ${achievement.title}');
      // call popup here
    }
  }

  List<Achievement> getUnlocked() =>
      achievements.where((a) => a.unlocked).toList();
}
