import 'package:flutter/material.dart';

class MapTopToggle extends StatelessWidget {
  final bool showFriends;
  final VoidCallback onShowMine;
  final VoidCallback onShowFriends;

  const MapTopToggle({
    super.key,
    required this.showFriends,
    required this.onShowMine,
    required this.onShowFriends,
  });

  Widget _toggleButton({
    required IconData icon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 60,
        height: 40,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFA3CBEE) : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Icon(icon, color: isActive ? Colors.black : Colors.white, size: 22),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 55,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0XFF759EBD),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _toggleButton(
                icon: Icons.person,
                isActive: !showFriends,
                onTap: onShowMine,
              ),
              _toggleButton(
                icon: Icons.people,
                isActive: showFriends,
                onTap: onShowFriends,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
