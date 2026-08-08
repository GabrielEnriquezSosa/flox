import 'dart:math';
import 'dart:ui';
import '../controller/page_turn_state.dart';
import '../mesh/page_mesh.dart';
import '../mesh/page_vertex.dart';

/// Physics engine that computes dynamic fold geometry and 3D vertex deformation.
class PageTurnPhysics {
  const PageTurnPhysics({
    this.minCurlRadius = 16.0,
    this.maxCurlRadius = 48.0,
    this.maxLift = 28.0,
  });

  final double minCurlRadius;
  final double maxCurlRadius;
  final double maxLift;

  /// Computes a [PageTurnState] from a touch point [pointer] on a page of [pageSize].
  PageTurnState computeState({
    required Offset pointer,
    required Size pageSize,
    required bool isForward,
  }) {
    final w = pageSize.width;
    final h = pageSize.height;

    // Normalized progress based on drag across width
    final double rawProgress;
    if (isForward) {
      rawProgress = (1.0 - (pointer.dx / w)).clamp(0.0, 1.0);
    } else {
      rawProgress = (pointer.dx / w).clamp(0.0, 1.0);
    }

    if (rawProgress <= 0.0) {
      return PageTurnState.resting.copyWith(isForward: isForward);
    }

    // Dynamic curl radius: tightens slightly as the page is fully turned
    final curlRadius = (minCurlRadius +
            (maxCurlRadius - minCurlRadius) * sin(rawProgress * pi))
        .clamp(minCurlRadius, maxCurlRadius);

    // Calculate fold angle from vertical pointer deviation
    final dy = pointer.dy - (h / 2.0);
    final normalizedDy = (dy / h).clamp(-0.8, 0.8);
    // Subtle crease tilt angle in radians
    final foldAngle = normalizedDy * 0.45 * sin(rawProgress * pi);

    // Fold origin along the outer horizontal edge
    final foldX = isForward ? (w * (1.0 - rawProgress)) : (w * rawProgress);
    final foldOrigin = Offset(foldX, pointer.dy);

    return PageTurnState(
      pointer: pointer,
      progress: rawProgress,
      isForward: isForward,
      foldOrigin: foldOrigin,
      foldAngle: foldAngle,
      curlRadius: curlRadius,
    );
  }

  /// Deforms all vertices in [mesh] into 3D space $(x, y, z)$ according to [state] and [pageSize].
  List<PageVertex> deformMesh({
    required PageMesh mesh,
    required PageTurnState state,
    required Size pageSize,
  }) {
    if (state.isResting) {
      return mesh.vertices;
    }

    final progress = state.progress;
    final r = state.curlRadius;
    final isForward = state.isForward;

    // Normal vector of the fold line (unit vector pointing toward outer edge)
    final cosA = cos(state.foldAngle);
    final sinA = sin(state.foldAngle);

    final foldOrigin = state.foldOrigin;

    return List<PageVertex>.generate(mesh.vertices.length, (i) {
      final v = mesh.vertices[i];

      // Vector from fold origin to vertex
      final vx = v.x - foldOrigin.dx;
      final vy = v.y - foldOrigin.dy;

      // Signed perpendicular distance d from fold line
      // Positive = on the moving leaf side; Negative = on the resting spine side
      final double d;
      if (isForward) {
        d = vx * cosA + vy * sinA;
      } else {
        d = -vx * cosA + vy * sinA;
      }

      if (d <= 0.0) {
        // Vertex is on the flat spine side before the crease
        return v.copyWith(z: 0.0);
      }

      final arcLimit = pi * r;

      if (d <= arcLimit) {
        // Vertex is within the cylindrical curl arc
        final phi = d / r;
        final z = r * (1.0 - cos(phi)) * (1.0 - (progress - 0.5).abs() * 0.4);
        final displacement = d - r * sin(phi);

        final nx = isForward ? cosA : -cosA;
        final ny = sinA;

        final newX = v.x - nx * displacement;
        final newY = v.y - ny * displacement;

        return v.copyWith(x: newX, y: newY, z: z);
      } else {
        // Vertex is in the turned flap past the curl cylinder
        final excess = d - arcLimit;
        final z = 2.0 * r * (1.0 - (progress - 0.5).abs() * 0.4);
        final displacement = d + excess;

        final nx = isForward ? cosA : -cosA;
        final ny = sinA;

        final newX = v.x - nx * displacement;
        final newY = v.y - ny * displacement;

        return v.copyWith(x: newX, y: newY, z: z);
      }
    });
  }

  /// Calculates dynamic cast shadow parameters (opacity, position, breadth) for the revealed base page.
  CastShadowGeometry computeCastShadow({
    required PageTurnState state,
    required Size pageSize,
  }) {
    if (state.isResting) {
      return const CastShadowGeometry(opacity: 0.0, offset: Offset.zero, width: 0.0);
    }

    final progress = state.progress;
    // Shadow opacity peaks mid-turn when the leaf is elevated high
    final opacity = (sin(progress * pi) * 0.38).clamp(0.0, 0.45);

    final w = pageSize.width;
    final shadowWidth = (w * 0.30 * (1.0 - (progress - 0.5).abs() * 0.6)).clamp(12.0, w * 0.40);

    final shadowX = state.isForward
        ? (state.foldOrigin.dx - shadowWidth * 0.3)
        : (state.foldOrigin.dx - shadowWidth * 0.7);

    return CastShadowGeometry(
      opacity: opacity,
      offset: Offset(shadowX, 0),
      width: shadowWidth,
    );
  }
}

class CastShadowGeometry {
  const CastShadowGeometry({
    required this.opacity,
    required this.offset,
    required this.width,
  });

  final double opacity;
  final Offset offset;
  final double width;
}
