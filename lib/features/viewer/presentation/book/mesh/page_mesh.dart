import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'page_vertex.dart';

/// Container for a triangulated 3D mesh surface.
///
/// Holds the list of [PageVertex] objects and triangle index buffers.
/// Capable of constructing a hardware-accelerated [ui.Vertices] instance for
/// [Canvas.drawVertices].
class PageMesh {
  const PageMesh({
    required this.vertices,
    required this.indices,
    required this.columns,
    required this.rows,
  });

  final List<PageVertex> vertices;
  final Uint16List indices;
  final int columns;
  final int rows;

  int get vertexCount => vertices.length;
  int get triangleCount => indices.length ~/ 3;

  /// Builds a [ui.Vertices] object from the current 2D projected vertex coordinates
  /// and texture coordinates scaled to [textureSize].
  ui.Vertices buildUiVertices(
    List<Offset> projectedPoints,
    Size textureSize, {
    bool flipHorizontalUV = false,
  }) {
    assert(projectedPoints.length == vertices.length);

    final positions = Float32List(projectedPoints.length * 2);
    final texCoords = Float32List(vertices.length * 2);

    for (int i = 0; i < vertices.length; i++) {
      positions[i * 2] = projectedPoints[i].dx;
      positions[i * 2 + 1] = projectedPoints[i].dy;

      final u = flipHorizontalUV ? (1.0 - vertices[i].u) : vertices[i].u;
      texCoords[i * 2] = u * textureSize.width;
      texCoords[i * 2 + 1] = vertices[i].v * textureSize.height;
    }

    return ui.Vertices.raw(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: texCoords,
      indices: indices,
    );
  }
}
