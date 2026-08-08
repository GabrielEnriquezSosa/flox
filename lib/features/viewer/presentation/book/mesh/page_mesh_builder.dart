import 'dart:typed_data';
import 'page_mesh.dart';
import 'page_vertex.dart';

/// Factory for generating subdivided rectangular triangulated page meshes.
class PageMeshBuilder {
  const PageMeshBuilder._();

  /// Builds a [PageMesh] of width [pageWidth] and height [pageHeight] subdivided
  /// into [columns] horizontal segments and [rows] vertical segments.
  static PageMesh buildGrid({
    required double pageWidth,
    required double pageHeight,
    int columns = 32,
    int rows = 6,
  }) {
    assert(columns >= 1 && rows >= 1);

    final totalCols = columns + 1;
    final totalRows = rows + 1;
    final vertexCount = totalCols * totalRows;

    final vertices = List<PageVertex>.generate(vertexCount, (index) {
      final c = index % totalCols;
      final r = index ~/ totalCols;

      final u = c / columns;
      final v = r / rows;

      return PageVertex(
        x: u * pageWidth,
        y: v * pageHeight,
        z: 0.0,
        u: u,
        v: v,
      );
    });

    // 2 triangles per quad cell => 6 indices per cell
    final quadCount = columns * rows;
    final indices = Uint16List(quadCount * 6);

    int idx = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < columns; c++) {
        final topLeft = (r * totalCols) + c;
        final topRight = topLeft + 1;
        final bottomLeft = ((r + 1) * totalCols) + c;
        final bottomRight = bottomLeft + 1;

        // Triangle 1: Top-Left -> Top-Right -> Bottom-Left
        indices[idx++] = topLeft;
        indices[idx++] = topRight;
        indices[idx++] = bottomLeft;

        // Triangle 2: Top-Right -> Bottom-Right -> Bottom-Left
        indices[idx++] = topRight;
        indices[idx++] = bottomRight;
        indices[idx++] = bottomLeft;
      }
    }

    return PageMesh(
      vertices: vertices,
      indices: indices,
      columns: columns,
      rows: rows,
    );
  }
}
