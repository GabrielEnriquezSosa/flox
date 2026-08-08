# Tasks: Paper-Style Textured Mesh Page Turn

## Phase 1: Mesh & Perspective Projection Architecture
- [x] 1.1 Create `PageVertex` model with 3D coordinates $(x, y, z)$ and UV coordinates $(u, v)$ in `lib/features/viewer/presentation/book/mesh/page_vertex.dart`.
- [x] 1.2 Create `PageMesh` container holding vertex points, texture coordinates, and triangle index buffers in `lib/features/viewer/presentation/book/mesh/page_mesh.dart`.
- [x] 1.3 Create `PageMeshBuilder` to generate $32 \times 6$ subdivision grid with consistent index winding in `lib/features/viewer/presentation/book/mesh/page_mesh_builder.dart`.
- [x] 1.4 Create `PerspectiveProjector` projecting 3D deformed points $(x, y, z)$ to 2D canvas coordinates in `lib/features/viewer/presentation/book/mesh/perspective_projector.dart`.

## Phase 2: Pointer-Driven Fold Physics
- [x] 2.1 Create `PageTurnState` holding pointer $(x, y)$, fold line, curl radius, and turn progress in `lib/features/viewer/presentation/book/controller/page_turn_state.dart`.
- [x] 2.2 Create `PageTurnPhysics` computing fold line distance, cylinder/cone arc deformation in 3D, and vertex normals in `lib/features/viewer/presentation/book/physics/page_turn_physics.dart`.

## Phase 3: Hardware-Accelerated Rendering & Shading
- [x] 3.1 Create `PageMeshPainter` using `Canvas.drawVertices()` with `dart:ui.Vertices` for front and back textured mesh passes in `lib/features/viewer/presentation/book/rendering/page_mesh_painter.dart`.
- [x] 3.2 Create `PageShadowPainter` projecting fold-crease cast shadow based on actual fold coordinates in `lib/features/viewer/presentation/book/rendering/page_shadow_painter.dart`.
- [x] 3.3 Create `SpinePainter` and `PageStackPainter` for spine occlusion and depth in `lib/features/viewer/presentation/book/rendering/`.

## Phase 4: Isolated Experiment & Verification
- [x] 4.1 Implement `lib/paper_book_experiment.dart` as an isolated sandbox utilizing `Canvas.drawVertices` with 2D pointer drag.
- [x] 4.2 Add unit tests for mesh generation, index winding, 3D deformation, and perspective projection.
- [x] 4.3 Verify `flutter analyze` and `flutter test` pass with 0 errors.
