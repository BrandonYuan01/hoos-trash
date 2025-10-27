import 'package:flame/components.dart';
import 'package:flame/game.dart';

class PetAnimation extends FlameGame {
  late SpriteAnimationComponent pet;

  @override
  Future<void> onLoad() async {
    final spriteSheet = await images.load('sprite.png');

    final animation = SpriteAnimation.fromFrameData(
      spriteSheet,
      SpriteAnimationData.sequenced(
        amount: 4,
        textureSize: Vector2(47, 47),
        stepTime: 0.25,
      ),
    );

    pet = SpriteAnimationComponent()
      ..animation = animation
      ..size = Vector2(250, 250)
      ..position = Vector2(0, 0);

    add(pet);
  }
}
