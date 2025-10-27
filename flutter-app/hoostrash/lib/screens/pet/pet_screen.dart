import 'package:flutter/material.dart';
import 'package:hoostrash/screens/widgets/green_header_bar.dart';
import 'package:flame/game.dart';
import '../widgets/pet_animation.dart';

class PetScreen extends StatelessWidget {
  const PetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeGreen = const Color(0xFFAAD293);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: GreenHeaderBar(title: 'Your Pet'),
      // content
      body: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const SizedBox(height: 20),

          // xp bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    Container(
                      height: 30,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    Container(
                      height: 30,
                      width:
                          (50 / 500) * MediaQuery.of(context).size.width * 0.8,
                      decoration: BoxDecoration(
                        color: Colors.lightGreen,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const Positioned.fill(
                      child: Center(
                        child: Text(
                          "50 / 500 XP",
                          style: TextStyle(
                            color: Color.fromARGB(255, 30, 41, 70),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // message
          Container(
            padding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Text(
              "Get more points to make your pet evolve!",
              style: TextStyle(
                color: Color.fromARGB(255, 30, 41, 70),
                fontSize: 27,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 45),

          // pet animation
          Center(
            child: SizedBox(
              height: 250,
              width: 250,
              child: GameWidget(game: PetAnimation()),
            ),
          ),
        ],
      ),
    );
  }
}
