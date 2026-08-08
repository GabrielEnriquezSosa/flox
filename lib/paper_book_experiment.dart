import 'dart:math';
import 'package:flutter/material.dart';

/// ── Paper-style Book Experiment ─────────────────────────────────────────────
///
/// Isolated renderer test — no DB, no Riverpod, no images.
/// Colored pages so we can tune the geometry visually.
///
/// Run as entry point:
///   flutter run -t lib/paper_book_experiment.dart -d [device]
///
/// Pages:
///   RED   → face of leaf being turned  (front)
///   GREEN → back of that same leaf
///   BLUE  → page revealed underneath (next spread)
/// ─────────────────────────────────────────────────────────────────────────────

void main() => runApp(const _ExperimentApp());

class _ExperimentApp extends StatelessWidget {
  const _ExperimentApp();
  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _ExperimentScreen(),
      );
}

class _ExperimentScreen extends StatefulWidget {
  const _ExperimentScreen();
  @override
  State<_ExperimentScreen> createState() => _ExperimentScreenState();
}

class _ExperimentScreenState extends State<_ExperimentScreen>
    with SingleTickerProviderStateMixin {
  // 0 = resting; 0→+1 = forward turn; 0→-1 = backward
  double _turnRatio = 0.0;
  late AnimationController _snap;
  Animation<double>? _anim;

  static const double _perspective  = 0.0015;

  @override
  void initState() {
    super.initState();
    _snap = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(() {
        if (_anim != null) setState(() => _turnRatio = _anim!.value);
      });
  }

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails d, double width) {
    setState(() {
      _turnRatio = (_turnRatio - d.delta.dx / (width * 0.48)).clamp(-1.0, 1.0);
    });
  }

  void _onPanEnd(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx;
    final target = (_turnRatio > 0.20 || v < -350)
        ?  1.0
        : (_turnRatio < -0.20 || v > 350)
            ? -1.0
            : 0.0;

    _anim = Tween<double>(begin: _turnRatio, end: target)
        .animate(CurvedAnimation(parent: _snap, curve: Curves.easeOutCubic));
    _snap.forward(from: 0.0).then((_) {
      if (mounted) setState(() => _turnRatio = 0.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAE5DC),
      body: GestureDetector(
        onHorizontalDragUpdate: (d) =>
            _onPanUpdate(d, MediaQuery.of(context).size.width),
        onHorizontalDragEnd: _onPanEnd,
        child: LayoutBuilder(builder: (ctx, box) {
          // Book fills most of the screen
          final pw = box.maxWidth  * 0.47;
          final ph = box.maxHeight * 0.80;
          final cx = box.maxWidth  / 2;
          final cy = box.maxHeight / 2;
          final ty = cy - ph / 2;

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // ── Label ─────────────────────────────────────────────
              Positioned(
                top: 20, left: 0, right: 0,
                child: Text(
                  'drag ← or →   turnRatio: ${_turnRatio.toStringAsFixed(3)}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black45, fontSize: 12),
                ),
              ),

              // ── Right base page (BLUE — revealed on forward turn) ─
              _basePage(cx, ty, pw, ph,
                color: const Color(0xFF4A90D9),
                label: 'NEXT (blue)',
                right: true,
              ),

              // ── Left base page (PURPLE — stays during forward turn)
              _basePage(cx, ty, pw, ph,
                color: const Color(0xFF7B5EA7),
                label: 'LEFT (purple)',
                right: false,
              ),

              // ── Cast shadow on revealed page ───────────────────────
              if (_turnRatio != 0.0) _castShadow(cx, ty, pw, ph),

              // ── Turning leaf ───────────────────────────────────────
              if (_turnRatio != 0.0)
                _turningLeaf(cx, ty, pw, ph),

              // ── Spine ─────────────────────────────────────────────
              _spine(cx, ty, ph),

              // ── Debug angle readout ───────────────────────────────
              Positioned(
                bottom: 40, left: 0, right: 0,
                child: Text(
                  'angle = ${(_turnRatio.abs() * 180).toStringAsFixed(1)}°  '
                  '${_turnRatio.abs() > 0.5 ? "(back face)" : "(front face)"}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // ── Base page (flat, no V-tilt in experiment) ────────────────────────────

  Widget _basePage(double cx, double ty, double pw, double ph, {
    required Color color,
    required String label,
    required bool right,
  }) {
    final left = right ? cx : cx - pw;
    return Positioned(
      left: left, top: ty,
      child: Container(
        width: pw, height: ph,
        decoration: BoxDecoration(
          color: color,
          borderRadius: right
              ? const BorderRadius.horizontal(right: Radius.circular(6))
              : const BorderRadius.horizontal(left: Radius.circular(6)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8, offset: const Offset(0, 3))],
        ),
        child: Center(
          child: Text(label,
              style: const TextStyle(color: Colors.white70,
                  fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      ),
    );
  }

  // ── Turning Leaf ─────────────────────────────────────────────────────────
  //
  //  angle = |turnRatio| × π
  //  pivot = spine edge  (centerLeft for forward, centerRight for backward)
  //  front face: RED page
  //  back  face: GREEN page (mirror-corrected)

  Widget _turningLeaf(double cx, double ty, double pw, double ph) {
    final forward  = _turnRatio > 0;
    final progress = _turnRatio.abs();
    final angle    = progress * pi;            // 0 → π
    final isBack   = angle > (pi / 2.0);

    // Self-shading: darkens as the leaf swings to 90° (edge-on position)
    final shadingAlpha = sin(angle) * 0.18;

    // Mirror-correction for back face
    Widget surface;
    if (!isBack) {
      surface = _leafFace(
        color: const Color(0xFFE74C3C),
        label: 'FRONT (red)\npage being turned',
        right: forward,
      );
    } else {
      surface = Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..rotateY(pi),
        child: _leafFace(
          color: const Color(0xFF27AE60),
          label: 'BACK (green)\nback of same leaf',
          right: !forward,
        ),
      );
    }

    final pivot = forward ? Alignment.centerLeft : Alignment.centerRight;
    final ry    = forward ? -angle : angle;
    final left  = forward ? cx : cx - pw;

    return Positioned(
      left: left, top: ty,
      child: Transform(
        alignment: pivot,
        transform: Matrix4.identity()
          ..setEntry(3, 2, _perspective)
          ..rotateY(ry),
        child: SizedBox(
          width: pw, height: ph,
          child: Stack(fit: StackFit.expand, children: [
            surface,
            if (shadingAlpha > 0.005)
              Container(color: Colors.black.withValues(alpha: shadingAlpha)),
          ]),
        ),
      ),
    );
  }

  Widget _leafFace({required Color color, required String label, required bool right}) {
    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: right
            ? const BorderRadius.horizontal(right: Radius.circular(6))
            : const BorderRadius.horizontal(left: Radius.circular(6)),
      ),
      child: Center(
        child: Text(label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white,
                fontWeight: FontWeight.bold, fontSize: 15)),
      ),
    );
  }

  // ── Cast Shadow ──────────────────────────────────────────────────────────

  Widget _castShadow(double cx, double ty, double pw, double ph) {
    final forward  = _turnRatio > 0;
    final progress = _turnRatio.abs();
    final alpha    = sin(progress * pi) * 0.35;
    if (alpha < 0.005) return const SizedBox.shrink();

    final sweep = (progress * 1.2).clamp(0.0, 1.0);
    final left  = forward ? cx : cx - pw;

    return Positioned(
      left: left, top: ty,
      child: IgnorePointer(
        child: Container(
          width: pw, height: ph,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: forward ? Alignment.centerLeft  : Alignment.centerRight,
              end:   forward ? Alignment.centerRight : Alignment.centerLeft,
              stops: [0.0, (sweep * 0.4).clamp(0.0, 1.0), sweep, 1.0],
              colors: [
                Colors.black.withValues(alpha: alpha * 0.9),
                Colors.black.withValues(alpha: alpha * 0.55),
                Colors.black.withValues(alpha: alpha * 0.12),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Spine ────────────────────────────────────────────────────────────────

  Widget _spine(double cx, double ty, double ph) {
    final opacity = (1.0 - _turnRatio.abs() * 0.5).clamp(0.4, 1.0);
    return Positioned(
      left: cx - 8, top: ty,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Container(
            width: 16, height: ph,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.05),
                  Colors.black.withValues(alpha: 0.18),
                  Colors.black.withValues(alpha: 0.05),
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
