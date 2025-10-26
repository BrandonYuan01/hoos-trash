import 'package:flutter/material.dart';

import 'leaderboard/leaderboard_screen.dart';
import 'map/map_screen.dart';
import 'pet/pet_screen.dart';
import 'profile/profile_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import '../auth_service.dart';

/**This is the HomeScreen page
 * It shows the Map Page as the landing page
 * It handles the bottom nav bar logic
 */

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final isAuthed = snap.data != null;
        return _NavShell(isAuthed: isAuthed);
      },
    );
  }

  //State<HomeScreen> createState() => _HomeScreenState();
}

class _NavShell extends StatefulWidget {
  final bool isAuthed;
  const _NavShell({super.key, required this.isAuthed});

  @override
  State<_NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<_NavShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Pages shown in each tab (order matches destinations below).
    final List<Widget> pages = widget.isAuthed
        ? const <Widget>[
            MapScreen(),
            LeaderboardScreen(),
            PetScreen(),
            ProfileTab(),
          ]
        : const <Widget>[MapScreen(), LeaderboardScreen(), ProfileTab()];

    // Bottom-nav destinations for each state.
    final List<NavigationDestination> destinations = widget.isAuthed
        ? const <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(
              icon: Icon(Icons.leaderboard),
              label: 'Leaderboard',
            ),
            NavigationDestination(icon: Icon(Icons.pets), label: 'Pet'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ]
        : const <NavigationDestination>[
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(
              icon: Icon(Icons.leaderboard),
              label: 'Leaderboard',
            ),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ];

    return Scaffold(
      // Keeps each tab's state alive while switching
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: destinations,
      ),
    );
  }
}
