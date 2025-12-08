import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class PetAnimation extends FlameGame {
  late SpriteAnimationComponent pet;
  final String spriteFile;
  final Vector2? textureSize; // Optional: custom sprite frame size
  final int frameCount; // Optional: number of frames in animation

  PetAnimation({
    required this.spriteFile,
    this.textureSize, // If null, defaults to Vector2(46, 44)
    this.frameCount = 4, // Default to 4 frames
  });

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    final spriteSheet = await images.load('sprites/$spriteFile');

    // Use provided textureSize or default to (46, 44)
    final effectiveTextureSize = textureSize ?? Vector2(46, 44);

    final animation = SpriteAnimation.fromFrameData(
      spriteSheet,
      SpriteAnimationData.sequenced(
        amount: frameCount,
        textureSize: effectiveTextureSize,
        stepTime: 0.25,
      ),
    );

    pet = SpriteAnimationComponent()
      ..animation = animation
      ..size = Vector2(200, 200)
      ..position = Vector2(0, 0);

    add(pet);
  }
}
