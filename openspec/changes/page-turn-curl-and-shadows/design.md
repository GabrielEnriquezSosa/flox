# Technical Design: Page Turn Curl and Dynamic Cast Shadows

## 1. Overview & Objectives

The goal of this design is to upgrade the page-turn experience in **Flox** (`TwoPageSpread`) from a rigid, flat-board single-plane 3D rotation (`rotateY`) into an organic, physically grounded book page-turn animation.

### Key Capabilities
1. **Dynamic Cast Shadow Engine**: Renders a realistic soft cast shadow over the static underlying page (`_staticPage`), with dynamic opacity ($\alpha(\tau) = \alpha_{\max} \cdot \sin(\pi \cdot |\tau|)$), dynamic spatial offset tracking the fold elevation, and dynamic blur radius simulating the turning leaf's height.
2. **Segmented Page Curl Renderer (`SegmentedPageCurl`)**: Implements multi-strip horizontal slice decomposition ($N = 24\text{--}32$ vertical strips) using hardware-accelerated 3D transforms (`Matrix4`) with sinusoidal bending curvature, dynamic $Z$-lift elevation, and sub-pixel seam prevention.
3. **Seamless Front/Back Texture Switching**: Automatically transitions individual strips to the back-face texture when their local rotation exceeds $\pi/2$, applying an un-mirroring counter-rotation (`rotateY(\pi)`) and reverse shading.
4. **Kinematic Gesture Tracking & Cubic Ease Snap**: High-responsiveness drag tracking with directional clamping, velocity flick detection ($|v| > 350\text{ px/s}$), and spring-free settling via `Curves.easeOutCubic` over $380\text{--}420\text{ ms}$.

---

## 2. Architectural Overview & Layer Hierarchy

In `TwoPageSpread`, the rendering viewport is structured as a stack of layered 2.5D surfaces centered around the book spine at $x = c_x$.

```
┌─────────────────────────────────────────────────────────────────────────────────┐
│ TwoPageSpread Viewport (width = W, height = H, spine = cx)                      │
│                                                                                 │
│   Layer 1: Margin Stack Depth (Left & Right spreads peeking out)                │
│   Layer 2: Underlying Static Pages (Revealed target pages)                      │
│   Layer 3: Dynamic Cast Shadow (Projected onto underlying revealed page)        │
│   Layer 4: Segmented Page Curl (24–32 vertical strips undergoing curl)          │
│   Layer 5: Spine Crease Overlay (Ambient occlusion shadow along book spine)     │
│   Layer 6: Interactive Gesture Handler (Pan & Tap listeners)                    │
└─────────────────────────────────────────────────────────────────────────────────┘
```

### Layer Stacking Order in `_layers(cx, ty, pw, ph)`

```mermaid
graph TD
    A[GestureDetector Layer] --> B[Spine Crease Shadow Layer]
    B --> C[SegmentedPageCurl Layer - 24 to 32 strips]
    C --> D[Dynamic Cast Shadow Layer]
    D --> E[Base Static Pages Layer]
    E --> F[Margin Stack Peeking Pages]
```

---

## 3. Dynamic Cast Shadow Engine

When a page folds across the spine, it elevates off the book plane and obstructs ambient light, casting a moving shadow onto the static page beneath it.

```
       Turning Leaf (Elevated)
         .-'""'-.
       .'        \
      /           \
     /             \
====/===============\====================== Base Static Page
    |← Cast Shadow →|
      (Peak Opacity)
```

### 3.1 Mathematical Shadow Model

Let $\tau \in [-1.0, 1.0]$ denote the normalized turn progress:
- $\tau = 0.0$: Book is at rest.
- $\tau \in (0.0, 1.0]$: Forward turn (right page folds leftward onto left spread).
- $\tau \in [-1.0, 0.0)$: Backward turn (left page folds rightward onto right spread).

#### 1. Shadow Opacity Profile
Shadow intensity reaches maximum darkness when the page is near vertical ($\tau \approx 0.5$ or angle $\approx \pi/2$) and fades to zero at flat rest states ($\tau = 0$ and $\tau = \pm 1$):
$$\alpha(\tau) = \alpha_{\max} \cdot \sin(\pi \cdot |\tau|)$$
where $\alpha_{\max} = 0.38$.

#### 2. Spatial Offset & Breadth
As the fold progresses, the cast shadow sweeps across the underlying static page. The shadow leading edge $x_{\text{shadow}}(\tau)$ advances proportionally to the fold displacement:
$$x_{\text{shadow}}(\tau) = c_x + \text{sign}(\tau) \cdot p_w \cdot \left(1 - \cos\left(\frac{\pi}{2} \cdot |\tau|\right)\right)$$
where $c_x$ is the spine $X$-coordinate and $p_w$ is the page width.

#### 3. Dynamic Blur & Elevation Dispersion
As the turning page lifts in the $Z$-axis ($Z_{\text{lift}} = Z_{\max} \cdot \sin(\pi |\tau|)$ with $Z_{\max} = 24.0$), the penumbra broadens:
$$\sigma_{\text{blur}}(\tau) = \sigma_{\text{base}} + \sigma_{\text{lift}} \cdot \sin(\pi \cdot |\tau|)$$
where $\sigma_{\text{base}} = 4.0\text{ px}$ and $\sigma_{\text{lift}} = 16.0\text{ px}$ (yielding $\sigma_{\text{blur}} \in [4.0, 20.0]\text{ px}$).

### 3.2 Dynamic Cast Shadow Implementation

The shadow is rendered as an independent `Positioned` overlay directly above the revealed static page (left or right depending on forward/backward turn):

```dart
Widget _castShadow(double cx, double ty, double pw, double ph) {
  if (_turnRatio == 0.0) return const SizedBox.shrink();

  final forward = _turnRatio > 0;
  final progress = _turnRatio.abs();
  final alpha = (0.38 * sin(pi * progress)).clamp(0.0, 0.38);
  if (alpha < 0.01) return const SizedBox.shrink();

  // Shadow targets the revealed page:
  // Forward turn: reveals right base page (idx + 2) underneath the curl
  // Backward turn: reveals left base page (idx - 2) underneath the curl
  final left = forward ? cx : cx - pw;
  final sweep = (progress * 1.2).clamp(0.0, 1.0);

  return Positioned(
    left: left,
    top: ty,
    child: IgnorePointer(
      child: Container(
        width: pw,
        height: ph,
        decoration: BoxDecoration(
          borderRadius: forward
              ? const BorderRadius.horizontal(right: Radius.circular(8))
              : const BorderRadius.horizontal(left: Radius.circular(8)),
          gradient: LinearGradient(
            begin: forward ? Alignment.centerLeft : Alignment.centerRight,
            end: forward ? Alignment.centerRight : Alignment.centerLeft,
            stops: [0.0, sweep * 0.4, sweep, 1.0],
            colors: [
              Colors.black.withValues(alpha: alpha * 0.9),
              Colors.black.withValues(alpha: alpha * 0.6),
              Colors.black.withValues(alpha: alpha * 0.15),
              Colors.transparent,
            ],
          ),
        ),
      ),
    ),
  );
}
```

---

## 4. Segmented Page Curl Renderer

### 4.1 Multi-Strip Horizontal Slice Decomposition

A turning paper leaf bends continuously rather than behaving as a stiff board. We decompose the turning page into $N = 24\text{--}32$ vertical strips (slices).

```
   Spine (x=0)                                        Outer Edge (x=W)
   ┌────┬────┬────┬────┬────┬────┬────┬────┬────┬────┬────┬────┐
   │ S0 │ S1 │ S2 │ S3 │ S4 │ S5 │ .. │ .. │    │    │    │SN-1│
   └────┴────┴────┴────┴────┴────┴────┴────┴────┴────┴────┴────┘
   |← Δw + ε →|
```

- Strip Count: $N = 28$ (optimal balance between 60/120 fps budget and geometric fidelity).
- Nominal Strip Width: $\Delta w = \frac{p_w}{N}$.
- Overlap Epsilon: $\epsilon = 0.5\text{ px}$ to eliminate sub-pixel rasterization cracks/seams between adjacent transformed strips.
- Effective Strip Width: $w_{\text{strip}} = \Delta w + \epsilon$.

### 4.2 Sinusoidal Curl Kinematics & 3D Matrix Transforms

For strip $i \in [0, N - 1]$, let normalized position along the page width be:
$$u_i = \frac{i + 0.5}{N} \in [0.0, 1.0]$$

#### 1. Sinusoidal Curl Angle $\theta_i$
The root of the page (near spine, $u \to 0$) turns faster than the trailing edge, or the outer edge curls inward with a progressive wave:
$$\theta_i(\tau) = \pi \cdot |\tau| \cdot \left[ (1 - \lambda) \cdot u_i + \lambda \cdot \sin\left(u_i \cdot \frac{\pi}{2}\right) \right]$$
where $\lambda = 0.45$ modulates the non-linear curvature stiffness.

#### 2. Out-of-Plane Lift $Z_i$
The paper arcs into the $Z$-dimension towards the viewer:
$$z_i(\tau) = Z_{\max} \cdot \sin(\pi \cdot |\tau|) \cdot \sin(u_i \cdot \pi)$$
with $Z_{\max} = 22.0\text{ dp}$.

#### 3. Horizontal Displacement & Wave Compression $\Delta x_i$
As strips rotate, their projected horizontal span contracts:
$$x_i(\tau) = \sum_{j=0}^{i-1} \left( \Delta w \cdot \cos(\theta_j(\tau)) \right)$$

#### 4. Matrix4 Construction per Strip
For forward turn ($\tau > 0$):
```dart
final matrix = Matrix4.identity()
  ..setEntry(3, 2, _perspective)
  ..translate(stripLeft, 0.0, zLift)
  ..rotateY(-stripAngle);
```

### 4.3 Front/Back Face Switching and Inversion Correction

When strip $i$'s rotation exceeds $\pi/2$, the reverse face of the paper becomes visible.

1. **Threshold Condition**: Strip is back-facing if $\theta_i(\tau) > \frac{\pi}{2}$.
2. **Back-face Content Mapping**:
   - For forward turn: Front face = `_rightIdx` (current right page); Back face = `_rightIdx + 1` (next left page).
   - For backward turn: Front face = `_leftIdx` (current left page); Back face = `_leftIdx - 1` (prev right page).
3. **Geometric Counter-Rotation**:
   To prevent back-face text/sketches from appearing horizontally mirrored:
   ```dart
   if (isBackFace) {
     stripContent = Transform(
       alignment: Alignment.center,
       transform: Matrix4.identity()..rotateY(pi),
       child: _cardSlice(backIdx, sliceIndex: N - 1 - i, totalSlices: N),
     );
   }
   ```
4. **Specular Highlight & Reverse Paper Shading**:
   Each back-face strip receives a subtle ambient reverse lighting gradient ($5\text{--}12\%$ lightness roll-off) representing paper thickness and underside ambient reflection.

---

## 5. Gesture Kinematics & Cubic Ease Snapping

### 5.1 Interactive Drag Dynamics

```mermaid
stateDiagram-v2
    [*] --> Idle: _turnRatio = 0.0
    Idle --> Dragging: onHorizontalDragStart
    Dragging --> Dragging: onHorizontalDragUpdate (delta.dx / (pw * 0.9))
    Dragging --> Snapping: onHorizontalDragEnd
    Snapping --> Idle: Animation Complete (update _spreadIndex)
```

1. **Drag Scaling**:
   $$\Delta \tau = -\frac{\Delta x}{p_w \cdot 0.90}$$
   Normalized to page width so dragging across one page width achieves a full 100% turn.
2. **Spread Boundaries**:
   - If $\text{\_spreadIndex} \ge \text{\_spreadCount} - 1$ and $\tau > 0$, clamp $\tau = 0$ (cannot flip past last page).
   - If $\text{\_spreadIndex} \le 0$ and $\tau < 0$, clamp $\tau = 0$ (cannot flip before first page).

### 5.2 Flick Detection & Cubic Ease Snap

In `_onPanEnd(DragEndDetails details)`:
1. Velocity Threshold: $v_x = \text{details.velocity.pixelsPerSecond.dx}$.
   - Forward flick: $v_x < -350\text{ px/s} \implies \text{target} = 1.0$ (if not at last spread).
   - Backward flick: $v_x > 350\text{ px/s} \implies \text{target} = -1.0$ (if not at first spread).
2. Position Threshold:
   - If $|\tau| > 0.22$, commit to $\text{target} = \text{sign}(\tau) \cdot 1.0$.
   - Otherwise, revert to $\text{target} = 0.0$.
3. Snap Animation:
   - Duration: $400\text{ ms}$.
   - Curve: `Curves.easeOutCubic` for natural deceleration without bouncy overshoot.
   - On completion: Update `_spreadIndex`, reset `_turnRatio = 0.0`, and fire `widget.onPageChanged(_spreadIndex)`.

---

## 6. Implementation Specification & Class Architecture

### 6.1 Component Hierarchy

- **`TwoPageSpread`** (`lib/features/viewer/presentation/widgets/two_page_spread.dart`):
  Coordinates layout sizing, gestures, animation controller, margin stacks, static base pages, dynamic cast shadow, and curl renderer.
- **`SegmentedPageCurl`** (internal or dedicated widget/painter):
  Renders the $N$-strip segmented curl deformation with front/back slicing and subpixel anti-aliasing.
- **`PageSliceClipper`**:
  `CustomClipper<Rect>` that slices exact vertical viewports $[i \cdot \Delta w, (i + 1) \cdot \Delta w]$ of a full page card with $0.5\text{ px}$ overlap.

### 6.2 Code Architecture: `TwoPageSpread`

```dart
class TwoPageSpread extends StatefulWidget {
  const TwoPageSpread({
    super.key,
    required this.sketches,
    required this.pageController,
    required this.onPageChanged,
    this.stripCount = 28,
  });

  final List<SketchEntity> sketches;
  final PageController pageController;
  final ValueChanged<int> onPageChanged;
  final int stripCount;

  @override
  State<TwoPageSpread> createState() => _TwoPageSpreadState();
}
```

### 6.3 Strip Slicing Mechanism

To render arbitrary child widgets (such as `Image.file`, placeholders, decorated containers) across $N$ strips without expensive manual image rasterization:

```dart
Widget _cardSlice(int idx, {required int sliceIndex, required int totalSlices, required double pw, required double ph}) {
  final sliceWidth = pw / totalSlices;
  final overlap = 0.5; // Eliminate raster gaps
  final sliceLeft = sliceIndex * sliceWidth;

  return SizedBox(
    width: sliceWidth + overlap,
    height: ph,
    child: ClipRect(
      clipper: _SliceClipper(
        rect: Rect.fromLTWH(sliceLeft, 0, sliceWidth + overlap, ph),
      ),
      child: Transform.translate(
        offset: Offset(-sliceLeft, 0),
        child: SizedBox(
          width: pw,
          height: ph,
          child: _card(idx, BorderRadius.circular(8)),
        ),
      ),
    ),
  );
}

class _SliceClipper extends CustomClipper<Rect> {
  const _SliceClipper({required this.rect});
  final Rect rect;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, rect.width, rect.height);

  @override
  bool shouldReclip(covariant _SliceClipper oldClipper) => rect != oldClipper.rect;
}
```

---

## 7. Performance & Frame Budget

| Metric | Target | Design Provision |
|---|---|---|
| Frame Rate | 60 fps / 120 fps ProMotion | $< 4.5\text{ ms}$ GPU/CPU raster budget per frame |
| Strip Count ($N$) | 28 strips | Hardware-accelerated Skia/Impeller `Transform` matrices |
| Memory Allocations | Zero GC churn during drag | Cache static `Matrix4` calculations & `RepaintBoundary` on base pages |
| Anti-Aliasing | Zero seam artifacts | $0.5\text{ px}$ sub-pixel strip overlap |

---

## 8. File Changes Breakdown

| File Path | Action | Description |
|---|---|---|
| `lib/features/viewer/presentation/widgets/two_page_spread.dart` | **Modified** | Integrate dynamic cast shadow layer (`_castShadow`), multi-strip segmented curl renderer with sinusoidal bending, front/back un-mirrored texture switching, and cubic ease snapping. |
| `lib/features/viewer/presentation/screens/notebook_viewer_screen.dart` | **Preserved** | Maintain seamless integration with `TwoPageSpread` constructor and `onPageChanged` handler. |
| `test/features/viewer/presentation/widgets/two_page_spread_test.dart` | **Created** | Comprehensive widget and unit tests verifying curl rendering, drag gestures, snap animation, shadow opacity bounds, and boundary spread index protection. |

---

## 9. Comprehensive Test Plan

### 9.1 Unit & Mathematical Model Tests
- **Cast Shadow Math**: Verify $\alpha(\tau) = 0.0$ at $\tau \in \{0.0, 1.0, -1.0\}$ and $\alpha(0.5) = 0.38$.
- **Sinusoidal Curl Curve**: Verify strip rotation angles monotonically increase along $u_i \in [0, 1]$ and strictly bounded within $[0, \pi]$.
- **Z-Lift Elevation**: Verify $z_i(0.0) = 0.0$, $z_i(0.5) = Z_{\max} \cdot \sin(u_i \pi)$, and $z_i(1.0) = 0.0$.

### 9.2 Widget & Interaction Tests
1. **Empty State**: Verify empty placeholder message rendered when `sketches` list is empty.
2. **Spread Layout**: Verify 2-page spread displays left page `[0]` and right page `[1]` at rest.
3. **Forward Drag Interaction**:
   - Drag leftward by $100\text{ px}$.
   - Verify `_turnRatio > 0`.
   - Verify presence of segmented strips and dynamic cast shadow widget in the element tree.
4. **Backward Drag Interaction**:
   - At spread index $> 0$, drag rightward.
   - Verify `_turnRatio < 0` and backward cast shadow positioning.
5. **Velocity Flick Snap**:
   - Perform fling gesture ($v_x < -400\text{ px/s}$).
   - Pump animation frames (`tester.pumpAndSettle()`).
   - Verify `_spreadIndex` increments and `onPageChanged` is called.
6. **Boundary Protection**:
   - At `spreadIndex == 0`, attempt backward drag; verify `_turnRatio` remains clamped to 0.
   - At `spreadIndex == spreadCount - 1`, attempt forward drag; verify `_turnRatio` remains clamped to 0.

---

## 10. Rollback & Contingency Plan

If performance profiling on low-end test devices indicates CPU/GPU throttling during multi-strip clipping:
1. Strip count can be lowered dynamically via `stripCount: 16` parameter without altering component contracts.
2. If catastrophic regression occurs, `two_page_spread.dart` can be rolled back to single-card `_foldingPage` implementation while retaining dynamic cast shadow enhancements.
