import 'package:flutter/material.dart';
import 'package:hoostrash/screens/pet/choose_pet_screen.dart';

import 'leaderboard/leaderboard_screen.dart';
import 'map/map_screen.dart';
import 'pet/pet_screen.dart';
import 'profile/profile_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// This is the HomeScreen page
/// It shows the Map Page as the landing page
/// It handles the bottom nav bar logic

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

        // If user is not logged in, show normal nav without pet tab
        if (authSnapshot.data == null) {
          return const _NavShell(isAuthed: false);
        }

        // User is logged in - use StreamBuilder to watch for pet changes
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

            // If no pet exists, show ChoosePetScreen
            if (!petSnapshot.hasData || !petSnapshot.data!.exists) {
              return const ChoosePetScreen();
            }

            // User has a pet - show main application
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

      // ----- UPDATED MODERN NAVBAR -----
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Color(0xFFE5E7EB), 
              width: 2.0
            ), // subtle divider
          ),
        ),
        child: NavigationBarTheme(
          data: NavigationBarThemeData(
            backgroundColor: Color(0xFFFAFAF9), // clean white
            indicatorColor: Colors.transparent,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
            iconTheme:
                WidgetStateProperty.resolveWith<IconThemeData>((states) {
              if (states.contains(WidgetState.selected)) {
                return const IconThemeData(
                  color: Color(0xFF22C55E), // modern green accent
                  size: 32,
                );
              }
              return const IconThemeData(
                color: Color(0xFF9CA3AF), // soft gray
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
