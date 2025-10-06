import 'package:flutter/material.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  bool showGlobal = true;

  final List<Map<String, dynamic>> globalLeaders = [
    {'name': 'abcde', 'xp': 200},
    {'name': 'fghil', 'xp': 190},
    {'name': '12345', 'xp': 180},
    {'name': 'qwerty', 'xp': 170},
    {'name': 'plastic', 'xp': 160},
    {'name': 'yay', 'xp': 150},
    {'name': 'okkk', 'xp': 140},
  ];

  final List<Map<String, dynamic>> friendLeaders = [
    {'name': 'qwerty', 'xp': 170},
    {'name': 'you', 'xp': 120},
    {'name': 'hello', 'xp': 100},
    {'name': 'asdfg', 'xp': 60},
  ];

  @override
  Widget build(BuildContext context) {
    final leaders = showGlobal ? globalLeaders : friendLeaders;
    final summaryText = showGlobal
        ? "59 pieces picked up today!\n563 in total!"
        : "16 pieces picked up today!\n121 in total!";
    final rankText = showGlobal
        ? "You're 10th in the global leaderboard"
        : "You're 2nd in your friend group";
    final rankColor = showGlobal ? Colors.black87 : Colors.green;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        title: const Text(
          'Leaderboard',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: Column(
        children: [
          // 🟩 Green header (summary + toggle buttons)
          Container(
            width: double.infinity,
            color: const Color(0xFFAAD293),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Toggle buttons aligned top-right
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      summaryText,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          _iconToggleButton(
                            icon: Icons.public, // 🌍
                            isActive: showGlobal,
                            onPressed: () {
                              setState(() => showGlobal = true);
                            },
                          ),
                          _iconToggleButton(
                            icon: Icons.people, // 👥
                            isActive: !showGlobal,
                            onPressed: () {
                              setState(() => showGlobal = false);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // 🧾 Leaderboard list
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
                  itemCount: leaders.length,
                  itemBuilder: (context, index) {
                    final item = leaders[index];
                    final rank = index + 1;
                    final isYou =
                        item['name'].toString().toLowerCase() == 'you';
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
          Text(
            rankText,
            style: TextStyle(fontSize: 15, color: rankColor),
          ),
          const SizedBox(height: 10),

          // 🔘 Bottom navigation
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

  // 🌍 / 👥 Icon toggle buttons
  Widget _iconToggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor:
              isActive ? Colors.blueGrey.shade400 : Colors.grey.shade300,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.all(8),
          minimumSize: const Size(40, 40),
        ),
        onPressed: onPressed,
        child: Icon(
          icon,
          color: Colors.white,
          size: 20,
        ),
      ),
    );
  }
}
