import 'package:flutter/material.dart';

/// CustomPainter for the central book spine shadow and crease occlusion.
class SpinePainter extends CustomPainter {
  const SpinePainter({
    this.width = 16.0,
    this.intensity = 0.18,
  });

  final double width;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, width, size.height);

    final gradient = LinearGradient(
      colors: [
        Colors.transparent,
        Colors.black.withValues(alpha: intensity * 0.25),
        Colors.black.withValues(alpha: intensity),
        Colors.black.withValues(alpha: intensity * 0.25),
        Colors.transparent,
      ],
      stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant SpinePainter oldDelegate) =>
      oldDelegate.intensity != intensity || oldDelegate.width != width;
}
