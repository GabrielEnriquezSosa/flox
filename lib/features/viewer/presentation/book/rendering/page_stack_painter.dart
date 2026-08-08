import 'package:flutter/material.dart';

/// CustomPainter for rendering subtle layered page thickness edges on the outer book margins.
class PageStackPainter extends CustomPainter {
  const PageStackPainter({
    required this.isRight,
    required this.spreadCount,
    required this.currentIndex,
    this.maxLayers = 4,
  });

  final bool isRight;
  final int spreadCount;
  final int currentIndex;
  final int maxLayers;

  @override
  void paint(Canvas canvas, Size size) {
    final remaining = isRight
        ? (spreadCount - 1 - currentIndex).clamp(0, maxLayers)
        : currentIndex.clamp(0, maxLayers);

    if (remaining <= 0) return;

    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = remaining; i >= 1; i--) {
      final offset = i * 2.0;
      final shade = (i * 0.04).clamp(0.02, 0.25);
      paint.color = Colors.black.withValues(alpha: shade);

      final rect = isRight
          ? Rect.fromLTWH(size.width + offset - 2, 0, 2, size.height)
          : Rect.fromLTWH(-offset, 0, 2, size.height);

      canvas.drawRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant PageStackPainter oldDelegate) {
    return oldDelegate.currentIndex != currentIndex ||
        oldDelegate.spreadCount != spreadCount;
  }
}
