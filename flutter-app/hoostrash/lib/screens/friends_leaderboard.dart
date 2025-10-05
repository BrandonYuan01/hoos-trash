import 'package:flutter/material.dart';

class FriendsLeaderboardScreen extends StatelessWidget {
  const FriendsLeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Example friend leaderboard data
    final List<Map<String, dynamic>> friendLeaders = [
      {'name': 'qwerty', 'xp': 170},
      {'name': 'you', 'xp': 120},
      {'name': 'hello', 'xp': 100},
      {'name': 'asdfg', 'xp': 60},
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
            color: const Color(0xFFAAD293), // light green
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
            '16 pieces picked up today!\n121 in total!',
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
                  itemCount: friendLeaders.length,
                  itemBuilder: (context, index) {
                    final item = friendLeaders[index];
                    final rank = index + 1;
                    final isYou = item['name'].toString().toLowerCase() == 'you';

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
                        style: TextStyle(
                          color: isYou ? Colors.green : Colors.black,
                          fontWeight:
                              isYou ? FontWeight.bold : FontWeight.normal,
                        ),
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
            "You're 2nd in your friend group",
            style: TextStyle(
              color: Colors.green,
              fontSize: 15,
            ),
          ),

          const SizedBox(height: 10),

          // Bottom nav bar (static icons)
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
