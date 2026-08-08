import 'dart:math';

/// Mathematical models and geometric computations for realistic book page curls
/// and dynamic cast shadow projections.
class PageTurnGeometry {
  const PageTurnGeometry._();

  /// Bend intensity for the sinusoidal bell-curve page curl.
  /// Controls how strongly the middle of the page curves relative to the edges.
  static const double bendStrength = 0.22;

  /// Peak out-of-plane Z-lift elevation in logical pixels (dp).
  /// Kept low to preserve the illusion of thin paper.
  static const double maxZLift = 8.0;

  /// Peak cast shadow opacity at mid-turn (tau = +/- 0.5).
  static const double maxShadowOpacity = 0.42;

  /// Base blur radius for cast shadow at resting states.
  static const double baseBlur = 3.0;

  /// Additional blur dispersion added during peak fold elevation.
  static const double liftBlur = 12.0;

  /// Default number of vertical strip slices.
  /// 14 strips gives convincing curvature without heavy widget overhead.
  static const int defaultStripCount = 14;

  /// Sub-pixel overlap added to strip slice width to prevent raster seam cracking.
  static const double subPixelOverlap = 0.8;

  /// Computes normalized position u_i in [0.0, 1.0] for strip index [stripIndex]
  /// given [totalStrips].
  static double normalizedPosition(int stripIndex, int totalStrips) {
    if (totalStrips <= 0) return 0.0;
    return ((stripIndex + 0.5) / totalStrips).clamp(0.0, 1.0);
  }

  /// Calculates the rotation angle θ_i(τ) for a vertical strip.
  ///
  /// Uses a bell-curve bend superimposed over linear fold progress:
  ///   bend_i = sin(u × π) × sin(progress × π) × bendStrength
  ///   θ_i    = progress × π × u  +  bend_i
  ///
  /// sin(u × π) peaks at u=0.5 (centre of page), producing max curvature
  /// in the middle of the turning leaf — matching real paper physics.
  static double stripRotation(
    double turnRatio,
    double u, {
    double bend = PageTurnGeometry.bendStrength,
  }) {
    final progress = turnRatio.abs().clamp(0.0, 1.0);
    final clampedU = u.clamp(0.0, 1.0);
    // Bell-curve bend: maximum curvature at centre of page.
    final bellBend = sin(clampedU * pi) * sin(progress * pi) * bend;
    // Base linear fold + sinusoidal curvature overlay.
    final angle = progress * pi * clampedU + bellBend;
    return angle.clamp(0.0, pi);
  }

  /// Calculates out-of-plane Z-lift elevation z_i(tau) for a strip at position [u].
  ///
  /// Formula: z_i(tau) = maxZ * sin(pi * |turnRatio|) * sin(u * pi).
  static double zElevation(
    double turnRatio,
    double u, {
    double maxZ = PageTurnGeometry.maxZLift,
  }) {
    final progress = turnRatio.abs().clamp(0.0, 1.0);
    final clampedU = u.clamp(0.0, 1.0);
    final elevation = maxZ * sin(pi * progress) * sin(clampedU * pi);
    return max(0.0, elevation);
  }

  /// Calculates shadow opacity envelope alpha(tau) for cast shadow projection.
  ///
  /// Formula: alpha(tau) = maxAlpha * sin(pi * |turnRatio|), clamped to [0.0, maxAlpha].
  /// Peaking at |tau| = 0.5 (alpha = maxAlpha = 0.38) and decaying to 0.0 at |tau| = 0.0 or 1.0.
  static double shadowOpacity(
    double turnRatio, {
    double maxAlpha = PageTurnGeometry.maxShadowOpacity,
  }) {
    final progress = turnRatio.abs().clamp(0.0, 1.0);
    final alpha = maxAlpha * sin(pi * progress);
    return alpha.clamp(0.0, maxAlpha);
  }

  /// Calculates dynamic blur / elevation dispersion sigma_blur(tau) in [4.0, 20.0] px.
  ///
  /// Formula: sigma_blur(tau) = base + lift * sin(pi * |turnRatio|).
  static double shadowBlur(
    double turnRatio, {
    double base = PageTurnGeometry.baseBlur,
    double lift = PageTurnGeometry.liftBlur,
  }) {
    final progress = turnRatio.abs().clamp(0.0, 1.0);
    return base + lift * sin(pi * progress);
  }

  /// Calculates dynamic sweep factor in [0.0, 1.0] trailing the fold crease.
  static double shadowSweep(double turnRatio) {
    final progress = turnRatio.abs();
    return (progress * 1.2).clamp(0.0, 1.0);
  }

  /// Calculates dynamic shadow leading edge X-coordinate on the canvas.
  ///
  /// Formula: x_shadow(tau) = cx +/- pw * (1 - cos(pi/2 * |turnRatio|)).
  static double shadowPosition(double cx, double pageWidth, double turnRatio) {
    final progress = turnRatio.abs().clamp(0.0, 1.0);
    final sign = turnRatio >= 0 ? 1.0 : -1.0;
    return cx + sign * pageWidth * (1.0 - cos((pi / 2.0) * progress));
  }

  /// Calculates projected horizontal displacement delta x_i(tau) across strips
  /// by integrating cosine of rotation angles up to [stripIndex].
  ///
  /// Formula: delta x_i(tau) = sum_{j=0}^{i-1} delta_w * cos(theta_j(tau)).
  static double horizontalDisplacement(
    List<double> stripAngles,
    double nominalStripWidth,
    int stripIndex,
  ) {
    double displacement = 0.0;
    final limit = min(stripIndex, stripAngles.length);
    for (int j = 0; j < limit; j++) {
      displacement += nominalStripWidth * cos(stripAngles[j]);
    }
    return displacement;
  }

  /// Evaluates all strip rotation angles and cumulative horizontal displacements
  /// across [stripCount] vertical strips for [pageWidth] at [turnRatio].
  static List<double> computeStripAngles(
    double turnRatio,
    int stripCount, {
    double bend = PageTurnGeometry.bendStrength,
  }) {
    return List<double>.generate(stripCount, (i) {
      final u = normalizedPosition(i, stripCount);
      return stripRotation(turnRatio, u, bend: bend);
    });
  }

  /// Evaluates cumulative projected X-offsets for each strip.
  static List<double> computeStripDisplacements(
    List<double> stripAngles,
    double nominalStripWidth,
  ) {
    final displacements = List<double>.filled(stripAngles.length, 0.0);
    double accum = 0.0;
    for (int i = 0; i < stripAngles.length; i++) {
      displacements[i] = accum;
      accum += nominalStripWidth * cos(stripAngles[i]);
    }
    return displacements;
  }
}
