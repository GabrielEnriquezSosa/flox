import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../controller/page_turn_state.dart';
import '../mesh/page_mesh.dart';
import '../mesh/page_vertex.dart';
import '../mesh/perspective_projector.dart';

/// CustomPainter that renders a 3D deformed page mesh onto the GPU canvas via [Canvas.drawVertices].
class PageMeshPainter extends CustomPainter {
  PageMeshPainter({
    required this.mesh,
    required this.deformedVertices,
    required this.frontImage,
    this.backImage,
    required this.state,
    required this.projector,
    required this.pageSize,
  });

  final PageMesh mesh;
  final List<PageVertex> deformedVertices;
  final ui.Image? frontImage;
  final ui.Image? backImage;
  final PageTurnState state;
  final PerspectiveProjector projector;
  final Size pageSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (deformedVertices.isEmpty) return;

    final isBackFace = state.isBackFace;
    final activeImage = isBackFace ? (backImage ?? frontImage) : frontImage;

    // Project 3D deformed vertices to 2D canvas coordinates
    final projected = projector.projectAll(
      deformedVertices,
      viewportSize: size,
      pageOrigin: Offset.zero,
    );

    if (activeImage != null) {
      final imgSize = Size(activeImage.width.toDouble(), activeImage.height.toDouble());
      final vertices = mesh.buildUiVertices(
        projected,
        imgSize,
        flipHorizontalUV: isBackFace,
      );

      final paint = Paint()
        ..isAntiAlias = true
        ..shader = ImageShader(
          activeImage,
          TileMode.clamp,
          TileMode.clamp,
          Matrix4.identity().storage,
        );

      canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    } else {
      // Fallback solid color rendering with grid shading if image is not yet loaded
      final vertices = mesh.buildUiVertices(
        projected,
        pageSize,
        flipHorizontalUV: isBackFace,
      );

      final fallbackColor = isBackFace ? const Color(0xFF27AE60) : const Color(0xFFE74C3C);
      final paint = Paint()
        ..color = fallbackColor
        ..style = PaintingStyle.fill;

      canvas.drawVertices(vertices, BlendMode.srcOver, paint);
    }

    // Subtle self-shadowing overlay on the turning surface (peaks mid-fold)
    final progress = state.progress;
    final selfShadowAlpha = (progress * (1.0 - progress) * 4.0 * 0.15).clamp(0.0, 0.18);
    if (selfShadowAlpha > 0.005) {
      final shadowVertices = mesh.buildUiVertices(
        projected,
        pageSize,
      );
      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: selfShadowAlpha)
        ..blendMode = BlendMode.darken;
      canvas.drawVertices(shadowVertices, BlendMode.srcOver, shadowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant PageMeshPainter oldDelegate) {
    return oldDelegate.state.progress != state.progress ||
        oldDelegate.state.pointer != state.pointer ||
        oldDelegate.frontImage != frontImage ||
        oldDelegate.backImage != backImage;
  }
}
