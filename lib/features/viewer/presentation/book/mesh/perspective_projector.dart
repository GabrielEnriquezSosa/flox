import 'dart:ui';
import 'page_vertex.dart';

/// Camera perspective projection model that transforms 3D mesh points into 2D canvas coordinates.
class PerspectiveProjector {
  const PerspectiveProjector({
    this.focalLength = 1200.0,
    this.vanishX = 0.5,
    this.vanishY = 0.5,
  });

  /// The camera focal length in pixels.
  final double focalLength;

  /// Normalized vanishing point center along X (0.5 = center).
  final double vanishX;

  /// Normalized vanishing point center along Y (0.5 = center).
  final double vanishY;

  /// Projects a 3D [PageVertex] onto 2D canvas space with respect to [viewportSize] and [pageOrigin].
  Offset project(
    PageVertex vertex, {
    required Size viewportSize,
    required Offset pageOrigin,
  }) {
    final cx = viewportSize.width * vanishX;
    final cy = viewportSize.height * vanishY;

    // World 3D coordinates
    final wx = pageOrigin.dx + vertex.x;
    final wy = pageOrigin.dy + vertex.y;
    final wz = vertex.z;

    // Perspective scale factor
    final scale = focalLength / (focalLength + wz);

    // Project relative to vanishing point center
    final px = cx + (wx - cx) * scale;
    final py = cy + (wy - cy) * scale;

    return Offset(px, py);
  }

  /// Projects a batch of [vertices] into a list of 2D [Offset] points.
  List<Offset> projectAll(
    List<PageVertex> vertices, {
    required Size viewportSize,
    required Offset pageOrigin,
  }) {
    return List<Offset>.generate(vertices.length, (i) {
      return project(
        vertices[i],
        viewportSize: viewportSize,
        pageOrigin: pageOrigin,
      );
    });
  }
}
