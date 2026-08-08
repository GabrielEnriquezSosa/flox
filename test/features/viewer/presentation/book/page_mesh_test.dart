import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:flox/features/viewer/presentation/book/controller/page_turn_state.dart';
import 'package:flox/features/viewer/presentation/book/mesh/page_mesh_builder.dart';
import 'package:flox/features/viewer/presentation/book/mesh/page_vertex.dart';
import 'package:flox/features/viewer/presentation/book/mesh/perspective_projector.dart';
import 'package:flox/features/viewer/presentation/book/physics/page_turn_physics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PageMeshBuilder & PageMesh Unit Tests', () {
    test('buildGrid creates (cols+1)*(rows+1) vertices and cols*rows*6 indices', () {
      final mesh = PageMeshBuilder.buildGrid(
        pageWidth: 200,
        pageHeight: 300,
        columns: 32,
        rows: 6,
      );

      // (32 + 1) * (6 + 1) = 33 * 7 = 231 vertices
      expect(mesh.vertexCount, 231);
      // 32 * 6 quads * 2 triangles * 3 indices = 1152 indices
      expect(mesh.indices.length, 1152);
      expect(mesh.triangleCount, 384);
    });

    test('UV texture coordinates are normalized in [0.0, 1.0]', () {
      final mesh = PageMeshBuilder.buildGrid(
        pageWidth: 100,
        pageHeight: 100,
        columns: 8,
        rows: 4,
      );

      for (final v in mesh.vertices) {
        expect(v.u, greaterThanOrEqualTo(0.0));
        expect(v.u, lessThanOrEqualTo(1.0));
        expect(v.v, greaterThanOrEqualTo(0.0));
        expect(v.v, lessThanOrEqualTo(1.0));
      }
    });

    test('buildUiVertices constructs valid Vertices object with matching points', () {
      final mesh = PageMeshBuilder.buildGrid(
        pageWidth: 100,
        pageHeight: 100,
        columns: 4,
        rows: 2,
      );

      final points = List.generate(mesh.vertexCount, (i) => Offset(i.toDouble(), i.toDouble()));
      final uiVerts = mesh.buildUiVertices(points, const Size(100, 100));
      expect(uiVerts, isNotNull);
    });
  });

  group('PageTurnPhysics & Deformation Unit Tests', () {
    const physics = PageTurnPhysics();
    const pageSize = Size(200, 300);

    test('computeState returns resting state when pointer is at edge', () {
      final state = physics.computeState(
        pointer: const Offset(200, 150),
        pageSize: pageSize,
        isForward: true,
      );
      expect(state.progress, 0.0);
      expect(state.isResting, isTrue);
    });

    test('computeState clamps curl radius within [minCurlRadius, maxCurlRadius]', () {
      for (double x = 0; x <= 200; x += 20) {
        final state = physics.computeState(
          pointer: Offset(x, 150),
          pageSize: pageSize,
          isForward: true,
        );
        expect(state.curlRadius, greaterThanOrEqualTo(physics.minCurlRadius));
        expect(state.curlRadius, lessThanOrEqualTo(physics.maxCurlRadius));
      }
    });

    test('deformMesh lifts vertices in Z on the moving side of fold line', () {
      final mesh = PageMeshBuilder.buildGrid(
        pageWidth: pageSize.width,
        pageHeight: pageSize.height,
        columns: 16,
        rows: 4,
      );

      final state = physics.computeState(
        pointer: const Offset(100, 150), // 50% drag
        pageSize: pageSize,
        isForward: true,
      );

      final deformed = physics.deformMesh(
        mesh: mesh,
        state: state,
        pageSize: pageSize,
      );

      expect(deformed.length, mesh.vertices.length);

      // Check that at least some vertices have positive Z elevation
      final maxZ = deformed.map((v) => v.z).reduce((a, b) => a > b ? a : b);
      expect(maxZ, greaterThan(0.0));
    });

    test('computeCastShadow peaks mid-turn and returns 0 at rest', () {
      final restShadow = physics.computeCastShadow(
        state: PageTurnState.resting,
        pageSize: pageSize,
      );
      expect(restShadow.opacity, 0.0);

      final midState = PageTurnState(
        pointer: const Offset(100, 150),
        progress: 0.5,
        isForward: true,
      );
      final midShadow = physics.computeCastShadow(
        state: midState,
        pageSize: pageSize,
      );
      expect(midShadow.opacity, greaterThan(0.20));
      expect(midShadow.width, greaterThan(0.0));
    });
  });

  group('PerspectiveProjector Unit Tests', () {
    const projector = PerspectiveProjector(focalLength: 1000);

    test('project projects flat z=0 vertex without perspective distortion', () {
      final p = projector.project(
        const Offset(100, 100).toVertex(),
        viewportSize: const Size(200, 200),
        pageOrigin: Offset.zero,
      );
      expect(p.dx, closeTo(100.0, 1e-3));
      expect(p.dy, closeTo(100.0, 1e-3));
    });

    test('project scales vertex with positive z toward vanishing point', () {
      final p = projector.project(
        const PageVertex(x: 150, y: 150, z: 200, u: 0.5, v: 0.5),
        viewportSize: const Size(200, 200),
        pageOrigin: Offset.zero,
      );
      // Vanishing point is at (100, 100). Point (150, 150) moves closer to center.
      expect(p.dx, lessThan(150.0));
      expect(p.dy, lessThan(150.0));
    });
  });
}

extension on Offset {
  PageVertex toVertex() => PageVertex(x: dx, y: dy, z: 0.0, u: 0.0, v: 0.0);
}
