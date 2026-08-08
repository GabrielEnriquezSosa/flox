# Proposal: Paper-Style Textured Mesh Page Turn & Fold Physics

## Intent
Transform the page turn mechanism in Flox into a high-fidelity Paper-style (WeTransfer) book renderer. Rather than a rigid `Transform(rotateY)` card or segmented Flutter widget strips, the page is rendered as a **subdivided 3D triangular mesh** ($32 \times 6$ vertices) deformed by **pointer-driven fold physics** ($x, y$ touch point, fold line geometry, curl radius, and depth displacement) and drawn in a single draw call via `dart:ui.Vertices` and `Canvas.drawVertices`.

## Scope

### In Scope
1. **Textured 3D Page Mesh**: Grid of $N_x \times N_y$ ($32 \times 6$) vertices with normalized UV texture coordinates and indexed triangle strips.
2. **2D Pointer-Driven Fold Physics**: Drag gestures capture `localPosition` ($x, y$) to determine dynamic fold angle, fold origin, and distance-to-crease deformation.
3. **3D Vertex Deformation & Perspective Projection**: Real cylindrical/conical curl displacement ($x, y, z$) projected onto the 2D canvas via a perspective camera model.
4. **Hardware-Accelerated `Canvas.drawVertices`**: Single-pass GPU rendering using `dart:ui.Vertices` with separate front and back textures and non-mirrored back-face UV mapping.
5. **Geometry-Aligned Cast Shadows & Spine Occlusion**: Dynamic shadow whose gradient position and breadth follow the exact physical crease line across the revealed page.
6. **Isolated Prototype Sandbox**: `lib/paper_book_experiment.dart` retained as the dedicated testbed for visual validation against reference footage before final integration.

### Out of Scope
1. **Canvas Element Editor / Annotations**: Multi-layer drawing tools on top of page textures.
2. **GLSL / Custom Fragment Shaders**: Shaders (`.frag`) deferred; mesh deformation is executed on CPU vertex buffers and drawn via GPU canvas vertex pipelines.
3. **Database / Drift Schema Changes**: Zero modifications to database or storage schemas.

## Architecture

```text
Touch Gesture (x, y)
        │
        ▼
PageTurnPhysics (Fold Line, Curl Radius, Crease Normal)
        │
        ▼
PageMesh (32 × 6 Grid in 3D: x, y, z + u, v)
        │
        ▼
PerspectiveProjector (3D -> 2D Canvas Projections)
        │
        ▼
dart:ui.Vertices (Triangles + Texture Coordinates)
        │
        ▼
Canvas.drawVertices() [Single Hardware Draw Call]
```

## Success Criteria
- [ ] Drag tracking uses both $x$ and $y$ pointer coordinates, yielding natural tilted fold lines when dragged from top or bottom corners.
- [ ] Page surface deforms as a true flexible mesh in 3D without rigid planar `rotateY` card behavior.
- [ ] Front and back faces map separate textures with correct non-mirrored orientation.
- [ ] `flutter analyze` passes with 0 issues and all test suites pass.
