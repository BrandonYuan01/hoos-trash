import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../models/achievement.dart';
import '../widgets/green_header_bar.dart';

class AchievementsScreen extends StatelessWidget {
  final AchievementManager manager;

  const AchievementsScreen({super.key, required this.manager});

  @override
  Widget build(BuildContext context) {
    final achievements = manager.achievements;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(
        title: 'Achievements',
        showClose: true,
        onClose: () => Navigator.pop(context),
      ),
      body: ListView.builder(
        itemCount: achievements.length,
        itemBuilder: (context, index) {
          final a = achievements[index];
          return ListTile(
            leading: SvgPicture.asset(
              a.iconPath,
              colorFilter: a.unlocked
                  ? null
                  : ColorFilter.mode(Colors.grey, BlendMode.srcIn),
              width: 50,
              height: 50,
            ),
            title: Text(a.title),
            subtitle: Text(a.description),
            trailing: Icon(
              a.unlocked ? Icons.check_circle : Icons.lock,
              color: a.unlocked ? Colors.green : Colors.grey,
            ),
          );
        },
      ),
    );
  }
}
