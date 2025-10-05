import 'package:flutter/material.dart';
import 'friends_leaderboard.dart';

class GlobalLeaderboardScreen extends StatelessWidget {
  const GlobalLeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> globalLeaders = [
      {'name': 'abcde', 'xp': 200},
      {'name': 'fghil', 'xp': 190},
      {'name': '12345', 'xp': 180},
      {'name': 'qwerty', 'xp': 170},
      {'name': 'plastic', 'xp': 160},
      {'name': 'yay', 'xp': 150},
      {'name': 'okkk', 'xp': 140},
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        title: const Text('Social', style: TextStyle(color: Colors.grey)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Header with toggle button
          Container(
            color: const Color(0xFFAAD293),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Expanded(
                  child: Text(
                    'Leaderboard',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                // 👥 Switch to Friends
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FriendsLeaderboardScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.people, color: Colors.white, size: 18),
                  label: const Text(
                    'Friends',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),
          const Text(
            '59 pieces picked up today!\n563 in total!',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.black87),
          ),
          const SizedBox(height: 12),

          // Leaderboard list
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      blurRadius: 4,
                      color: Colors.black.withOpacity(0.1),
                    ),
                  ],
                ),
                child: ListView.builder(
                  itemCount: globalLeaders.length,
                  itemBuilder: (context, index) {
                    final item = globalLeaders[index];
                    final rank = index + 1;
                    return ListTile(
                      leading: Text('$rank',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18)),
                      title: Text(item['name']),
                      trailing: Text('${item['xp']}xp',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),
          const Text(
            "You're 10th in the global leaderboard",
            style: TextStyle(fontSize: 15, color: Colors.black87),
          ),
          const SizedBox(height: 10),

          // Bottom nav icons
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: const [
                Icon(Icons.map, color: Colors.green),
                Icon(Icons.groups, color: Colors.blueGrey),
                Icon(Icons.recycling, color: Colors.green),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
