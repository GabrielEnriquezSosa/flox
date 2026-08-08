import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../../sketches/domain/entities/sketch_entity.dart';
import 'cast_shadow_painter.dart';
import 'page_turn_geometry.dart';

/// Paper-style two-page book spread.
///
/// Architecture (Paper journal renderer):
///   • Spread N  → left page [2N] + right page [2N+1].
///   • Turning leaf pivots at the SPINE (Alignment.centerLeft / centerRight).
///   • Leaf rotation: angle = progress × π  (0 → flat, π/2 → edge-on, π → flat again).
///   • Front-face shown while angle < π/2, back-face (with counter-flip) after.
///   • Perspective entry: Matrix4.setEntry(3, 2, _perspective).
///   • Cast shadow tracks the leaf underside; spine shadow is always present.
///   • Page stack shows depth (3 layers, fanning out from spine).
///   • No segmented strips — one rigid surface per leaf, faithful to Paper physics.
///
/// Turn direction:
///   turnRatio  0 → +1  = forward (right leaf folds left over spine).
///   turnRatio  0 → -1  = backward (left leaf folds right over spine).
class TwoPageSpread extends StatefulWidget {
  const TwoPageSpread({
    super.key,
    required this.sketches,
    required this.pageController,
    required this.onPageChanged,
  });

  final List<SketchEntity> sketches;
  final PageController pageController;
  final ValueChanged<int> onPageChanged;

  @override
  State<TwoPageSpread> createState() => _TwoPageSpreadState();
}

class _TwoPageSpreadState extends State<TwoPageSpread>
    with SingleTickerProviderStateMixin {
  /// Current spread. Spread N → pages [2N, 2N+1].
  int _spreadIndex = 0;

  /// Turn progress: 0 = resting, 0→+1 = forward, 0→-1 = backward.
  double _turnRatio = 0.0;

  late AnimationController _snapController;
  Animation<double>? _snapAnimation;

  // ── Visual constants ───────────────────────────────────────
  static const double _perspective = 0.0012;
  static const double _vTilt = 0.04;   // static book V-angle ≈ 2.3°
  static const int    _maxStack = 3;
  static const double _stackFanPx = 6.0;
  static const double _stackAngleDelta = 0.025;

  int get _spreadCount => (widget.sketches.length + 1) ~/ 2;
  int get _leftIdx  => _spreadIndex * 2;
  int get _rightIdx => _spreadIndex * 2 + 1;

  // ── Lifecycle ──────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        if (_snapAnimation != null) {
          setState(() => _turnRatio = _snapAnimation!.value);
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  // ── Gesture ────────────────────────────────────────────────

  void _onPanStart(DragStartDetails _) {
    if (_snapController.isAnimating) _snapController.stop();
  }

  void _onPanUpdate(DragUpdateDetails details, double width) {
    setState(() {
      // 1:1 finger-to-leaf tracking; half-page width = full turn.
      _turnRatio -= details.delta.dx / (width * 0.46);
      _turnRatio  = _turnRatio.clamp(-1.0, 1.0);
      if (_spreadIndex >= _spreadCount - 1 && _turnRatio > 0) _turnRatio = 0.0;
      if (_spreadIndex <= 0               && _turnRatio < 0) _turnRatio = 0.0;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final v = details.velocity.pixelsPerSecond.dx;
    double target;

    if ((_turnRatio >  0.20 || v < -350) && _spreadIndex < _spreadCount - 1) {
      target =  1.0;
    } else if ((_turnRatio < -0.20 || v > 350) && _spreadIndex > 0) {
      target = -1.0;
    } else {
      target =  0.0;
    }

    _snapAnimation = Tween<double>(begin: _turnRatio, end: target).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0.0).then((_) {
      if (!mounted) return;
      final old = _spreadIndex;
      setState(() {
        if (target ==  1.0) _spreadIndex = min(_spreadCount - 1, _spreadIndex + 1);
        if (target == -1.0) _spreadIndex = max(0,               _spreadIndex - 1);
        _turnRatio = 0.0;
      });
      if (_spreadIndex != old) widget.onPageChanged(_spreadIndex);
    });
  }

  // ── Build ──────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.sketches.isEmpty) {
      return const Center(
        child: Text(
          'No pages yet. Tap + to add some!',
          style: TextStyle(color: Color(0xFF7D8F7B), fontSize: 16),
        ),
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final pw = constraints.maxWidth * 0.46;
      final ph = min(pw * 1.35, constraints.maxHeight * 0.52);
      final cx = constraints.maxWidth / 2;
      final ty = (constraints.maxHeight - ph) / 2;

      return GestureDetector(
        onHorizontalDragStart: _onPanStart,
        onHorizontalDragUpdate: (d) => _onPanUpdate(d, constraints.maxWidth),
        onHorizontalDragEnd: _onPanEnd,
        child: Container(
          color: Colors.transparent,
          width: constraints.maxWidth,
          height: constraints.maxHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: _layers(cx, ty, pw, ph),
          ),
        ),
      );
    });
  }

  // ── Layer composition (back → front) ───────────────────────

  List<Widget> _layers(double cx, double ty, double pw, double ph) {
    final out = <Widget>[];

    // 1 ─ LEFT page-stack (previous spreads peeking at left edge)
    for (int d = min(_maxStack, _spreadIndex); d >= 1; d--) {
      out.add(_stackPage(cx, ty, pw, ph, depth: d, right: false));
    }

    // 2 ─ RIGHT page-stack (upcoming spreads peeking at right edge)
    for (int d = min(_maxStack, _spreadCount - 1 - _spreadIndex); d >= 1; d--) {
      out.add(_stackPage(cx, ty, pw, ph, depth: d, right: true));
    }

    // 3 ─ BASE pages (flat, visible under the turning leaf)
    if (_turnRatio > 0) {
      // Forward turn: left stays, next right revealed underneath
      out.add(_staticPage(cx, ty, pw, ph, _leftIdx,      right: false));
      out.add(_staticPage(cx, ty, pw, ph, _rightIdx + 2, right: true));
    } else if (_turnRatio < 0) {
      // Backward turn: prev left revealed underneath, right stays
      out.add(_staticPage(cx, ty, pw, ph, _leftIdx - 2,  right: false));
      out.add(_staticPage(cx, ty, pw, ph, _rightIdx,     right: true));
    } else {
      out.add(_staticPage(cx, ty, pw, ph, _leftIdx,  right: false));
      out.add(_staticPage(cx, ty, pw, ph, _rightIdx, right: true));
    }

    // 4 ─ CAST SHADOW (on revealed base page, trailing the leaf underside)
    if (_turnRatio != 0.0) {
      out.add(_castShadow(cx, ty, pw, ph));
    }

    // 5 ─ TURNING LEAF (rigid Paper-style surface pivoting at spine)
    if (_turnRatio != 0.0) {
      out.add(_turningLeaf(cx, ty, pw, ph));
    }

    // 6 ─ SPINE shadow (always present; narrows during turn)
    out.add(_spine(cx, ty, ph));

    return out;
  }

  // ── Turning Leaf ───────────────────────────────────────────
  //
  // Paper physics:
  //   progress = |turnRatio|  ∈ [0, 1]
  //   angle    = progress × π ∈ [0, π]
  //
  //   angle < π/2 → front face visible
  //   angle > π/2 → back face visible (counter-rotated to correct mirroring)
  //
  //   Leaf anchors at spine:
  //     forward turn → pivot = Alignment.centerLeft  (right page swings left)
  //     backward turn → pivot = Alignment.centerRight (left page swings right)

  Widget _turningLeaf(double cx, double ty, double pw, double ph) {
    final forward  = _turnRatio > 0;
    final progress = _turnRatio.abs();
    final angle    = progress * pi;          // 0 → π
    final isBack   = angle > (pi / 2.0);

    final frontIdx = forward ? _rightIdx     : _leftIdx;
    final backIdx  = forward ? _rightIdx + 1 : _leftIdx - 1;

    final brFront = forward
        ? const BorderRadius.horizontal(right: Radius.circular(8))
        : const BorderRadius.horizontal(left:  Radius.circular(8));
    final brBack  = forward
        ? const BorderRadius.horizontal(left:  Radius.circular(8))
        : const BorderRadius.horizontal(right: Radius.circular(8));

    // Surface content
    Widget surface;
    if (!isBack) {
      surface = _card(frontIdx, brFront);
    } else {
      // Mirror correction: counter-rotate π around Y inside the already-rotated frame
      surface = Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..rotateY(pi),
        child: _card(backIdx, brBack),
      );
    }

    // Paper shading: darkens toward 90° (leaf is edge-on) to simulate self-shadow
    final shadingAlpha = (sin(angle) * 0.14).clamp(0.0, 0.14);

    // Spine-side anchor and rotation direction
    final pivot = forward ? Alignment.centerLeft : Alignment.centerRight;
    final ry    = forward ? -angle : angle;

    // Leaf originates from the spine edge
    final left = forward ? cx : cx - pw;

    return Positioned(
      left: left,
      top:  ty,
      child: Transform(
        alignment: pivot,
        transform: Matrix4.identity()
          ..setEntry(3, 2, _perspective)
          ..rotateY(ry),
        child: SizedBox(
          width:  pw,
          height: ph,
          child: Stack(
            fit: StackFit.expand,
            children: [
              surface,
              // Self-shadow: darkens as leaf swings through 90°
              if (shadingAlpha > 0.005)
                Container(
                  color: Colors.black.withValues(alpha: shadingAlpha),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Cast Shadow (on revealed base page) ───────────────────

  Widget _castShadow(double cx, double ty, double pw, double ph) {
    final forward = _turnRatio > 0;
    final alpha   = PageTurnGeometry.shadowOpacity(_turnRatio);
    if (alpha < 0.005) return const SizedBox.shrink();

    final left = forward ? cx : cx - pw;

    return Positioned(
      left: left,
      top:  ty,
      child: IgnorePointer(
        child: CastShadowLayer(
          turnRatio:  _turnRatio,
          width:      pw,
          height:     ph,
          isForward:  forward,
        ),
      ),
    );
  }

  // ── Static page (V-tilted, anchored at spine) ─────────────

  Widget _staticPage(
    double cx, double ty, double pw, double ph, int idx, {
    required bool right,
  }) {
    final left  = right ? cx : cx - pw;
    final pivot = right ? Alignment.centerLeft : Alignment.centerRight;
    final ry    = right ? -_vTilt : _vTilt;
    final br    = right
        ? const BorderRadius.horizontal(right: Radius.circular(8))
        : const BorderRadius.horizontal(left:  Radius.circular(8));

    return Positioned(
      left: left,
      top:  ty,
      child: Transform(
        alignment: pivot,
        transform: Matrix4.identity()
          ..setEntry(3, 2, _perspective)
          ..rotateY(ry),
        child: SizedBox(
          width: pw, height: ph,
          child: _card(idx, br),
        ),
      ),
    );
  }

  // ── Page stack (depth fan at margins) ─────────────────────

  Widget _stackPage(
    double cx, double ty, double pw, double ph, {
    required int  depth,
    required bool right,
  }) {
    final fan   = depth * _stackFanPx;
    final left  = right ? cx + fan : cx - pw - fan;
    final pivot = right ? Alignment.centerLeft : Alignment.centerRight;
    final ry    = right
        ?  -(_vTilt + depth * _stackAngleDelta)
        :    _vTilt + depth * _stackAngleDelta;
    final sc    = 1.0 - depth * 0.006;
    final shade = (depth * 0.12).clamp(0.0, 0.40);

    final idx = right
        ? (_spreadIndex + depth) * 2 + 1
        : (_spreadIndex - depth) * 2;
    final br  = right
        ? const BorderRadius.horizontal(right: Radius.circular(8))
        : const BorderRadius.horizontal(left:  Radius.circular(8));

    return Positioned(
      left: left,
      top:  ty,
      child: Transform(
        alignment: pivot,
        transform: Matrix4.identity()
          ..setEntry(3, 2, _perspective)
          ..rotateY(ry)
          // ignore: deprecated_member_use
          ..scale(sc),
        child: SizedBox(
          width: pw, height: ph,
          child: Stack(fit: StackFit.expand, children: [
            _card(idx, br),
            Container(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: shade),
                borderRadius: br,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Page card (image or placeholder) ──────────────────────

  Widget _card(int idx, BorderRadius br) {
    Widget content;
    if (idx < 0 || idx >= widget.sketches.length) {
      content = Container(
        color: const Color(0xFFFDFBF7),
        child: const Center(
          child: Icon(Icons.add_photo_alternate_outlined,
              color: Colors.black12, size: 28),
        ),
      );
    } else {
      content = Image.file(
        File(widget.sketches[idx].imagePath),
        fit: BoxFit.cover,
        // ignore: avoid_types_as_parameter_names
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFFDFBF7),
          child: const Center(
            child: Icon(Icons.broken_image_outlined,
                color: Colors.black12, size: 28),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF7),
        borderRadius: br,
        border: Border.all(color: Colors.black.withValues(alpha: 0.05), width: 0.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }

  // ── Spine shadow ───────────────────────────────────────────

  Widget _spine(double cx, double ty, double ph) {
    // Spine narrows and fades slightly when a leaf is turning
    final opacity = (1.0 - _turnRatio.abs() * 0.6).clamp(0.4, 1.0);

    return Positioned(
      left: cx - 6,
      top:  ty,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Container(
            width: 12,
            height: ph,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.04),
                  Colors.black.withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.04),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
