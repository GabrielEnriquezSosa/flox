# Implementation Tasks: Page Turn Curl and Dynamic Shadows

## Phase 1: Dynamic Cast Shadow & Geometry Foundation
- [x] 1.1 **Page Turn Geometry & Sinusoidal Math Model**:
  - Implement mathematical models for segmented strip rotation $\theta_i(\tau) = \theta_{\text{fold}} \cdot [(1 - \lambda) u_i + \lambda \sin(u_i \cdot \frac{\pi}{2})]$ with $\lambda = 0.45$.
  - Implement out-of-plane $Z$-lift elevation profile $z_i(\tau) = Z_{\max} \cdot \sin(\pi |\tau|) \cdot \sin(u_i \pi)$ ($Z_{\max} = 22.0\text{ dp}$).
  - Implement projected horizontal displacement $\Delta x_i(\tau) = \sum \Delta w \cos(\theta_j(\tau))$ across $N$ vertical strips.
  - Create helper / geometry module `lib/features/viewer/presentation/widgets/page_turn_geometry.dart`.
- [x] 1.2 **Dynamic Cast Shadow Rendering on Static Base Pages**:
  - Implement shadow opacity envelope $\alpha(\tau) = \alpha_{\max} \cdot \sin(\pi \cdot |\tau|)$ with $\alpha_{\max} = 0.38$, peaking at mid-fold ($\tau = \pm 0.5$) and decaying to $0.0$ at rest ($\tau = 0.0, \pm 1.0$).
  - Implement dynamic sweep position $x_{\text{shadow}}(\tau) = c_x \pm p_w (1 - \cos(\frac{\pi}{2} |\tau|))$ and multi-stop gradient trailing the fold crease (`[0.0, sweep * 0.4, sweep, 1.0]`).
  - Implement dynamic blur / elevation dispersion $\sigma_{\text{blur}}(\tau) = \sigma_{\text{base}} + \sigma_{\text{lift}} \sin(\pi |\tau|)$ ($\sigma \in [4.0, 20.0]\text{ px}$).
  - Implement forward (left-to-right gradient on right base page) and backward (right-to-left gradient on left base page) directional lighting projection.
  - Create `lib/features/viewer/presentation/widgets/cast_shadow_painter.dart` or integrate dedicated shadow layer above static base pages in `TwoPageSpread`.

## Phase 2: Segmented Page Curl Renderer (Multi-Strip Geometry & Back-Face Un-mirroring)
- [x] 2.1 **Multi-Strip Slice Decomposition ($N = 28$ Slices)**:
  - Decompose turning page into $N = 28$ vertical strip slices of nominal width $\Delta w = p_w / N$.
  - Apply sub-pixel overlap $\epsilon = 0.5\text{ px}$ ($w_{\text{strip}} = \Delta w + \epsilon$) to prevent raster seam cracking and background bleed-through.
  - Implement custom strip clipper `_SliceClipper` (`CustomClipper<Rect>`) and translated sub-rect viewports for arbitrary child cards (`_cardSlice`).
- [x] 2.2 **Per-Strip 3D Transformation Matrix Stack**:
  - Construct per-strip `Matrix4` with perspective `setEntry(3, 2, 0.0015)`, dynamic $Z$-lift elevation $z_i$, horizontal displacement $x_i$, and Y-axis rotation $\theta_i$.
  - Assemble segmented strip compositing layer in `TwoPageSpread` replacing the monolithic single-card `_foldingPage`.
- [x] 2.3 **Seamless Front/Back Face Transition & Counter-Rotation**:
  - Implement edge-on face swap threshold at fold angle $\theta_{\text{fold}} > \pi/2$ ($\tau > 0.5$).
  - Map front-face content to current spread page ($2N+1$ forward, $2N$ backward) and back-face content to incoming page ($2N+2$ forward, $2N-1$ backward).
  - Apply horizontal un-mirroring counter-rotation (`Matrix4.identity()..rotateY(pi)`) on back-face content to preserve correct text/sketch orientation.
  - Apply mirrored corner border radius ($8.0\text{ px}$ on outer margin edge, $0.0\text{ px}$ along spine pivot) and subtle ambient reverse paper shading ($5\%\text{–}10\%$ lightness roll-off).

## Phase 3: Gesture Response & Cubic Ease Snap Integration
- [x] 3.1 **Interactive 1:1 Horizontal Drag Tracking**:
  - Track touch drag gestures via `onHorizontalDragStart`, `onHorizontalDragUpdate`, and `onHorizontalDragEnd`.
  - Calculate normalized turn ratio displacement $\Delta \tau = -\Delta x / (p_w \cdot 0.90)$ (or $W \cdot 0.45$), clamping $\tau \in [-1.0, 1.0]$.
  - Enforce spread boundary invariants: clamp $\tau = 0.0$ on first spread ($\text{spreadIndex} = 0$) for backward drags, and on last spread ($\text{spreadIndex} \ge \text{spreadCount} - 1$) for forward drags.
- [x] 3.2 **Kinematic Flick Detection & Target Determination**:
  - Evaluate release velocity $v_x$ from `DragEndDetails`:
    * Forward turn: $(\tau > 0.20 \text{ or } v_x < -350\text{ px/s}) \land \text{spreadIndex} < \text{spreadCount} - 1 \implies \text{target} = 1.0$.
    * Backward turn: $(\tau < -0.20 \text{ or } v_x > 350\text{ px/s}) \land \text{spreadIndex} > 0 \implies \text{target} = -1.0$.
    * Otherwise: snap back to rest $\implies \text{target} = 0.0$.
- [x] 3.3 **Cubic Ease Snap Controller & State Management**:
  - Drive settling animation via `AnimationController` ($380\text{–}420\text{ ms}$) with `Curves.easeOutCubic`.
  - On animation completion: update `_spreadIndex`, reset `_turnRatio = 0.0`, and trigger `widget.onPageChanged(_spreadIndex)`.
  - Maintain backward compatibility with `TwoPageSpread` API (`sketches`, `pageController`, `onPageChanged`).

## Phase 4: Widget Tests & Verification
- [x] 4.1 **Page Turn Geometry & Shadow Math Unit Tests**:
  - Verify shadow opacity reaches $0.0$ at rest ($\tau \in \{0.0, 1.0, -1.0\}$) and peaks at $\alpha_{\max} = 0.38$ at $\tau = 0.5$.
  - Verify strip rotation angles $\theta_i$ increase monotonically along $u_i \in [0, 1]$ and stay within $[0, \pi]$.
  - Verify $Z$-lift elevation bounds $z_i(0) = 0$, $z_i(0.5) \le 22.0\text{ dp}$, and $z_i(1) = 0$.
- [x] 4.2 **Spread Layout & Render Tree Widget Tests**:
  - Create `test/features/viewer/presentation/widgets/two_page_spread_test.dart`.
  - Test empty state placeholder when `sketches` list is empty.
  - Test initial resting two-page layout (left page `[0]`, right page `[1]`, spine shadow).
- [x] 4.3 **Interactive Drag & Shadow Opacity Widget Tests**:
  - Test forward drag gesture: simulate touch drag leftward by $100\text{ px}$, verify `_turnRatio > 0`, multi-strip stack rendering, and dynamic cast shadow presence.
  - Test backward drag gesture: at spread index $> 0$, simulate touch drag rightward, verify `_turnRatio < 0` and backward cast shadow projection.
- [x] 4.4 **Back-Face Flip & Snap Animation Widget Tests**:
  - Test transition past 90 degrees ($\tau = 0.6$): verify back-face content is displayed with un-mirroring transform and correct corner radii.
  - Test velocity flick gesture ($v_x < -400\text{ px/s}$): pump animation frames, verify `Curves.easeOutCubic` snap completion, `_spreadIndex` increment, and `onPageChanged` callback invocation.
  - Test shallow drag snap back: drag to $\tau = 0.15$ with low velocity, verify snap back to $\tau = 0.0$ and unchanged `_spreadIndex`.
  - Test boundary constraints: verify swipe right on spread 0 and swipe left on final spread remain clamped at $\tau = 0.0$.
- [x] 4.5 **Static Analysis & Test Suite Execution**:
  - Run `flutter test` across all unit and widget tests.
  - Run `flutter analyze` to ensure zero warnings, errors, or lints.

---

## Review Workload Forecast

| Metric | Estimate | Notes |
|---|---|---|
| **Estimated Lines of Code (LOC)** | ~380–480 lines | `two_page_spread.dart` refactoring (~220 lines), geometry/shadow helper (~80 lines), widget tests (~180 lines). |
| **400-Line Budget Risk** | Moderate | Focused changes in `viewer` presentation widgets and a new comprehensive widget test file. |
| **Chained PRs Recommended** | No (Single concise PR) | Self-contained within `lib/features/viewer/` and `test/features/viewer/`. |
| **Breaking API Changes** | None | Preserves all existing `TwoPageSpread` constructor parameters (`sketches`, `pageController`, `onPageChanged`). |

---

## Work Units Breakdown

| Work Unit | Target Files | Key Deliverables | Dependencies |
|---|---|---|---|
| **WU-1: Cast Shadow & Geometry Math** | `lib/features/viewer/presentation/widgets/page_turn_geometry.dart`, `lib/features/viewer/presentation/widgets/cast_shadow_painter.dart` | Sinusoidal curl angle profile, $Z$-lift elevation model, dynamic cast shadow opacity and trailing multi-stop gradient overlay. | None |
| **WU-2: Segmented Strip Renderer** | `lib/features/viewer/presentation/widgets/two_page_spread.dart` | $N=28$ vertical strip decomposition, `_SliceClipper` with $0.5\text{ px}$ sub-pixel overlap, per-strip `Matrix4` 3D transforms, back-face un-mirroring counter-rotation (`rotateY(pi)`), and dynamic cast shadow layer integration. | WU-1 |
| **WU-3: Gesture Kinematics & Snap** | `lib/features/viewer/presentation/widgets/two_page_spread.dart` | Drag gesture scaling $\Delta \tau$, spread boundary clamping, velocity flick detection ($|v_x| > 350\text{ px/s}$), and `Curves.easeOutCubic` snap animation over $400\text{ ms}$. | WU-2 |
| **WU-4: Widget Test Suite & Verification** | `test/features/viewer/presentation/widgets/two_page_spread_test.dart` | Math unit tests, interactive drag tests, cast shadow validation, back-face un-mirroring verification, snap transition verification, boundary clamp protection, and `flutter test` execution. | WU-1, WU-2, WU-3 |
