import 'dart:ui';

/// Immutable state describing the dynamic fold and page turn geometry.
class PageTurnState {
  const PageTurnState({
    required this.pointer,
    required this.progress,
    required this.isForward,
    this.foldOrigin = Offset.zero,
    this.foldAngle = 0.0,
    this.curlRadius = 32.0,
  });

  /// The active touch/drag point in page-local coordinates.
  final Offset pointer;

  /// Normalized turn ratio in range [0.0, 1.0].
  final double progress;

  /// Direction: true = forward (right page turning left), false = backward.
  final bool isForward;

  /// The point on the page boundary where the fold crease starts.
  final Offset foldOrigin;

  /// Angle of the fold crease line relative to the horizontal spine normal.
  final double foldAngle;

  /// Physical radius of the cylindrical page roll in pixels.
  final double curlRadius;

  /// Returns true if the page has flipped past 90 degrees and displays the back face.
  bool get isBackFace => progress > 0.5;

  /// Returns true when the page is resting flat at 0 progress.
  bool get isResting => progress == 0.0;

  PageTurnState copyWith({
    Offset? pointer,
    double? progress,
    bool? isForward,
    Offset? foldOrigin,
    double? foldAngle,
    double? curlRadius,
  }) {
    return PageTurnState(
      pointer: pointer ?? this.pointer,
      progress: progress ?? this.progress,
      isForward: isForward ?? this.isForward,
      foldOrigin: foldOrigin ?? this.foldOrigin,
      foldAngle: foldAngle ?? this.foldAngle,
      curlRadius: curlRadius ?? this.curlRadius,
    );
  }

  static const resting = PageTurnState(
    pointer: Offset.zero,
    progress: 0.0,
    isForward: true,
  );
}
