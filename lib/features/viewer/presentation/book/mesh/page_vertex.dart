import 'dart:ui';

/// Represents a single vertex in a deformable 3D page mesh.
///
/// Contains:
///  - 3D spatial position: [x], [y], [z]
///  - 2D texture coordinate: [u], [v] in normalized [0, 1] space.
class PageVertex {
  const PageVertex({
    required this.x,
    required this.y,
    this.z = 0.0,
    required this.u,
    required this.v,
  });

  final double x;
  final double y;
  final double z;
  final double u;
  final double v;

  /// Returns 2D planar position (ignoring depth z).
  Offset get position2D => Offset(x, y);

  /// Returns normalized texture coordinate.
  Offset get textureCoord => Offset(u, v);

  PageVertex copyWith({
    double? x,
    double? y,
    double? z,
    double? u,
    double? v,
  }) {
    return PageVertex(
      x: x ?? this.x,
      y: y ?? this.y,
      z: z ?? this.z,
      u: u ?? this.u,
      v: v ?? this.v,
    );
  }

  @override
  String toString() => 'PageVertex(x: ${x.toStringAsFixed(1)}, y: ${y.toStringAsFixed(1)}, z: ${z.toStringAsFixed(1)}, u: ${u.toStringAsFixed(2)}, v: ${v.toStringAsFixed(2)})';
}
