import 'package:flutter/material.dart';
import 'page_turn_geometry.dart';

/// Custom painter that renders the dynamic cast shadow over the revealed base page.
class CastShadowPainter extends CustomPainter {
  const CastShadowPainter({
    required this.turnRatio,
    required this.isForward,
    this.maxOpacity = PageTurnGeometry.maxShadowOpacity,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  });

  final double turnRatio;
  final bool isForward;
  final double maxOpacity;
  final BorderRadius borderRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = PageTurnGeometry.shadowOpacity(turnRatio, maxAlpha: maxOpacity);
    if (alpha < 0.005) return;

    final sweep = PageTurnGeometry.shadowSweep(turnRatio);
    final rect = Offset.zero & size;
    final rrect = borderRadius.toRRect(rect);

    final paint = Paint()
      ..shader = LinearGradient(
        begin: isForward ? Alignment.centerLeft : Alignment.centerRight,
        end: isForward ? Alignment.centerRight : Alignment.centerLeft,
        stops: [0.0, (sweep * 0.4).clamp(0.0, 1.0), sweep.clamp(0.0, 1.0), 1.0],
        colors: [
          Colors.black.withValues(alpha: alpha * 0.9),
          Colors.black.withValues(alpha: alpha * 0.6),
          Colors.black.withValues(alpha: alpha * 0.15),
          Colors.transparent,
        ],
      ).createShader(rect);

    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant CastShadowPainter oldDelegate) {
    return oldDelegate.turnRatio != turnRatio ||
        oldDelegate.isForward != isForward ||
        oldDelegate.maxOpacity != maxOpacity ||
        oldDelegate.borderRadius != borderRadius;
  }
}

/// Dynamic cast shadow widget layer projected onto base static pages during fold transitions.
class CastShadowLayer extends StatelessWidget {
  const CastShadowLayer({
    super.key,
    required this.turnRatio,
    required this.width,
    required this.height,
    required this.isForward,
    this.maxOpacity = PageTurnGeometry.maxShadowOpacity,
    this.borderRadius,
  });

  final double turnRatio;
  final double width;
  final double height;
  final bool isForward;
  final double maxOpacity;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final alpha = PageTurnGeometry.shadowOpacity(turnRatio, maxAlpha: maxOpacity);
    if (alpha < 0.005) return const SizedBox.shrink();

    final sweep = PageTurnGeometry.shadowSweep(turnRatio);
    final blur = PageTurnGeometry.shadowBlur(turnRatio);
    final br = borderRadius ??
        (isForward
            ? const BorderRadius.horizontal(right: Radius.circular(8))
            : const BorderRadius.horizontal(left: Radius.circular(8)));

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: alpha * 0.4),
            blurRadius: blur,
            spreadRadius: 1.0,
            offset: isForward ? Offset(blur * 0.25, 2.0) : Offset(-blur * 0.25, 2.0),
          ),
        ],
        gradient: LinearGradient(
          begin: isForward ? Alignment.centerLeft : Alignment.centerRight,
          end: isForward ? Alignment.centerRight : Alignment.centerLeft,
          stops: [0.0, (sweep * 0.4).clamp(0.0, 1.0), sweep.clamp(0.0, 1.0), 1.0],
          colors: [
            Colors.black.withValues(alpha: alpha * 0.9),
            Colors.black.withValues(alpha: alpha * 0.6),
            Colors.black.withValues(alpha: alpha * 0.15),
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}
