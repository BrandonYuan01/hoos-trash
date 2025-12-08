import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';

class PetAnimation extends FlameGame {
  late SpriteAnimationComponent pet;
  final String spriteFile;
  final Vector2? textureSize; // Optional: custom sprite frame size
  final int frameCount; // Optional: number of frames in animation
  final Vector2? displaySize; // Optional: custom display size

  PetAnimation({
    required this.spriteFile,
    this.textureSize, // If null, defaults to Vector2(46, 44)
    this.frameCount = 4, // Default to 4 frames
    this.displaySize, // If null, defaults to Vector2(200, 200)
  });

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  Future<void> onLoad() async {
    final spriteSheet = await images.load('sprites/$spriteFile');

    // Use provided textureSize or default to (46, 44)
    final effectiveTextureSize = textureSize ?? Vector2(46, 44);

    // Use provided displaySize or default to (200, 200)
    final effectiveDisplaySize = displaySize ?? Vector2(200, 200);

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
      ..size = effectiveDisplaySize
      ..position = Vector2(0, 0);

    add(pet);
  }
}
