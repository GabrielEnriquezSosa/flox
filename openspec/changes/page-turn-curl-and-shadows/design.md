# Design Document: Paper-Style Textured Mesh Page Turn

## Architecture Overview

The rendering engine separates physical simulation, 3D mesh geometry, and canvas draw calls into modular units under `lib/features/viewer/presentation/book/`:

```text
lib/features/viewer/presentation/book/
├── paper_book_view.dart             # Main book container widget
├── controller/
│   ├── page_turn_controller.dart    # Pan gesture kinematics & spring/ease snap
│   └── page_turn_state.dart         # Pointer, fold line, and progress state
├── mesh/
│   ├── page_vertex.dart             # 3D position (x, y, z) + UV (u, v)
│   ├── page_mesh.dart               # Vertices buffer, texture coords, triangle indices
│   ├── page_mesh_builder.dart       # Subdivided 32 × 6 triangular grid generator
│   └── perspective_projector.dart   # Camera perspective matrix projection (3D → 2D)
├── physics/
│   └── page_turn_physics.dart       # Distance-to-crease cylinder/cone deformation
└── rendering/
    ├── page_mesh_painter.dart       # CustomPainter using Canvas.drawVertices
    ├── page_shadow_painter.dart     # Fold-crease cast shadow CustomPainter
    ├── spine_painter.dart           # Center book spine crease painter
    └── page_stack_painter.dart      # Depth edges representing stacked spreads
```

## Mathematical Model

### 1. Grid Discretization
A rectangular page of width $W$ and height $H$ is subdivided into $N_x = 32$ horizontal columns and $N_y = 6$ vertical rows.
Each vertex $(i, j)$ has normalized UV coordinates:
$$u = \frac{i}{N_x}, \quad v = \frac{j}{N_y}$$
and un-deformed 3D coordinates:
$$P_0 = (u \cdot W, \; v \cdot H, \; 0)$$

### 2. Pointer-Driven Fold Crease
Given touch point $T = (T_x, T_y)$ and spine anchor $S = (0, T_y)$:
The fold crease bisects the vector from the page corner/edge to the touch position:
- Crease origin: $O_{\text{fold}}$
- Crease angle: $\theta_{\text{fold}} = \text{atan2}(T_y - S_y, T_x - S_x)$
- Distance of vertex $P$ from fold line: $d(P)$

### 3. Vertex Deformation in 3D
For vertices beyond the fold line ($d(P) > 0$):
- Curvature radius $R = \text{clamp}(R_0 \cdot \sin(\text{progress} \cdot \pi), R_{\min}, R_{\max})$
- If $d(P) < \pi R$, the vertex wraps around the cylindrical arc of radius $R$:
  $$x' = x_{\text{crease}} + R \cdot \sin\left(\frac{d}{R}\right) \cdot \cos(\theta_{\text{fold}})$$
  $$y' = y_{\text{crease}} + R \cdot \sin\left(\frac{d}{R}\right) \cdot \sin(\theta_{\text{fold}})$$
  $$z' = R \cdot \left(1 - \cos\left(\frac{d}{R}\right)\right)$$
- If $d(P) \ge \pi R$, the vertex continues flat in the reflected tangent plane.

### 4. Perspective Projection
Each deformed 3D vertex $P' = (x', y', z')$ is projected onto the 2D canvas with focal distance $f \approx 1200$:
$$x_{\text{canvas}} = \frac{x' \cdot f}{f + z'}, \quad y_{\text{canvas}} = \frac{y' \cdot f}{f + z'}$$

### 5. Single-Pass Draw Call
The projected points and texture coordinates are packed into a `dart:ui.Vertices` buffer with triangle indices:
```dart
final vertices = ui.Vertices(
  VertexMode.triangles,
  projectedPoints,
  textureCoordinates: uvCoordinates,
  indices: triangleIndices,
);
canvas.drawVertices(vertices, BlendMode.srcOver, paint);
```
