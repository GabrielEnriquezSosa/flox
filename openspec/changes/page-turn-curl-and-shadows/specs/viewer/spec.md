# Viewer Specification: Page Turn Curl and Dynamic Shadows

## MODIFIED Requirements

### Requirement: Dynamic Cast Shadow on Underlying Page

The `TwoPageSpread` widget MUST render a dynamic, moving gradient cast shadow across the underlying static page (`_staticPage`) during page fold transitions. The shadow's intensity, breadth, and horizontal position MUST scale continuously as a function of the turn progress $\tau \in [-1.0, 1.0]$ and fold angle $\theta_{\text{fold}} = |\tau| \cdot \pi$.

The cast shadow opacity $\alpha(\tau)$ MUST follow a non-linear elevation envelope peaking at mid-turn ($\tau \approx \pm 0.5$, $\theta_{\text{fold}} \approx \pi / 2$) with peak opacity $\alpha_{\max} \in [0.18, 0.28]$, and tapering smoothly to $0.0$ as the turning leaf flattens against resting endpoints ($\tau = 0.0$ and $|\tau| = 1.0$). The shadow's horizontal displacement and linear gradient spread MUST trail the leading fold edge, casting directional ambient occlusion onto the revealed base page.

#### Scenario: Cast shadow reaches peak intensity and width at mid-fold
- GIVEN a two-page spread resting at $\tau = 0.0$ with an underlying static right page
- WHEN the user drags the right page forward to turn ratio $\tau = 0.5$ ($\theta_{\text{fold}} = \pi / 2$)
- THEN the underlying base page MUST display a dynamic cast shadow overlay with peak opacity $\alpha \approx 0.22\text{–}0.25$ and extended blur width trailing the vertical fold crease

#### Scenario: Cast shadow dissipates completely when page settles at resting endpoints
- GIVEN an active page turn in progress with a visible cast shadow on the base page
- WHEN the snap animation completes reaching either $\tau = 0.0$ (rest/cancelled) or $|\tau| = 1.0$ (turn completed)
- THEN the cast shadow opacity MUST reduce to $0.0$ and render no residual darkening on the underlying page

#### Scenario: Backward page turn projects mirrored directional cast shadow
- GIVEN a two-page spread at spread index $S > 0$ with turn ratio transitioning backward ($\tau < 0$)
- WHEN the user folds the left page towards the right ($\tau \in [-0.5, 0.0)$)
- THEN the dynamic cast shadow MUST project onto the underlying left base page with inverted horizontal gradient alignment (anchored right-to-left trailing the left fold)

---

### Requirement: Segmented Page Curl Geometry and Sinusoidal Curvature

The turning leaf in `TwoPageSpread` MUST be decomposed into $N$ discrete vertical strips ($N \in [10, 16]$) across the page width $W$, where each strip has width $w_s = W / N$. Each vertical strip $i \in [0, N - 1]$ MUST compute its own transformation matrix applying progressive sinusoidal bending along the horizontal axis according to:

$$\theta_i = \theta_{\text{fold}} \cdot \sin\left(\frac{i}{N} \cdot \frac{\pi}{2}\right)$$

where $\theta_{\text{fold}} = |\tau| \cdot \pi$.

The strip compositor MUST displace strips along the X and Z axes to simulate a natural 3D cylindrical roll-up curve. To prevent visual seam tearing and gaps between adjacent strips during dynamic rotation, the rendering pipeline MUST apply sub-pixel strip overlaps ($\approx 0.5\text{ px}$) or unified anti-aliased clipping boundaries across the strip mesh.

#### Scenario: Vertical strips bend with progressively increasing curvature along fold trajectory
- GIVEN a turning page with $N = 12$ vertical strips undergoing a forward fold at $\tau = 0.4$
- WHEN the strip transformation matrices are evaluated
- THEN strip $i = 0$ (near the spine) MUST exhibit minimal rotation ($\theta_0 \approx 0$), while outer strips ($i \to N-1$) MUST exhibit monotonically increasing rotational displacement matching the sinusoidal curl envelope

#### Scenario: Strip rendering prevents visual seam artifacts during high bend angles
- GIVEN a page curl transition at peak curvature ($\tau \approx 0.5$) rendered on a high-DPI display
- WHEN the $N$ vertical strips are composited on the canvas
- THEN adjacent strips MUST align continuously without visible background bleed-through, white seam lines, or sub-pixel cracking

#### Scenario: Real-time rendering maintains 60/120 fps performance budget
- GIVEN continuous user touch dragging across the two-page spread
- WHEN all $N$ strips and dynamic cast shadow layers are redrawn on every frame
- THEN frame rasterization MUST execute using hardware-accelerated Skia/Impeller matrix transforms without frame drops or memory allocations in the paint loop

---

### Requirement: Front/Back Face Transition and Reverse Content Un-mirroring

When the page fold angle crosses the edge-on threshold of $\theta_{\text{fold}} = \pi / 2$ ($\tau = 0.5$), the renderer MUST seamlessly swap the displayed visual content from the front-facing page to the back-facing page.

The back face MUST apply an un-mirroring transformation (`Matrix4.identity()..rotateY(\pi)`) to ensure that images, text, and sketch entities on the back page are oriented correctly without horizontal inversion. The outer corner border radius ($\text{Radius} = 8.0\text{ px}$) MUST map correctly:
- Front face: rounded on the outer edge, square along the spine edge.
- Back face: rounded on the arriving outer margin edge, square along the spine pivot.

The back-face strip stack MUST also receive subtle reverse paper shading and translucency attenuation ($\alpha_{\text{back}} \approx 0.05\text{–}0.10$) to simulate real paper weight and depth.

#### Scenario: Seamless face swap occurs at 90 degrees fold angle without visual flicker
- GIVEN a forward page fold progressing from $\tau = 0.49$ to $\tau = 0.51$
- WHEN fold angle $\theta_{\text{fold}}$ crosses $\pi / 2$
- THEN the render tree MUST switch active content from front page ($2N + 1$) to back page ($2N + 2$) instantaneously without clipping artifacts, z-fighting, or layout re-measurement jitter

#### Scenario: Back face sketch content renders with correct non-inverted orientation
- GIVEN a turning leaf rotated past $\theta_{\text{fold}} > \pi / 2$ showing the back-face sketch
- WHEN the back face is drawn on the screen
- THEN all sketch artwork and orientation MUST display in normal, non-mirrored reading orientation

#### Scenario: Border radius geometry mirrors appropriately across the fold midpoint
- GIVEN a forward page turn transitioning from front face to back face
- WHEN the back face becomes visible for $\tau > 0.5$
- THEN the rounded corner radius ($8\text{ px}$) MUST align with the left-outer edge of the back page, while the inner spine edge remains straight ($0\text{ px}$)

---

### Requirement: Gesture Kinematics and Cubic Ease Snap Integration

The `TwoPageSpread` widget MUST support 1:1 responsive horizontal drag gesture tracking via `onHorizontalDragUpdate` and physics-based velocity snap settling via `onHorizontalDragEnd`.

1. **Drag Tracking**: Horizontal drag displacement $\Delta x$ MUST be normalized to spread width:
   $$\Delta \tau = -\frac{\Delta x}{W \cdot 0.45}$$
   The resulting turn ratio $\tau$ MUST be strictly clamped within $[-1.0, 1.0]$.
2. **Spread Boundary Invariants**:
   - When on the first spread ($\text{spreadIndex} = 0$), backward turn ($\tau < 0$) MUST be clamped to $0.0$.
   - When on the final spread ($\text{spreadIndex} = \text{spreadCount} - 1$), forward turn ($\tau > 0$) MUST be clamped to $0.0$.
3. **Snap Decision Kinematics**:
   Upon gesture release (`onHorizontalDragEnd`), the system MUST evaluate velocity $v_x$ and position $\tau$:
   - If $(\tau > 0.20 \text{ or } v_x < -350\text{ px/s})$ and $\text{spreadIndex} < \text{spreadCount} - 1 \implies \text{target} = 1.0$.
   - If $(\tau < -0.20 \text{ or } v_x > 350\text{ px/s})$ and $\text{spreadIndex} > 0 \implies \text{target} = -1.0$.
   - Otherwise $\implies \text{target} = 0.0$ (snap back to rest).
4. **Animation Curve & Notification**:
   The snap transition MUST execute over $380\text{–}420\text{ ms}$ driven by `CurvedAnimation` with `Curves.easeOutCubic`. Upon completion, if $\text{target} = \pm 1.0$, `_spreadIndex` MUST update accordingly, `_turnRatio` MUST reset to $0.0$, and `widget.onPageChanged(newSpreadIndex)` MUST be fired.

#### Scenario: Interactive 1:1 drag gesture tracks touch position continuously
- GIVEN a user touches down on the right page of the active spread
- WHEN the user drags leftwards by $100\text{ px}$ on a viewport of width $400\text{ px}$
- THEN `_turnRatio` MUST update proportionally ($\Delta \tau \approx 0.55$) and trigger real-time re-rendering of curl strips and cast shadows

#### Scenario: Fast swipe flick past velocity threshold completes page turn
- GIVEN a user initiates a forward turn with slight displacement ($\tau = 0.12 < 0.20$)
- WHEN the user releases the touch with high leftward velocity ($v_x = -450\text{ px/s} < -350\text{ px/s}$)
- THEN the snap controller MUST animate $\tau \to 1.0$ using `Curves.easeOutCubic`, advance `_spreadIndex` by $+1$, and notify `onPageChanged`

#### Scenario: Shallow drag below positional and velocity thresholds snaps back to rest
- GIVEN a user drags the page to $\tau = 0.15$ with release velocity $|v_x| = 50\text{ px/s}$
- WHEN the user releases the gesture
- THEN the snap controller MUST animate $\tau \to 0.0$, keep `_spreadIndex` unchanged, and reset the spread to flat rest state

#### Scenario: Boundary turn attempts at book edges are blocked and remain clamped at 0.0
- GIVEN a user is viewing the first spread ($\text{spreadIndex} = 0$)
- WHEN the user attempts to swipe rightwards to fold backward ($\Delta x > 0$)
- THEN `_turnRatio` MUST remain clamped at $0.0$, preventing any invalid page fold animation or negative spread index navigation
