# Implementation Tasks: Flox

## Phase 1: Core & Database (Drift)
- [x] 1.1 Setup Drift and `path_provider` dependencies.
- [x] 1.2 Create `NotebookEntity` and `SketchEntity` data classes.
- [x] 1.3 Create Drift Database schema with foreign keys (cascade delete).
- [x] 1.4 Implement Local Data Sources for SQLite and file storage.

## Phase 2: Domain & State Management (Riverpod)
- [x] 2.1 Implement `NotebookRepository` and `SketchRepository` interfaces.
- [x] 2.2 Create UseCases (GetAllNotebooks, AddSketch, DeleteNotebook, Reorder).
- [x] 2.3 Implement Riverpod `AsyncNotifier` providers for Notebooks and Sketches.
- [x] 2.4 Add `flutter_image_compress` logic for image import.

## Phase 3: Home Screen UI
- [x] 3.1 Setup base theme (Cream background, Olive green buttons).
- [x] 3.2 Create the top Action Bar (circular floating buttons).
- [x] 3.3 Implement the horizontal `PageView.builder` with `viewportFraction` for Notebooks.
- [x] 3.4 Implement the bottom pill-shaped Action Bar (More, Share, Delete, Add).

## Phase 4: Viewer Screen UI (Interactive)
- [x] 4.1 Create the Viewer scaffold with paper texture background.
- [x] 4.2 Implement the Two-Page spread layout for landscape/wide view.
- [x] 4.3 Add the stacked pages visual effect on the edges.
- [x] 4.4 Implement Gestures (Pinch to zoom out, Tap to toggle menus).
- [x] 4.5 Build the hidden Edit Modal for Drag & Drop reordering.

## Phase 5: UI Fixes — Mockup Alignment (fix/viewer-ui)
- [x] 5.1 Redesign viewer layout to match screen 2.png (top bar, olive green floating bottom bar).
- [x] 5.2 Implement correct page turn animation (switched from turn_page_transition to page_curl_effect).
- [x] 5.3 Add notebook delete confirmation dialog with cascade logic.
- [x] 5.4 Resolve infinite height layout error in app bar column.
- [x] 5.5 Add image picker (gallery + camera) buttons to viewer.
- [x] 5.6 Implement realistic PageCurlEffect via page_curl_effect package.

## PENDING (Post-PR #8 Merge)
- [ ] Merge PR #8 `fix/viewer-ui` → `feat/image-picker`
- [ ] Merge chain: feat/image-picker → feature/flox-core → main
- [ ] Clean up dead dependencies (page_flip_builder, turn_page_transition)
- [ ] Verify page curl animation works correctly on emulator/physical device
- [ ] Run full test suite and verify drift DAO tests pass

## Review Workload Forecast
- **Estimated Lines of Code (LOC):** ~950 lines.
- **400-line budget risk:** High.
- **Chained PRs recommended:** Yes.
- **Decision needed before apply:** Yes.
