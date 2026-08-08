import 'dart:math';
import 'package:flutter/material.dart';
import 'features/viewer/presentation/book/controller/page_turn_controller.dart';
import 'features/viewer/presentation/book/mesh/page_mesh.dart';
import 'features/viewer/presentation/book/mesh/page_mesh_builder.dart';
import 'features/viewer/presentation/book/mesh/perspective_projector.dart';
import 'features/viewer/presentation/book/physics/page_turn_physics.dart';
import 'features/viewer/presentation/book/rendering/page_mesh_painter.dart';
import 'features/viewer/presentation/book/rendering/page_shadow_painter.dart';
import 'features/viewer/presentation/book/rendering/spine_painter.dart';

/// ── Paper-style Textured Mesh Experiment ─────────────────────────────────────
///
/// Isolated testbed demonstrating:
///  • Subdivided 3D mesh (32 × 6 vertices)
///  • Pointer-driven 2D fold physics (x, y touch coordinates)
///  • Hardware-accelerated Canvas.drawVertices (dart:ui.Vertices)
///  • Real 3D cylinder/cone curl deformation & depth projection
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
  late final PageTurnController _controller;
  final PerspectiveProjector _projector = const PerspectiveProjector();
  final PageTurnPhysics _physics = const PageTurnPhysics();

  PageMesh? _mesh;
  Size _lastPageSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _controller = PageTurnController(vsync: this);
    _controller.updateSpreadCount(4);
    _controller.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  PageMesh _getMesh(Size pageSize) {
    if (_mesh == null || _lastPageSize != pageSize) {
      _lastPageSize = pageSize;
      _mesh = PageMeshBuilder.buildGrid(
        pageWidth: pageSize.width,
        pageHeight: pageSize.height,
        columns: 32,
        rows: 6,
      );
    }
    return _mesh!;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAE5DC),
      body: LayoutBuilder(builder: (ctx, box) {
        final pw = box.maxWidth * 0.46;
        final ph = box.maxHeight * 0.78;
        final pageSize = Size(pw, ph);
        final cx = box.maxWidth / 2;
        final cy = box.maxHeight / 2;
        final ty = cy - ph / 2;

        final mesh = _getMesh(pageSize);
        final state = _controller.state;

        // 3D deformed vertices via fold physics
        final deformedVertices = state.isResting
            ? mesh.vertices
            : _physics.deformMesh(
                mesh: mesh,
                state: state,
                pageSize: pageSize,
              );

        final castShadowGeo = _physics.computeCastShadow(
          state: state,
          pageSize: pageSize,
        );

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // ── Title & Status Header ─────────────────────────────────
            Positioned(
              top: 40,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  const Text(
                    'Paper-Style 3D Textured Mesh (32 × 6 Grid)',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Touch (x, y) drives fold line & curl radius • Canvas.drawVertices',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
                ],
              ),
            ),

            // ── Left Base Page (Purple) ───────────────────────────────
            Positioned(
              left: cx - pw,
              top: ty,
              child: _baseCard(
                size: pageSize,
                color: const Color(0xFF7B5EA7),
                label: 'SPREAD ${_controller.spreadIndex * 2}\n(Purple)',
              ),
            ),

            // ── Right Base Page (Blue - revealed underneath) ───────────
            Positioned(
              left: cx,
              top: ty,
              child: _baseCard(
                size: pageSize,
                color: const Color(0xFF4A90D9),
                label: 'SPREAD ${_controller.spreadIndex * 2 + 1}\n(Blue)',
              ),
            ),

            // ── Cast Shadow onto revealed page ────────────────────────
            if (!state.isResting)
              Positioned(
                left: state.isForward ? cx : cx - pw,
                top: ty,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: pageSize,
                    painter: PageShadowPainter(
                      geometry: castShadowGeo,
                      isForward: state.isForward,
                      pageHeight: ph,
                    ),
                  ),
                ),
              ),

            // ── 3D Deformed Mesh (RED front / GREEN back) ─────────────
            if (!state.isResting)
              Positioned(
                left: state.isForward ? cx : cx - pw,
                top: ty,
                child: CustomPaint(
                  size: pageSize,
                  painter: PageMeshPainter(
                    mesh: mesh,
                    deformedVertices: deformedVertices,
                    frontImage: null,
                    backImage: null,
                    state: state,
                    projector: _projector,
                    pageSize: pageSize,
                  ),
                ),
              ),

            // ── Center Spine ──────────────────────────────────────────
            Positioned(
              left: cx - 8,
              top: ty,
              child: IgnorePointer(
                child: CustomPaint(
                  size: Size(16, ph),
                  painter: const SpinePainter(),
                ),
              ),
            ),

            // ── Interactive Touch Detectors ───────────────────────────
            Positioned(
              left: cx,
              top: ty,
              width: pw,
              height: ph,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _controller.handlePanStart,
                onHorizontalDragUpdate: (d) => _controller.handlePanUpdate(
                  d,
                  pageSize: pageSize,
                  isForward: true,
                ),
                onHorizontalDragEnd: (d) => _controller.handlePanEnd(
                  d,
                  pageSize: pageSize,
                ),
              ),
            ),
            Positioned(
              left: cx - pw,
              top: ty,
              width: pw,
              height: ph,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart: _controller.handlePanStart,
                onHorizontalDragUpdate: (d) => _controller.handlePanUpdate(
                  d,
                  pageSize: pageSize,
                  isForward: false,
                ),
                onHorizontalDragEnd: (d) => _controller.handlePanEnd(
                  d,
                  pageSize: pageSize,
                ),
              ),
            ),

            // ── Realtime Telemetry Readout ────────────────────────────
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Text(
                'progress: ${state.progress.toStringAsFixed(3)}  •  '
                'curlRadius: ${state.curlRadius.toStringAsFixed(1)}px  •  '
                'foldAngle: ${(state.foldAngle * 180 / pi).toStringAsFixed(1)}°',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _baseCard({
    required Size size,
    required Color color,
    required String label,
  }) {
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
}
