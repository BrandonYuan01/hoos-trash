import 'package:flutter/material.dart';

class GlobalLeaderboardScreen extends StatelessWidget {
  const GlobalLeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    //stand in data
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
          // Header
          Container(
            color: const Color(0xFFAAD293),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: const Text(
              'Leaderboard',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          // Daily + total stats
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
                      leading: Text(
                        '$rank',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      title: Text(
                        item['name'],
                        style: const TextStyle(color: Colors.black),
                      ),
                      trailing: Text(
                        '${item['xp']}xp',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Footer text
          const Text(
            "You're 10th in the global leaderboard",
            style: TextStyle(
              color: Colors.black87,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 10),

          // Bottom nav bar (static)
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
