import 'package:flutter/material.dart';
import '../physics/page_turn_physics.dart';

/// CustomPainter that renders a soft dynamic cast shadow onto the revealed page underneath.
class PageShadowPainter extends CustomPainter {
  const PageShadowPainter({
    required this.geometry,
    required this.isForward,
    required this.pageHeight,
  });

  final CastShadowGeometry geometry;
  final bool isForward;
  final double pageHeight;

  @override
  void paint(Canvas canvas, Size size) {
    if (geometry.opacity < 0.005 || geometry.width <= 0) return;

    final rect = Rect.fromLTWH(
      geometry.offset.dx,
      0,
      geometry.width,
      pageHeight,
    );

    final gradient = LinearGradient(
      begin: isForward ? Alignment.centerLeft : Alignment.centerRight,
      end: isForward ? Alignment.centerRight : Alignment.centerLeft,
      stops: const [0.0, 0.35, 1.0],
      colors: [
        Colors.black.withValues(alpha: geometry.opacity),
        Colors.black.withValues(alpha: geometry.opacity * 0.4),
        Colors.transparent,
      ],
    );

    final paint = Paint()
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.fill;

    canvas.drawRect(rect, paint);
  }

  @override
  bool shouldRepaint(covariant PageShadowPainter oldDelegate) {
    return oldDelegate.geometry.opacity != geometry.opacity ||
        oldDelegate.geometry.offset != geometry.offset ||
        oldDelegate.geometry.width != geometry.width;
  }
}
