import 'package:flutter/material.dart';

class PetPin extends StatelessWidget {
  final Widget petAnimation;

  const PetPin({super.key, required this.petAnimation});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // circular avatar
        Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                blurRadius: 6,
                offset: const Offset(0, 3),
                color: Colors.black.withOpacity(0.25),
              ),
            ],
          ),
          padding: const EdgeInsets.all(2),
          child: ClipOval(
            child: FittedBox(
              fit: BoxFit.contain,
              // Give the game a big virtual canvas, then scale it down
              child: SizedBox(width: 200, height: 200, child: petAnimation),
            ),
          ),
        ),

        // little pointer under the circle
        Transform.translate(
          offset: const Offset(0, -4),
          child: CustomPaint(
            size: const Size(18, 10),
            painter: _PinPointerPainter(
              color: Colors.white,
              shadowColor: Colors.black.withOpacity(0.25),
            ),
          ),
        ),
      ],
    );
  }
}

class _PinPointerPainter extends CustomPainter {
  final Color color;
  final Color shadowColor;

  _PinPointerPainter({required this.color, required this.shadowColor});

  @override
  void paint(Canvas canvas, Size size) {
    final shadowPaint = Paint()
      ..color = shadowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
    final shadowPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(shadowPath.shift(const Offset(0, 1)), shadowPaint);

    final paint = Paint()..color = color;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PinPointerPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.shadowColor != shadowColor;
  }
}
