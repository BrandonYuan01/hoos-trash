import 'package:flutter/material.dart';

class NoBounceScrollBehavior extends MaterialScrollBehavior {
  const NoBounceScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    // Removes iOS-style bounce; uses Android-like clamping instead
    return const ClampingScrollPhysics();
  }
}
