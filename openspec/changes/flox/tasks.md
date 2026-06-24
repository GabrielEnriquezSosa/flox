# Implementation Tasks: Flox

## Phase 1: Core & Database (Drift)
- [ ] 1.1 Setup Drift and `path_provider` dependencies.
- [ ] 1.2 Create `NotebookEntity` and `SketchEntity` data classes.
- [ ] 1.3 Create Drift Database schema with foreign keys (cascade delete).
- [ ] 1.4 Implement Local Data Sources for SQLite and file storage.

## Phase 2: Domain & State Management (Riverpod)
- [ ] 2.1 Implement `NotebookRepository` and `SketchRepository` interfaces.
- [ ] 2.2 Create UseCases (GetAllNotebooks, AddSketch, DeleteNotebook, Reorder).
- [ ] 2.3 Implement Riverpod `AsyncNotifier` providers for Notebooks and Sketches.
- [ ] 2.4 Add `flutter_image_compress` logic for image import.

## Phase 3: Home Screen UI
- [ ] 3.1 Setup base theme (Cream background, Olive green buttons).
- [ ] 3.2 Create the top Action Bar (circular floating buttons).
- [ ] 3.3 Implement the horizontal `PageView.builder` with `viewportFraction` for Notebooks.
- [ ] 3.4 Implement the bottom pill-shaped Action Bar (More, Share, Delete, Add).

## Phase 4: Viewer Screen UI (Interactive)
- [ ] 4.1 Create the Viewer scaffold with paper texture background.
- [ ] 4.2 Implement the Two-Page spread layout for landscape/wide view.
- [ ] 4.3 Add the stacked pages visual effect on the edges.
- [ ] 4.4 Implement Gestures (Pinch to zoom out, Tap to toggle menus).
- [ ] 4.5 Build the hidden Edit Modal for Drag & Drop reordering.

## Review Workload Forecast
- **Estimated Lines of Code (LOC):** ~950 lines.
- **400-line budget risk:** High.
- **Chained PRs recommended:** Yes.
- **Decision needed before apply:** Yes.
