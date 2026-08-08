# Proposal: Page Turn Curl and Shadows

## Intent
Transform the existing rigid single-plane 3D rotation page turn in `TwoPageSpread` into a realistic, tactile book page turn featuring segmented horizontal mesh curvature (vertical strip slicing with sinusoidal curl bending) and dynamic cast shadows cast across the underlying revealed page during fold transitions.

## Scope

### In Scope
1. **Dynamic Cast Shadow**: Realistic soft cast shadow rendered on top of the underlying static page, dynamically scaling intensity, position, and blur based on turn ratio ($\tau$) and fold elevation.
2. **Segmented Page Curl Rendering**: Vertical strip decomposition ($N \approx 10\text{–}16$ horizontal slices/strips) using `CustomPainter` or composite `Transform`/`Matrix4` strip transforms applying sinusoidal cylindrical bending and back-face rendering.
3. **Smooth Gesture & Cubic Ease Snap**: High-fidelity drag gesture tracking (`_onPanUpdate`, `_onPanEnd`) integrated with `AnimationController` utilizing `Curves.easeOutCubic` snapping and velocity thresholds.

### Out of Scope
1. **Canvas Element Editor / Stickers / Drawing Tools**: Interactive drawing or sketch canvas annotation (deferred to separate editing milestones).
2. **Custom GLSL Fragment Shaders**: Custom GPU fragment shader uniforms (`.frag` execution deferred to milestone 10).
3. **SQLite / Drift Schema Migrations**: No database changes or table alterations required.

## Architectural & User Decisions
- **Strip-based Deformation Architecture**: Use segmented strip decomposition in Flutter rendering pipeline (`CustomPainter` / sliced sub-clips with per-strip 3D transformations) instead of monolithic single-card rigid transforms, achieving natural cylindrical roll-up without external C++ or custom native shader dependencies.
- **Lighting & Cast Shadow Model**: Cast shadow is rendered as an independent gradient overlay on top of the revealed underneath page (e.g. `_staticPage`), with opacity $\alpha = f(\text{turnRatio})$ peaking mid-turn ($\tau \approx 0.5$) and tapering off as the page flattens, simulating ambient occlusion and light obstruction from the turning leaf.
- **Back-face Content Fidelity**: During the second half of the fold ($\tau > 0.5$ or fold angle $> \pi/2$), back-face content is flipped and rendered with mirrored strip progression and subtle paper translucency / reverse shading.

## Capabilities

### Modified Capabilities
- `viewer`: Upgrades `TwoPageSpread` in `lib/features/viewer/presentation/widgets/two_page_spread.dart` to support segmented horizontal strip curvature and dynamic cast shadow lighting over base pages, preserving page controller and gesture interfaces.

## Approach

1. **Strip Geometry & Sinusoidal Curvature Decomposition**:
   - Decompose turning page into $N$ vertical strips across the width $W$.
   - Calculate per-strip rotation $\theta_i$, horizontal displacement $\Delta x_i$, and depth translation $z_i$ according to a sinusoidal curl envelope:
     $$\theta_i = \theta_{\text{fold}} \cdot \sin\left(\frac{i}{N} \cdot \frac{\pi}{2}\right)$$
   - Render front-face and back-face content onto strips using `Canvas` draw operations or sliced `Matrix4` composite layers with anti-aliasing.
2. **Dynamic Cast Shadow Integration**:
   - Calculate shadow offset and breadth as a function of the turning page's angle and lift.
   - Project a soft gradient (`LinearGradient` with `BoxDecoration` or custom radial/linear shader paint) on the revealed base page (`_staticPage`), trailing the fold line.
3. **Gesture Physics & Animation Refinements**:
   - Ensure responsive tracking in `_onPanUpdate` with normalized delta calculation.
   - Refine `_onPanEnd` velocity flick detection ($|v| > 350\text{ px/s}$) and target snap animation using `CurvedAnimation` with `Curves.easeOutCubic` over $380\text{–}420\text{ ms}$.
4. **Widget Testing & Verification**:
   - Add unit/widget tests covering `TwoPageSpread` drag interactions, turn ratio bounds $[-1.0, 1.0]$, and page index boundary conditions.

## Affected Areas

| Area | Impact | Description |
|------|--------|-------------|
| `lib/features/viewer/presentation/widgets/two_page_spread.dart` | Modified | Replace rigid rotateY `_foldingPage` with segmented strip curl painter/matrix stack and add cast shadow layer to `_layers` / `_staticPage`. |
| `lib/features/viewer/presentation/screens/notebook_viewer_screen.dart` | Minor / Unchanged | Maintain compatibility with `TwoPageSpread` constructor parameters (`sketches`, `pageController`, `onPageChanged`). |
| `test/features/viewer/presentation/widgets/two_page_spread_test.dart` | New | Widget tests for page turn gestures, snap controller animations, and curl rendering states. |

## Risks

| Risk | Likelihood | Mitigation |
|------|------------|-------------|
| Frame drops / performance degradation on low-end devices during strip rendering | Low | Limit strip count ($N = 10\text{–}12$), cache sub-renderings, and leverage hardware-accelerated Skia/Impeller `Transform` matrices. |
| Visible seam artifacts between vertical strips | Low | Use slight overlap ($0.5\text{ px}$) between adjacent strips or single-pass `CustomPainter` drawing with sub-rect clipping. |
| Back-face mirroring text/image inversion issues | Low | Apply explicit horizontal flip (`Matrix4.identity()..rotateY(pi)`) on back-face strip contents to ensure correct reading orientation. |

## Rollback Plan
If rendering artifacts or performance regressions occur, revert the commit modifying `two_page_spread.dart` to restore the previous single-card rigid 3D fold mechanism.

## Dependencies
- Flutter Framework (`flutter/material.dart`, `dart:math`, `dart:ui`)
- Existing `SketchEntity` domain model in `lib/features/sketches/domain/entities/sketch_entity.dart`

## Success Criteria
- [ ] Turn animation exhibits smooth, continuous curl with sinusoidal curvature across vertical strips rather than a stiff flat board rotation.
- [ ] Dynamic cast shadow visibly tracks and darkens the base page under the turning leaf, peaking at mid-fold and dissipating at completion.
- [ ] Drag gestures and snap animations remain responsive at 60/120 fps with `Curves.easeOutCubic` settling.
- [ ] `flutter analyze` passes with 0 issues and all viewer widget tests pass successfully.
