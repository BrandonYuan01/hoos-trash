import 'package:flutter/material.dart';
import 'package:hoostrash/screens/pet/choose_pet_screen.dart';

import 'leaderboard/leaderboard_screen.dart';
import 'map/map_screen.dart';
import 'pet/pet_screen.dart';
import 'profile/profile_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// HomeScreen handles the bottom nav bar logic and shows the map as landing page
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authSnapshot.data == null) {
          return const _NavShell(isAuthed: false);
        }

        final user = authSnapshot.data!;

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection('pet')
              .doc('currentPet')
              .snapshots(),
          builder: (context, petSnapshot) {
            if (petSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!petSnapshot.hasData || !petSnapshot.data!.exists) {
              return const ChoosePetScreen();
            }

            return const _NavShell(isAuthed: true);
          },
        );
      },
    );
  }
}

class _NavShell extends StatefulWidget {
  final bool isAuthed;
  const _NavShell({required this.isAuthed});

  @override
  State<_NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<_NavShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    // Pages for each tab
    final List<Widget> pages = widget.isAuthed
        ? <Widget>[
            MapScreen(
              onProfileTap: () => setState(() => _index = 3), // Profile tab
            ),
            LeaderboardScreen(),
            PetScreen(),
            ProfileTab(),
          ]
        : <Widget>[
            MapScreen(
              onProfileTap: () => setState(() => _index = 2), // Profile tab
            ),
            LeaderboardScreen(),
            ProfileTab(),
          ];

    // Bottom-nav destinations
    final List<NavigationDestination> destinations = widget.isAuthed
        ? const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.location_on_outlined),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.leaderboard),
              label: 'Leaderboard',
            ),
            NavigationDestination(icon: Icon(Icons.pets), label: 'Pet'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ]
        : const <NavigationDestination>[
            NavigationDestination(
              icon: Icon(Icons.location_on_outlined),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.leaderboard),
              label: 'Leaderboard',
            ),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ];

    final safeIndex = _index.clamp(0, destinations.length - 1);

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),

      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Color(0xFFE5E7EB),
              width: 2.0,
            ),
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: const Color(0xFFFAFAF9),
            indicatorColor: Colors.transparent,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
            iconTheme: WidgetStateProperty.resolveWith<IconThemeData>((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(
                  color: Color(0xFF22C55E),
                  size: 32,
                );
              }
              return const IconThemeData(
                color: Color(0xFF9CA3AF),
                size: 28,
              );
            }),
          ),
          child: NavigationBar(
            selectedIndex: safeIndex,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: destinations,
          ),
        ),
      ),
    );
  }
}
